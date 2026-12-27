---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Eval/Concurrent/Channel.hs"
fidelity: Active
layer: 1
grammar: "[[grammar/haskell]]"
tags: [module, runtime, concurrency]
aliases: [Eval Concurrent Channel]
---

# Eval Concurrent Channel

## Purpose and interface

Layer 1 bounded queue of Pudu values. The bound applies back-pressure: a sender waits while the
queue is full. Senders and receivers wait in two separate lines from [[Eval Concurrent Line]], so
an item wakes a receiver and room wakes a sender.

| Export | Role |
|---|---|
| `Channel` | the queue, its bound, its closed flag, and its sender and receiver lines |
| `newChannel` | creates an empty channel with a bound |
| `sendTo` | waits for room, then puts an item in; fails on a closed channel |
| `receiveFrom` | waits for an item; answers `Nothing` once the channel is closed and empty |
| `receiveFromWithin` | the same for at most a number of milliseconds; the outer `Nothing` is the timeout |
| `pendingIn` | the number of items in the queue |
| `closeChannel` | marks the channel closed and wakes every sender and receiver |

## Behaviour

- The queue is a sequence of values. Items leave from the front.
- A bound of zero or less is taken as one. A channel with no room could never be sent to.
- A send that finds the channel closed fails with the message `the channel is closed`, even when the
  queue has room. A closed channel refuses new items but still hands out the items already queued.
- A send that puts an item in wakes one receiver. If room remains after the put, it also wakes one
  sender.
- A receive that takes an item wakes one sender, because it has made room. If items remain after the
  take, it also wakes one receiver, so that a left-over item is not left with no waiter.
- Closing wakes all waiting senders and all waiting receivers. Senders then fail and receivers drain
  what is queued before they see the end.

## Invariants

- The number of queued items is never above the bound.
- Every item sent is received at most once.
- The queue and the closed flag are changed inside the same atomic step as the check that decides a
  send or receive, so a sender cannot observe a stale count.
- A sender line and a receiver line never wake each other's waiters.

## Failures and negative logic

- Sending to a closed channel is a failure, not a wait.
- Receiving from a channel that is closed and empty answers the end of the channel, not a failure.
- A timed receive that expires takes nothing. Its queue and its waiters are left as they were.
- `pendingIn` reads the count without waiting and changes nothing.

## Measurements

Times are for one bounded channel, with the number of receivers given. Milliseconds, before and
after the change:

| Receivers | Before | After |
|---|---|---|
| 1 | 182 | 193 |
| 2 | 153 | 158 |
| 4 | 249 | 168 |
| 8 | 1149 | 172 |

The single-receiver time is slightly higher after the change. With more receivers, the time no
longer grows as sharply, because a sent item wakes one receiver instead of all of them.

## Dependencies and consumers

Uses [[Eval Concurrent Line]] for its two lines and the outcome type from [[Eval Io]]. Its values are
the Pudu values of [[Eval Value]]. Consumed by the parent [[Eval Concurrent]], which keeps the table
of channel handles and maps tokens to these channels.

## Resolved Grill Log

Resolved 2026-12-26.

- **Q:** Why two lines rather than one? **A:** Two lines let one item wake a receiver and one place
  wake a sender, without waking threads that wait for the other thing.
- **Q:** Why clamp the bound to one? **A:** A bound of zero would leave every send waiting forever.
  A caller writing zero asked for the smallest channel that works.
- **Q:** Why wake the next receiver when items remain? **A:** One wake per put is enough only if each
  woken receiver takes an item. A receiver woken by a put may be beaten by an arriving thread, so the
  left-over item needs its own wake.
- **Q:** Why does closing wake senders as well as receivers? **A:** A sender waiting for room of a
  channel that is closing must learn that it will never get room, and fail.

## Referenced by

[[Eval Concurrent]] · [[Eval Concurrent Line]] · [[Test Eval Waiting Line]] · [[src/Pudu/Eval/_MOC]]
