# Data formats

Programs exchange data as text: JSON between services, CSV from spreadsheets, TOML in configuration files. The standard library reads each into ordinary Pudu values and writes them back, and a malformed document is always a `Result` you handle rather than a crash.

## JSON

A JSON document is a `Json` value, a sum type with one variant for each kind of JSON value:

| Variant | JSON |
| --- | --- |
| `Null` | `null` |
| `Boolean(Bool)` | `true`, `false` |
| `Number(Int)` | a whole number |
| `Fractional(Str)` | a number with a fraction, kept as its exact text |
| `Text(Str)` | a string |
| `List(Array[Json])` | an array |
| `Object(Array[(Str, Json)])` | an object, with its keys in the order they were written |

### Reading

`Json.decode` reads text. The accessors each answer an `Option`, because the value might not be the kind asked for:

```pudu
module ReadJson

import Std.Json as Json
import Std.Option as Option

/// A user as the JSON below describes one.
type User = { name: Str, age: Int, admin: Bool }

/// The user a JSON object describes; "admin" may be left out.
fn userFrom(value: &Json.Json) -> Option[User] {
  let name = Json.asText(&Json.field(value, "name")?)?
  let age = Json.asInt(&Json.field(value, "age")?)?
  let admin = match Json.field(value, "admin") {
    case Some(flag) => Option.unwrapOr(Json.asBool(&flag), false)
    case None => false
  }
  Some(User{name: name, age: age, admin: admin})
}

/// A user record as a service might send it.
const TEXT: Str = "\{\"name\": \"Ada\", \"age\": 36, \"languages\": [\"English\", \"French\"]\}"

fn main() {
  match Json.decode(TEXT) {
    case Ok(value) => print("userFrom(value) = {userFrom(&value)}")
    case Err(problem) => print("not JSON: {problem}")
  }
}
```

```output
userFrom(value) = Some(User{name: "Ada", age: 36, admin: false})
```

`userFrom` uses `?` on each `Option`: if any field is missing or has the wrong kind, the whole function answers `None`. When a document does not decode, `Json.explain(&problem)` describes where and why in words a person can act on.

### Writing

A value is built with `Json.object` and `Json.list`, then written compactly with `Json.encode` or across lines with `Json.encodePretty`:

```pudu
module WriteJson

import Std.Json as Json

/// One item on a task list.
type Task = { title: Str, done: Bool, estimate: Int }

/// A task as a JSON object.
fn taskJson(item: Task) -> Json.Json {
  Json.object(&[
      ("title", Json.Text(item.title)),
      ("done", Json.Boolean(item.done)),
      ("estimate", Json.Number(item.estimate)),
    ])
}

fn main() {
  let tasks = [Task{title: "write", done: true, estimate: 3}, Task{title: "review", done: false, estimate: 1}]
  let document = Json.object(&[("tasks", Json.list(&tasks.map(taskJson)))])
  let text = Json.encode(&document)
  print(text)
  print("round trip: {Json.decode(text) == Ok(document)}")
}
```

```output
{"tasks":[{"title":"write","done":true,"estimate":3},{"title":"review","done":false,"estimate":1}]}
round trip: true
```

Text is escaped on the way out, and reading what was written gives back an equal value.

A record or sum can instead derive both directions: `derives Json.Encode, Json.Decode` writes the
encoder and decoder a person would, honouring `@json("name")` renames, `@skip`, and
`@default(value)`, and a decode error names the path to the field that failed, such as
`at lines[0].qty: expected an integer, found text`. See [Derives](/docs/derives).

## CSV

`Csv.parseTable` reads CSV whose first row names the columns. A row can then be read by column name:

```pudu
module Spreadsheet

import Std.Csv as Csv
import Std.Map as Map
import Std.Option as Option
import Std.Text as Text

/// A table of players, one quoted name containing a comma.
const TEXT: Str = "name,team,points\nada,red,12\ngrace,blue,30\n\"lin, jr\",red,8\n"

/// The points a team's players scored together.
fn teamPoints(table: &Csv.Table, team: Str) -> Int {
  var total = 0
  for row in Csv.records(table) {
    if Map.getOr(&row, "team", "") == team {
      total = total + Option.unwrapOr(Text.wholeOf(Map.getOr(&row, "points", "0")), 0)
    }
  }
  total
}

fn main() {
  match Csv.parseTable(TEXT) {
    case Ok(table) => {
      print("names            = {Csv.column(&table, "name")}")
      print("teamPoints(red)  = {teamPoints(&table, "red")}")
    }
    case Err(problem) => print("not CSV: {problem}")
  }
  print(Csv.render(&[["name", "note"], ["ada", "said \"hello\""]]))
}
```

```output
names            = Some(["ada", "grace", "lin, jr"])
teamPoints(red)  = 20
name,note
ada,"said ""hello"""
```

Quoted fields, commas inside quotes, and doubled quotes are handled in both directions. For a file too large to hold, `Csv.foldRows(path, start, step)` reads it one row at a time.

## TOML

Configuration is usually TOML. `Std.Toml.Read.read` parses a document, and `Toml.path` walks dotted keys:

```pudu
module Configuration

import Std.Option as Option
import Std.Toml as Toml
import Std.Toml.Read as TomlRead

/// A server's settings, with a default for each one left out.
type Settings = { host: Str, port: Int, debug: Bool }

/// The settings a TOML document gives.
fn settingsFrom(document: &Toml.Toml) -> Settings {
  let host = match Toml.path(document, "server.host") {
    case Some(value) => Option.unwrapOr(Toml.asText(&value), "127.0.0.1")
    case None => "127.0.0.1"
  }
  let port = match Toml.path(document, "server.port") {
    case Some(value) => Option.unwrapOr(Toml.asWhole(&value), 8080)
    case None => 8080
  }
  let debug = match Toml.path(document, "debug") {
    case Some(value) => Option.unwrapOr(Toml.asBoolean(&value), false)
    case None => false
  }
  Settings{host: host, port: port, debug: debug}
}

/// A configuration file.
const TEXT: Str = "debug = true\n\n[server]\nhost = \"0.0.0.0\"\nport = 9000\n"

fn main() {
  match TomlRead.read(TEXT) {
    case Ok(document) => print("{settingsFrom(&document)}")
    case Err(problem) => print("not TOML: {problem}")
  }
}
```

```output
Settings{host: "0.0.0.0", port: 9000, debug: true}
```

Every setting in `settingsFrom` has a default, so a configuration file only needs to name what it changes.

## More formats

| Module | Reads and writes |
| --- | --- |
| [Std.Yaml](/module/Std.Yaml) | YAML documents |
| [Std.Xml](/module/Std.Xml) | XML documents and their attributes |
| [Std.Bytes](/module/Std.Bytes) | hex and base64 |
| [Std.Archive.Zip](/module/Std.Archive.Zip) and [Std.Archive.Tar](/module/Std.Archive.Tar) | archives |
| [Std.Compress.Gzip](/module/Std.Compress.Gzip) | gzip compression |
