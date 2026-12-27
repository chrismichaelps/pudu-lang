"""Runs native programs through the playground sandbox under bubblewrap.

Usage: python3 test/playground-isolation.py --pudu PATH

Each case builds and runs one program with the sandbox's own bounds. The host
must be able to create namespaces; one that cannot fails the gate, because the
bounds would then go unchecked.
"""

import argparse
import os
import pathlib
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
SANDBOX = ROOT / "website" / "playground" / "sandbox.sh"
LIBRARY = ROOT / "packages" / "pudu" / "v0.1" / "lib"
MEMORY_MB = 256
CPU_SECONDS = 60
WALL_SECONDS = 180

ANSWERS = """module Main

fn main() -> Int {
  print("answered {arguments().join("+")}")
  0
}
"""

# Writes beside the source and into the source's own read-only copy.
WRITES = """module Main

fn told(name: Str, path: Str) {
  match writeFile(path, "left") {
    case Ok(_) => print("{name} written")
    case Err(_) => print("{name} refused")
  }
}

fn main() -> Int {
  told("work", "/work/left.txt")
  told("source", "/source/left.txt")
  told("library", "/usr/left.txt")
  0
}
"""

# Grows one array to several times the memory bound.
GROWS = """module Main

fn main() -> Int {
  var held = [0]
  var turn = 0
  while turn < 200000000 {
    held = held.push(turn)
    turn = turn + 1
  }
  print("grew to {held.length()}")
  0
}
"""

failures = []


def expect(name, held, detail):
    print(f"{'ok  ' if held else 'FAIL'}  {name}")
    if not held:
        failures.append(name)
        print(detail)


def run(pudu, source, *words):
    """Runs `source` natively with `words`; answers the result and the names left on the host."""
    with tempfile.TemporaryDirectory() as work:
        (pathlib.Path(work) / "Main.pudu").write_text(source)
        finished = subprocess.run(
            [str(SANDBOX), "--workdir", work, "--program", "Main.pudu", "--compiler", pudu,
             "--library", str(LIBRARY), "--isolation", "bwrap", "--memory-mb", str(MEMORY_MB),
             "--cpu-seconds", str(CPU_SECONDS), "--action", "run-native", "--", *words],
            stdin=subprocess.DEVNULL, capture_output=True, text=True, timeout=WALL_SECONDS)
        return finished, sorted(os.listdir(work))


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("--pudu", required=True)
    pudu = os.path.abspath(parser.parse_args().pudu)

    answered, left = run(pudu, ANSWERS, "-M1g", "two words")
    shown = f"exit {answered.returncode}\n{answered.stdout}\n{answered.stderr}"
    expect("a native program is given the reader's words as they are",
           answered.returncode == 0 and "answered -M1g+two words" in answered.stdout, shown)
    expect("a build leaves nothing beside the source", left == ["Main.pudu"], str(left))

    wrote, left = run(pudu, WRITES)
    shown = f"exit {wrote.returncode}\n{wrote.stdout}\n{wrote.stderr}"
    expect("a program writes only into memory", "work written" in wrote.stdout, shown)
    expect("the source is read-only", "source refused" in wrote.stdout, shown)
    expect("the system is read-only", "library refused" in wrote.stdout, shown)
    expect("what a program writes never reaches the host", left == ["Main.pudu"], str(left))

    grew, _ = run(pudu, GROWS)
    shown = f"exit {grew.returncode}\n{grew.stdout}\n{grew.stderr}"
    expect("a program that grows without bound is stopped",
           grew.returncode not in (0, 125) and "grew to" not in grew.stdout and "error[" not in grew.stderr, shown)

    if failures:
        sys.exit(f"{len(failures)} playground isolation checks failed")
    print("all playground isolation checks passed")


if __name__ == "__main__":
    main()
