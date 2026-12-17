---
type: module
path: "@root/examples/social/Service/Commands.pudu"
fidelity: Active
domain: "[[Examples]]"
subsystem: "[[Std Db]]"
grammar: "[[grammar/pudu]]"
tags: [module, example, social, service]
aliases: [Social Commands]
---

# Social Commands

## Purpose and interface

Write side of the social example. It defines the `Command` sum (`Publish`, `Reply`, `Approve`, `Withdraw`,
`Retract`, `RetractReply`) and the `Outcome` sum (`Done`, `Refused`, `Absent`, `Broke`), and exports `apply`. The
rules are fixed here: a post is at most 500 characters, a reply at most 300, and a name at most 40 (longer names
are cut). An empty body is refused. A reply or approval first confirms the post exists and answers `Absent`
otherwise. A blank author is stored as `guest`.

## Grill Log

- **Q:** Why are the length limits constants in this module? **A:** The page and the JSON edge both reach this
  module, so one definition of the limit serves both.
- **Q:** Why is a blank name stored as `guest`? **A:** An approval must belong to one identifiable reader, and a
  blank name would make every anonymous approval the same person.

## Referenced by

Api.Feed · Web.Feed · Db.Posts · Db.Approvals
