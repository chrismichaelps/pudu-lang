---
type: module
path: "@root/website/src/Service/Playground/Sandbox.pudu"
fidelity: Active
tags: [website, playground, service]
aliases: [website Service Playground Sandbox]
---
# Website Playground Sandbox

Places each program in its own directory, runs `sandbox.sh` with arguments only, reads both streams with an output bound, stops on overflow or deadline, and removes the directory. The library's resolved directory is removed from every place a diagnostic names.

A `Native` submission is refused here before the sandbox starts unless `nativeOffered` is set (`Sandbox.NATIVE_OFF_REASON`), and again unless the settings isolate with bubblewrap: a native binary performs real system calls, and only bubblewrap's namespaces confine machine code — the interpreter runtime's refusals do not travel with it. Under bwrap the sandbox asks for the action `run-native`, which builds and runs the binary inside one namespace, on an in-memory copy of the source, and runs it under an address-space bound equal to the memory setting.

The submission's arguments line is split into words by `Play.argumentsOf` and passed to the sandbox after its own options, following `--`, so the program receives them as its argv and the sandbox reads none of them. The sandbox's options are never taken from the reader's words.

Resolved Grill Log: the sandbox exit status 125 means isolation was impossible and is reported as unavailable, never as the reader's failure.

## Grill Log

- **Q:** How is exit status 125 reported? **A:** As unavailable, because it means isolation was impossible, never as the reader's failure.
- **Q:** Does a run keep its files after it finishes? **A:** No; the program's directory is removed, and the library's resolved directory is removed from every diagnostic.
- **Q/A (#1129):** the native guard lives in the sandbox rather than the shell script because the runner owes the reader a sentence about what was refused and why; the script repeats it as defense in depth for callers that bypass this module.

## Referenced by

[[website Site]]
