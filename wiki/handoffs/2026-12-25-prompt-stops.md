# Handoff: stopping a run at the prompt (#1298)

Branch `feature/1298-prompt-stops`, on top of `feature/1277-prompt-reports`.

## State

The code is written and not tested. It has no specs, no mirrored pages and no changelog entry, and no pull request is open.

| Part | File |
| --- | --- |
| Who is told of each statement | `Eval/Watch.hs`, `Eval/State.hs` |
| Breakpoints and places | `Repl/Stop.hs` |
| Entries read in a stopped run | `Repl/Stopped.hs` |
| Commands and the waiting run | `Repl/Debug.hs`, `Repl/Dispatch.hs` |
| Imported modules' texts | `Repl/ModuleText.hs` |

## Decisions

- A run is watched only when a breakpoint is set, `+stop` is on, or it began with `:step`. It then runs in the evaluator, on a thread of its own.
- An entry in a stopped run is compiled just before the statement the run stopped at, so it is checked against the names and types there.
- What an entry binds there is gone when the run goes on; what it assigns stays.

## Next action

Build the branch, correct what the compiler reports, then try `:break`, `:step`, `:locals` and `:continue` on a loaded file before writing the specs.
