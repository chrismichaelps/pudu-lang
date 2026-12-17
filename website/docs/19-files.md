# Files and the system

Programs read files, write output, and ask the machine questions. In Pudu every one of those can fail, so every one returns a `Result`, and nothing reaches the outside world except through a standard library call you can see.

## Output

`Std.Io` writes to the program's standard output and error output:

```pudu
module Report

import Std.Io as Io

/// A score table, one line per row.
const REPORT: Array[Str] = ["name   score", "ada       95", "grace    100"]

fn main() -> Result[(), Str] {
  Io.writeLines(&REPORT)?
  Ok(())
}
```

```output
name   score
ada       95
grace    100
```

| Function | Writes |
| --- | --- |
| `Io.writeLine(text)` | one line to standard output |
| `Io.writeLines(&lines)` | several lines, stopping at the first failure |
| `Io.writeErrorLine(text)` | one line to standard error |
| `Io.writeValue(value)` | any value, rendered as text |

## Reading and writing files

A whole file is read with `Io.read` and written with `Io.write`. Both use plain text paths and answer a `Result` whose error says what went wrong:

```pudu
module Notes

import Std.Env as Env
import Std.Io as Io

/// Writes two notes to a file, reads them back, and removes the file.
fn keepNotes(path: Str) -> Result[Array[Str], Str] {
  Io.write(path, "first note\n")?
  Io.appendLine(path, "second note")?
  let lines = Io.readLines(path)?
  Io.remove(path)?
  Ok(lines)
}

fn main() {
  let path = Io.join(Env.temporaryDirectory(), "pudu-notes-example.txt")
  print("keepNotes(path) = {keepNotes(path)}")
  print("exists(path)    = {Io.exists(path)}")
}
```

```output
keepNotes(path) = Ok(["first note", "second note"])
exists(path)    = false
```

Because every call answers a `Result`, `?` gives a function a straight line through the steps that stops at the first one that fails.

## Large files

`Io.read` holds a whole file in memory. For a file that may be large, fold over it one line at a time instead; only the current chunk is ever held:

```pudu
module Totals

import Std.Env as Env
import Std.Io as Io
import Std.Option as Option
import Std.Text as Text

/// Adds a line's whole number to a running total; other lines add nothing.
fn addLine(total: Int, line: Str) -> Int = total + Option.unwrapOr(Text.wholeOf(line), 0)

fn main() {
  let path = Io.join(Env.temporaryDirectory(), "pudu-totals-example.txt")
  match Io.writeFileLines(path, &["10", "20", "not a number", "12"]) {
    case Ok(_) => {
      let total = Io.foldLines(path, 0, addLine)
      let _removed = Io.remove(path)
      print("foldLines(path, 0, addLine) = {total}")
    }
    case Err(problem) => print("could not prepare the file: {problem}")
  }
}
```

```output
foldLines(path, 0, addLine) = Ok(42)
```

`Io.forEachLine` does the same when there is nothing to accumulate, and `Std.Json.foldLines` and `Std.Csv.foldRows` read structured files the same way.

## Paths

`Std.Path` builds and takes apart paths without touching the filesystem:

```pudu
module Paths

import Std.Path as Path

fn main() {
  let report = Path.joinAll(&["reports", "2026", "summary.csv"])
  print("nameOf          = {Path.nameOf(report)}")
  print("stemOf          = {Path.stemOf(report)}")
  print("extensionOf     = {Path.extensionOf(report)}")
  print("withExtension   = {Path.nameOf(Path.withExtension(report, "json"))}")
  print("normalize       = {Path.normalize("reports/./2026/../2027") == Path.join("reports", "2027")}")
}
```

```output
nameOf          = summary.csv
stemOf          = summary
extensionOf     = Some("csv")
withExtension   = summary.json
normalize       = true
```

## Directories

| Function | Does |
| --- | --- |
| `Io.list(directory)` | the names a directory holds |
| `Io.listPaths(directory)` | the same names, joined to the directory |
| `Io.makeDirectory(path)` | creates a directory and any parents it needs |
| `Io.exists(path)` | whether something is there |
| `Fs.metadata(path)` | size, kind, and permissions |
| `Fs.removeTree(path)` | removes a directory and everything under it |
| `Fs.writeTextAtomically(path, text)` | replaces a file so no reader ever sees it half written |

## The environment

`Std.Env` answers questions about how the program was started:

```pudu
module Settings

import Std.Env as Env
import Std.Option as Option
import Std.Text as Text

/// The port named by PUDU_EXAMPLE_PORT, or 8080.
fn portSetting() -> Int {
  Option.unwrapOr(Text.wholeOf(Env.variableOr("PUDU_EXAMPLE_PORT", "8080")), 8080)
}

fn main() {
  print("port    = {portSetting()}")
  print("verbose = {Env.hasFlag("--verbose")}")
}
```

```output
port    = 8080
verbose = false
```

| Function | Answers |
| --- | --- |
| `Env.all()` | every argument |
| `Env.at(position)` | one argument, or `None` |
| `Env.hasFlag(flag)` | whether an exact argument was given |
| `Env.option(name)` | the value after a named argument, as in `--port 80` |
| `Env.variable(name)` | an environment variable, or `None` |
| `Env.variableOr(name, fallback)` | an environment variable, or a fallback |

For a program with many options, [Std.Args](/module/Std.Args) declares them, checks them, and writes the help text.

## Other programs

[Std.Process](/module/Std.Process) starts other programs, writes to their input, and reads their output, with the same `Result` on every step.
