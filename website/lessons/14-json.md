---
date: 2026-12-27
cover: This 2 is not a 2
---

# JSON: this 2 is not a 2

A pizza order arrives from an app and says two slices, but your program says no. The 2 is right there. JSON is the text two programs use to talk to each other, and in this lesson you write it, read it, and find out exactly what is wrong when it is wrong.

## Writing JSON

JSON is text with a few rules: a curly brace, a name, a colon, a value, and a comma before the next one. A record that `derives Json.Encode` knows how to become JSON, and one that `derives Json.Decode` knows how to come back.

```pudu
module Main

import Std.Json as Json

type Order = { name: Str, slices: Int }
  derives Json.Encode, Json.Decode

fn main() {
  let order = Order{name: "Ana", slices: 2}
  print(Json.encode(&order.encode()))
}
```

```output
{"name":"Ana","slices":2}
```

Ana has quotes around her and the 2 does not. In JSON, quotes mean text.

## Reading asks two questions

Somebody else wrote the text you read, so ask whether it is JSON at all, and then whether it is an order. `read` asks the first question and `take` asks the second. The slashes are there only because the JSON is typed inside a Pudu text; an app sends it without them.

```pudu
module Main

import Std.Json as Json

type Order = { name: Str, slices: Int }
  derives Json.Encode, Json.Decode

fn read(text: Str) -> Str {
  match Json.decode(text) {
    case Ok(json) => take(&json)
    case Err(why) => "Not JSON: {Json.explain(&why)}"
  }
}

fn take(json: &Json.Json) -> Str {
  match Order.decode(json) {
    case Ok(order) => "{order.name} wants {order.slices} slices"
    case Err(why) => "Bad order: {Json.explainDecode(&why)}"
  }
}

fn main() {
  print(read("\{\"name\": \"Ana\", \"slices\": 2\}"))
  print(read("\{\"name\": \"Ana\", \"slices\": \"2\"\}"))
  print(read("\{\"name\": \"Ana\" \"slices\": 2\}"))
  print(read("\{\"name\": \"Ana\", \"sli"))
  print(read("\{\"name\": \"Ana\"\}"))
}
```

```output
Ana wants 2 slices
Bad order: at slices: expected an integer, found text
Not JSON: expected a comma or a closing brace at 15
Not JSON: unterminated string
Bad order: at slices: expected an integer, found nothing
```

The second order is the one from the story: its 2 is in quotes, so it is a piece of text and not a number. The third forgot a comma, the fourth lost its second half on the way, and the last never said how many slices. The program answers all five and keeps running.

When a value may be left out, say so in the type. `@default("1") slices: Int` reads a missing value as one slice, and `note: Option[Str]` reads a missing note as `None`.

## A whole night of orders

A type made of orders reads a list of them, and the message says which one is wrong. Lists count from zero, so `orders[1]` is Ben.

```pudu
module Main

import Std.Json as Json

type Order = { name: Str, slices: Int } derives Json.Decode

type Night = { orders: Array[Order] } derives Json.Decode

fn read(text: Str) -> Str {
  match Json.decode(text) {
    case Ok(json) => take(&json)
    case Err(why) => "Not JSON: {Json.explain(&why)}"
  }
}

fn take(json: &Json.Json) -> Str {
  match Night.decode(json) {
    case Ok(night) => "{night.orders.length()} orders tonight"
    case Err(why) => "Bad order: {Json.explainDecode(&why)}"
  }
}

fn main() {
  let ana = "\{\"name\": \"Ana\", \"slices\": 2\}"
  let ben = "\{\"name\": \"Ben\", \"slices\": \"2\"\}"
  print(read("\{\"orders\": [{ana}, {ben}]\}"))
}
```

```output
Bad order: at orders[1].slices: expected an integer, found text
```

## Your challenge

Give `Order` an optional drink. Send one order with it and one without it, then send a number as the drink and read the message. Everything in this lesson works in the [playground](/playground).

## Keep reading

The chapter on [data formats](/docs/data-formats) covers JSON built by hand, CSV, and TOML, and the one on [derives](/docs/derives) shows how to rename a field.
