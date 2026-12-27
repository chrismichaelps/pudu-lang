---
type: module
path: "@root/lib/Std/App/Settings.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, application, configuration, typed]
aliases: [Std App Settings]
---
# Std App Settings
## Purpose
A program's configuration read as a type the program declares, with every wrong setting reported in one pass.
## Interface
`load[T](file)` — the settings of type `T` from the named document, the environment and the arguments, with the active profile. `consulting[T](settings)` — adds to an existing configuration the environment and argument values for the names of `T`. `read[T](settings)` — reads `T` from a configuration already read. `explain(problem)` — one line for each mistake.

`Mistake` — the key, the layer that supplied the setting when there was one, what was expected, and what was found. A mistake does not keep the value that was found.

`SettingsError` — a configuration that could not be discovered, or the list of mistakes.
## Governance and algorithm
**A setting is named by its path in the type.** A field `server.port` of the type reads the setting `server.port`, whichever layer supplied it. The type is the schema, so the program does not keep a second list of names.

**Every mistake is reported together.** Missing, malformed and out-of-range settings are gathered from one read, so a deployment is corrected once and not once per restart.

**The mistake names its layer and says how to set it.** A missing setting is reported with the key and the environment variable that would set it. A malformed one is reported with the layer it came from, so a program refusing to start says where the bad value was written.

**Values are reported by kind.** A mistake that is a type mismatch names the kind of value found, such as text or a number, and not the text itself, so a password written in the wrong setting is not repeated in a message that might be logged. A value that breaks a declared rule is shown with its measure, such as a port beyond its range, because the rule is what the message is about.

**A list is one setting.** A mistake inside a list is reported under the list's name, and a configuration writes a list with commas.

**The type's names are added to the layers on demand.** `consulting` looks up only the names the type reads, so the whole environment does not become configuration and a type can be read beside an application's own configuration.

**Reading is the rules' job.** A value that has the right type but breaks a declared rule, such as a port beyond its range, is reported by the same rule machinery that checks JSON in [[Std Json Rules]].
## Grill Log
- **Q:** Report only the first mistake? **A:** No; all of them, together. _Rationale:_ a deployment corrected one setting per restart is a slow loop, and the cost is paid at the worst time. _Rejected:_ fail-fast reading.
- **Q:** Print the value that was wrong? **A:** Only its kind, except for a rule breach. _Rationale:_ a value in the wrong setting is often a secret, and a diagnostic is a place secrets get copied. _Rejected:_ echoing every value.
- **Q:** Read every environment variable into the configuration? **A:** No; only the names the type reads. _Rationale:_ the whole environment is not the program's configuration. _Rejected:_ importing the environment wholesale.
## Referenced by
[[src/Std/_MOC]] · [[Std App]] · [[Std App Config]] · [[Std App Typed Texts]] · [[Std Json Rules]]
