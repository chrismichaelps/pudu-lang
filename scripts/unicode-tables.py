#!/usr/bin/env python3
"""Write the character tables of `Std.Text.Grapheme` from the Unicode database.

  unicode-tables.py write DATA    write the table module
  unicode-tables.py check DATA    fail when the module is not what DATA gives
  unicode-tables.py cases DATA    write the test program from the published cases

DATA is a directory holding the files named in `FILES`, all of one version of
the database. Nothing is downloaded.

A character has a class, and a machine reads classes: each state says whether
the character just read begins a cluster and how many columns the cluster
takes so far. States that no text tells apart are merged, so the machine is
the smallest one that follows the rules of cluster boundaries.
"""
import argparse
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MODULE = ROOT / "packages/pudu/v0.1/lib/Std/Text/Grapheme/Table.pudu"
CASES = ROOT / "test-fixtures/stdlib/UsesGraphemeCases.pudu"
FILES = ["UnicodeData.txt", "EastAsianWidth.txt", "GraphemeBreakProperty.txt", "DerivedCoreProperties.txt",
         "emoji-data.txt", "GraphemeBreakTest.txt"]

CHARACTERS = 0x110000
BLOCK = 128
EMOJI_SELECTOR = 0xFE0F
SOFT_HYPHEN = 0xAD
# Classes are written as capitals; states and the digits of a block number as
# the characters from `0` on, none of which a text literal escapes.
FIRST_CLASS = ord("A")
FIRST_STATE = ord("0")
BLOCK_BASE = 40


def rows(data, name):
  """Each line of a file as its first and last character and its other fields."""
  for line in (data / name).read_text(encoding="utf-8").splitlines():
    fields = [field.strip() for field in line.split("#")[0].split(";")]
    if fields[0]:
      ends = fields[0].split("..")
      yield int(ends[0], 16), int(ends[-1], 16), fields[1:]


def spread(data, name, default, pick):
  """One value for every character, from the lines `pick` answers a value for."""
  held = [default] * CHARACTERS
  for first, last, fields in rows(data, name):
    value = pick(fields)
    if value is not None:
      held[first:last + 1] = [value] * (last + 1 - first)
  return held


def categories(data):
  held = ["Cn"] * CHARACTERS
  opened = None
  for line in (data / "UnicodeData.txt").read_text(encoding="utf-8").splitlines():
    fields = line.split(";")
    code = int(fields[0], 16)
    if fields[1].endswith("First>"):
      opened = code
    elif fields[1].endswith("Last>"):
      held[opened:code + 1] = [fields[2]] * (code + 1 - opened)
    else:
      held[code] = fields[2]
  return held


def classes(data):
  """What the machine needs of every character."""
  category = categories(data)
  break_of = spread(data, "GraphemeBreakProperty.txt", "Other", lambda f: f[0])
  conjunct = spread(data, "DerivedCoreProperties.txt", "", lambda f: f[1] if f[0] == "InCB" else None)
  pictographic = spread(data, "emoji-data.txt", False, lambda f: True if f[0] == "Extended_Pictographic" else None)
  emoji = spread(data, "emoji-data.txt", False, lambda f: True if f[0] == "Emoji" else None)
  east_asian = spread(data, "EastAsianWidth.txt", "N", lambda f: f[0])

  def width(code):
    kind = category[code]
    if kind in ("Mn", "Me", "Cc") or break_of[code] in ("V", "T"):
      return 0
    if kind == "Cf" and code != SOFT_HYPHEN and break_of[code] != "Prepend":
      return 0
    return 2 if east_asian[code] in ("W", "F") else 1

  held = []
  for code in range(CHARACTERS):
    columns = width(code)
    # A selector widens only an emoji that is not wide already.
    held.append((break_of[code], conjunct[code], pictographic[code], emoji[code] and columns == 1, columns,
                 code == EMOJI_SELECTOR))
  return held


CONTROLS = ("Control", "CR", "LF")
FLAG = "Regional_Indicator"
JOINED_AFTER = {
  "L": ("L", "V", "LV", "LVT"),
  "LV": ("V", "T"),
  "V": ("V", "T"),
  "LVT": ("T",),
  "T": ("T",),
}


def begin(kind, fresh=True):
  """The state after a character with nothing before it: its break property,
  whether it is an unpaired flag letter, how far an emoji sequence and a
  conjunct have come, the columns so far, whether a selector widens it, and
  whether a cluster began."""
  break_of, conjunct, pictographic, widens, columns, _ = kind
  return (break_of, break_of == FLAG, int(pictographic), int(conjunct == "Consonant"), columns, widens, fresh)


def joins(state, kind):
  """Whether a character belongs to the cluster before it."""
  before, unpaired, sequence, linked, _, _, _ = state
  break_of, conjunct, pictographic, _, _, _ = kind
  if before == "CR" and break_of == "LF":
    return True
  if before in CONTROLS or break_of in CONTROLS:
    return False
  return (break_of in JOINED_AFTER.get(before, ())
          or break_of in ("Extend", "ZWJ", "SpacingMark")
          or before == "Prepend"
          or (linked == 2 and conjunct == "Consonant")
          or (sequence == 2 and pictographic)
          or (unpaired and break_of == FLAG))


def step(state, kind):
  if state is None or not joins(state, kind):
    return begin(kind)
  _, unpaired, sequence, linked, columns, widens, _ = state
  break_of, conjunct, pictographic, _, own, selector = kind
  paired = unpaired and break_of == FLAG
  if pictographic:
    sequence = 1
  elif sequence == 1 and break_of in ("Extend", "ZWJ"):
    sequence = 2 if break_of == "ZWJ" else 1
  else:
    sequence = 0
  if conjunct == "Consonant":
    linked = 1
  elif conjunct == "Linker" and linked:
    linked = 2
  elif conjunct != "Extend":
    linked = 0
  wide = 2 if paired or (selector and widens) else max(columns, own)
  return (break_of, break_of == FLAG and not paired, sequence, linked, wide, False, False)


