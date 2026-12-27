---
date: 2026-12-26
cover: One ticket, two people?
---

# Ownership made simple

You cannot use a concert ticket twice, and your program should not either. See which values have one owner, how to give them away, and how to lend them with `&`.

## The program

Most values can be used as often as you like. One that has something to do when it ends, by implementing `Drop`, belongs to one place at a time. Lend it with `&` to let a function look at it, and pass it without `&` to give it away.

```pudu
module Tickets

import Std.Io as Io

type Ticket = { seat: Str }

impl Drop for Ticket {
  fn drop(self: &mut Self) -> () {
    let _ = Io.writeLine("Seat " + self.seat + " is used")
    ()
  }
}

fn look(ticket: &Ticket) -> Str { "Your seat is " + ticket.seat }

fn enter(ticket: Ticket) -> () {
  let _ = Io.writeLine("Welcome to seat " + ticket.seat)
}

fn main() -> () {
  let ticket = Ticket{seat: "A7"}
  let _ = Io.writeLine(look(&ticket))
  enter(ticket)
  let _ = Io.writeLine("Enjoy the show")
}
```

```output
Your seat is A7
Welcome to seat A7
Seat A7 is used
Enjoy the show
```

Try to enter a second time and the compiler answers before the program runs, because the ticket was already given away.

## Your challenge

Make a library `Book` with a `drop`, a `read` function that borrows it, and a `giveBack` function that takes it. Give it back, then read it again. Which error code do you get?

## Keep reading

The chapter on [ownership](/docs/ownership) explains the rules and the messages behind them.
