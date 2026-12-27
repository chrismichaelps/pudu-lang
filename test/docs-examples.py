#!/usr/bin/env python3
"""Check every Pudu example in the documentation and the playground.

The documentation promises that each example is a complete program that runs as
written, so each fenced `pudu` block in `website/docs/` and `website/lessons/` is written to a file
named for its module and put through the compiler, then run. Each program in
`website/playground/examples/` is a whole example of its own and is held to the
same promise, run confined as the playground runs it: it is what a reader
runs first. An `output` block that directly follows an example is the output the
reader is promised, and the run must print exactly it. Every example is expected to finish on its own: the one that can
listen for requests asks for a flag before it does, so nothing here is excused
from running and an example that begins to hang is a failure rather than an
exception someone has to maintain. A module without a `main` is run by the
example of its chapter that imports it; one nobody imports is a failure.

Usage: docs-examples.py [--pudu <executable>] [--run] [--jobs N]
"""
import argparse
import concurrent.futures
import re
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "website" / "docs"
LESSONS = ROOT / "website" / "lessons"
PLAYGROUND = ROOT / "website" / "playground" / "examples"
BLOCK = re.compile(r"^```pudu\n(.*?)^```\n(?:[ \t]*\n)*(?:^```output\n(.*?)^```)?", re.S | re.M)
MODULE = re.compile(r"^module\s+([A-Za-z_][A-Za-z0-9_.]*)", re.M)
MAIN = re.compile(r"^(?:async\s+)?fn\s+main\b", re.M)
RUNNER_REPORT = re.compile(r"\bTest\.report\(")


def examples():
  """Every example, as (chapter, index, module name, source, expected output).

  A playground example is its own chapter, so it is never laid out beside
  another program that declares the same module."""
  found = []
  for chapter in sorted(DOCS.glob("*.md")):
    for index, match in enumerate(BLOCK.finditer(chapter.read_text()), start=1):
      found.append((chapter.name, index, module_of(match.group(1)), match.group(1), match.group(2)))
  for lesson in sorted(LESSONS.glob("*.md")):
    for index, match in enumerate(BLOCK.finditer(lesson.read_text()), start=1):
      found.append(("lessons/" + lesson.name, index, module_of(match.group(1)), match.group(1), match.group(2)))
  for program in sorted(PLAYGROUND.glob("*.pudu")):
    source = program.read_text()
    found.append(("playground/" + program.name, 1, module_of(source), source, None))
  return found


def module_of(source):
  name = MODULE.search(source)
  return name.group(1) if name else None


def place(directory, module, source):
  """Write one example where its module header says it lives."""
  program = directory / Path(*module.split(".")).with_suffix(".pudu")
  program.parent.mkdir(parents=True, exist_ok=True)
  program.write_text(source)
  return program


def runs_through(module, source, chaptermates):
  """Whether a module without a `main` is run by a chaptermate that imports it."""
  imported = re.compile(rf"^import\s+{re.escape(module)}(?![A-Za-z0-9_.])", re.M)
  return not MAIN.search(source) and any(
    MAIN.search(othersource) and imported.search(othersource) for _, othersource in chaptermates
  )


def verify(pudu, chapter, index, module, source, expected, run, chaptermates):
  """Check one example, and run it when it is expected to finish.

  A chapter may build a project across several examples, so the others are laid
  out beside this one at their own module paths and this one is written last:
  an example that imports a sibling finds it, and an example that revises a
  module earlier in the chapter is the copy that gets checked."""
  where = f"{chapter} example {index}"
  if module is None:
    return where, False, "no module declaration"
  directory = Path(tempfile.mkdtemp(prefix="pudu-docs-"))
  try:
    for other, othersource in chaptermates:
      if other is not None and other != module:
        place(directory, other, othersource)
    program = place(directory, module, source)
    checked = subprocess.run(
      [pudu, "check", str(program)], capture_output=True, text=True, timeout=120
    )
    if checked.returncode != 0:
      return where, False, "check failed\n" + (checked.stderr or checked.stdout).strip()
    if not run or runs_through(module, source, chaptermates):
      return where, True, "checked"
    # A playground example runs exactly as the playground runs it: confined,
    # with its exit status shown to the reader, so one that reaches for a file
    # or the network fails here rather than in front of a reader. A suite in
    # the documentation that ends in Test.report answers the runner, not a
    # reader, so it is driven by the command that reads that report. One that
    # prints its report and ends in Test.status is an ordinary program.
    if chapter.startswith("playground/"):
      command, flags = "run", ["--confined"]
    else:
      command, flags = ("test" if RUNNER_REPORT.search(source) else "run"), []
    try:
      ran = subprocess.run(
        [pudu, command, *flags, str(program)],
        capture_output=True,
        text=True,
        timeout=60,
        cwd=directory,
      )
    except subprocess.TimeoutExpired:
      return where, False, f"{command} did not finish within 60s"
    if ran.returncode != 0:
      detail = (ran.stderr or ran.stdout).strip() or f"exit status {ran.returncode} with no output"
      return where, False, f"{command} failed\n" + detail
    if expected is not None and ran.stdout.rstrip("\n") != expected.rstrip("\n"):
      return where, False, (
        "printed output differs\n--- promised\n" + expected.rstrip("\n")
        + "\n--- printed\n" + ran.stdout.rstrip("\n")
      )
    return where, True, command + " ran"
  finally:
    shutil.rmtree(directory, ignore_errors=True)


def main():
  parser = argparse.ArgumentParser()
  parser.add_argument("--pudu", default="pudu", help="the compiler to check with")
  parser.add_argument("--run", action="store_true", help="also run each example")
  parser.add_argument("--jobs", type=int, default=8)
  arguments = parser.parse_args()

  found = examples()
  if not found:
    print("no examples were found in", DOCS, file=sys.stderr)
    return 1

  siblings = {}
  for chapter, _, module, source, _ in found:
    siblings.setdefault(chapter, []).append((module, source))

  failures = []
  with concurrent.futures.ThreadPoolExecutor(max_workers=arguments.jobs) as pool:
    work = [
      pool.submit(
        verify, arguments.pudu, chapter, index, module, source, expected, arguments.run,
        siblings[chapter]
      )
      for chapter, index, module, source, expected in found
    ]
    for done in concurrent.futures.as_completed(work):
      where, ok, detail = done.result()
      if not ok:
        failures.append((where, detail))

  print(f"{len(found)} examples checked", end="")
  print(" and run" if arguments.run else "")
  for where, detail in sorted(failures):
    print(f"\nFAIL {where}\n{detail}", file=sys.stderr)
  if failures:
    print(f"\n{len(failures)} of {len(found)} examples failed", file=sys.stderr)
    return 1
  return 0


if __name__ == "__main__":
  sys.exit(main())