def machine(kinds):
  """The smallest machine: its rows of next states, how many states begin a
  cluster, and the columns of each. The state before any text is the last."""
  following = {}
  waiting = [None]
  while waiting:
    state = waiting.pop()
    if state not in following:
      following[state] = [step(state, kind) for kind in kinds]
      waiting += following[state]

  def answer(state):
    return (2, 0) if state is None else (0 if state[6] else 1, state[4])

  group = {state: answer(state) for state in following}
  while True:
    refined = {s: (answer(s), group[s], tuple(group[t] for t in following[s])) for s in following}
    order = {value: number for number, value in enumerate(sorted(set(refined.values())))}
    numbered = {state: order[value] for state, value in refined.items()}
    if len(order) == len(set(group.values())):
      break
    group = numbered
  members = {number: state for state, number in numbered.items()}
  count = len(members)
  table = [[numbered[t] for t in following[members[number]]] for number in range(count)]
  answers = [answer(members[number]) for number in range(count)]
  return table, sum(1 for began, _ in answers if began == 0), [columns for _, columns in answers]


def tables(data):
  held = classes(data)
  kinds = sorted(set(held))
  number = {kind: index for index, kind in enumerate(kinds)}
  letters = "".join(chr(FIRST_CLASS + number[kind]) for kind in held)
  blocks, order = {}, []
  for start in range(0, CHARACTERS, BLOCK):
    order.append(blocks.setdefault(letters[start:start + BLOCK], len(blocks)))
  table, fresh, columns = machine(kinds)
  assert len(kinds) <= 26 and len(table) <= BLOCK_BASE and len(blocks) <= BLOCK_BASE ** 2
  digit = lambda value: chr(FIRST_STATE + value)
  return {
    "CLASS_COUNT": len(kinds),
    "START": len(table) - 1,
    "JOINED": fresh,
    "BLOCKS": "".join(digit(b // BLOCK_BASE) + digit(b % BLOCK_BASE) for b in order),
    "CLASSES": "".join(blocks),
    "STEPS": "".join(digit(state) for row in table for state in row),
    "COLUMNS": "".join(digit(width) for width in columns),
  }


DOCS = {
  "CLASS_COUNT": "How many classes characters fall into.",
  "START": "The state before any character.",
  "JOINED": "The first state in which the character read belongs to the cluster before it.",
  "BLOCKS": "The block of classes each 128 characters use, in two digits of base 40 from `0` on.",
  "CLASSES": "The class of each character of a block, from `A` on.",
  "STEPS": "The state after each state and class, from `0` on.",
  "COLUMNS": "The columns the cluster takes so far in each state, from `0` on.",
}


def version(data):
  found = re.search(r"GraphemeBreakTest-([\d.]+)\.txt", (data / "GraphemeBreakTest.txt").read_text(encoding="utf-8"))
  return found.group(1)


def module(data):
  lines = ['@since("0.1.6")', "module Std.Text.Grapheme.Table", "",
           f"/// The version of the Unicode character database the tables were made from.",
           "///",
           "/// The tables are generated by `scripts/unicode-tables.py`. The data is copyright",
           "/// Unicode, Inc., used under the terms at https://www.unicode.org/terms_of_use.html.",
           f'export const VERSION: Str = "{version(data)}"', ""]
  for name, value in tables(data).items():
    lines.append(f"/// {DOCS[name]}")
    written = f"Int = {value}" if isinstance(value, int) else f'Bytes = "{value}".toBytes()'
    lines += [f"export const {name}: {written}", ""]
  return "\n".join(lines[:-1]) + "\n"


def cases(data):
  """A program that splits every published case and counts the wrong answers."""
  out = []
  for line in (data / "GraphemeBreakTest.txt").read_text(encoding="utf-8").splitlines():
    line = line.split("#")[0].strip()
    if line:
      clusters = [part.replace("×", " ").split() for part in line.strip("÷ ").split("÷")]
      out.append("|".join("".join(f"\\u{{{code.lower()}}}" for code in cluster) for cluster in clusters))
  body = ",\n".join(f'  "{case}"' for case in out)
  return f"""module UsesGraphemeCases

import Std.Text.Grapheme as Grapheme

/// The published cases of cluster boundaries, with `|` at each boundary.
const CASES: Array[Str] = [
{body}
]

fn main() -> Int {{
  var wrong = 0
  for written in CASES {{
    let expected = written.split("|")
    let text = expected.join("")
    if Grapheme.clusters(text) != expected || Grapheme.count(text) != expected.length() {{ wrong += 1 }}
  }}
  wrong
}}
"""


def main():
  parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
  parser.add_argument("action", choices=["write", "check", "cases"])
  parser.add_argument("data", type=Path)
  given = parser.parse_args()
  missing = [name for name in FILES if not (given.data / name).is_file()]
  if missing:
    sys.exit(f"missing from {given.data}: {', '.join(missing)}")
  if given.action == "cases":
    CASES.write_text(cases(given.data), encoding="utf-8")
  elif given.action == "write":
    MODULE.parent.mkdir(parents=True, exist_ok=True)
    MODULE.write_text(module(given.data), encoding="utf-8")
  elif MODULE.read_text(encoding="utf-8") != module(given.data):
    sys.exit(f"{MODULE.relative_to(ROOT)} is not what the data gives; run `write`")


if __name__ == "__main__":
  main()
