---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Repl/Dispatch.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.5
depth_status: MEDIUM
coupling: 6.0
interface_stability: 0.85
tags: [module, medium]
aliases: [Repl Dispatch]
---

# Repl Dispatch

## Purpose

Run one colon command against the prompt context and report the next session, so that the loop only reads and submits.

## Interface

### Signatures

```haskell
continuationLine :: ReplContext -> InputT IO (Maybe Text)
runCommand :: ReplContext -> Session -> Command -> InputT IO (Maybe Session)
runMacro :: ReplContext -> Session -> Text -> Text -> InputT IO Session
runSource :: ReplContext -> Session -> Text -> InputT IO Session
```

The module is called by [[Pudu REPL]] for each colon entry.

### Governance

- Every command answers the next session, or nothing when the session ends. The loop does not inspect a command's result beyond that.
- Commands that read another source, such as `:script`, `:cmd` and `:` (repeat), enqueue lines through [[Repl Script]] and return; the loop reads them as entries.
- `readNext` reports `stopped: more than 64 scripts were reading one another` when [[Repl Script]] refuses the lines, and the waiting lines are dropped.
- An entry that ends the process ends only itself: the status it ended with is reported and the session continues.
- `:uses <name>` prints the lines of the loaded file and of the entered text that read the name, from [[Repl Uses]]. Without a name it prints its usage. A name the session does not hold is reported as not in scope, and a name held but read nowhere is reported as `nothing uses 'name'`.
- `:set` with no argument shows the settings, as `:show settings` does. `:unset` with no argument prints its usage and changes nothing.
- An unknown command names the one command it is one slip from, when there is one (see [[Repl Command]]), and otherwise points at `:?`. The session is returned unchanged.
- `:main` runs the program's `main` with the arguments given, or with the `args` setting when none are given. It awaits `main` when it answers a task.
- `:save` reports how many statements were left out when the session declares its own `main`, which the saved module keeps. See [[Repl Save]].
- `:def` keeps a function from `Str` to `Str` under a name that runs no command, whole or abbreviated. A name
  that is a whole command or an abbreviation of one (`:def l ...` where `:l` runs `:load`) is refused with the
  command it runs, so the defined name cannot shadow a command the reader types. Its function is checked to
  take a `Str` and answer a `Str` before it is kept.
- An entry that reads the last result (`it`) is checked against the session before it is submitted. When the
  result can no longer be named, an entry that means something without it goes on; any other is refused with
  the reason, and the session is unchanged.
- Moved out of [[Pudu REPL]], which keeps the loop. The loop reads a line, continues it while it is open, and hands colon entries here.

### Linkage

- **Requires:** [[Repl Context]], [[Repl Command]], [[Repl Script]], [[Repl Shell]], [[Repl Startup]], [[Repl Listing]], [[Repl Held]], [[Repl Options]], [[Repl Answer]], [[Repl Lookup]], [[Repl Uses]].
- **Consumed by:** [[Pudu REPL]].

## Algorithm

Match the parsed command from [[Repl Command]] to its handler. Each handler reads the fields of the context it needs, prints through `say`, and returns the next context. An ending command returns nothing.

## Negative Logic (Prohibited Paths)

- `:doc`, `:info` and `:instances` answer through [[Repl Lookup]], which reads the session's world from [[Repl Session]] (`inspectWorld`). The handler prints the answer and returns the context it was given.
- No command evaluates program text itself; submission belongs to [[Repl Session]].
- No command reads the terminal directly; reads go through [[Repl Script]].

## Edge Cases

- `:` alone repeats the last command. With no earlier command it reports that nothing is repeated.
- A command that fails prints its message and returns the context it was given, so a mistake changes nothing.

## Depth

DEPTH 0.5 (MEDIUM). One table of handlers over the context; the value is in keeping the loop small.

## Grill Log

- **Q:** Why does `:set` alone show the settings rather than print usage? **A:** The settings are what a bare `:set` asks about, and `:show settings` already prints them. _Rationale:_ one answer for the same question. _Rejected:_ a usage message, which the reader would have to answer by typing `:show settings`. `:unset` alone has no such answer, since clearing a setting needs its name.
- **Q:** Why move dispatch out of the loop? **A:** The loop should only read and submit; the commands are many and change often. _Rationale:_ a loop that also holds every command grows with each new one, and the commands can then be tested without the terminal. _Rejected:_ keeping every command in the loop.

## Referenced by

[[src/Pudu/Repl/_MOC]] · [[Pudu REPL]] · [[Repl Uses]]
