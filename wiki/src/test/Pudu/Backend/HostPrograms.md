---
type: module
path: "@root/test/Pudu/Backend/HostPrograms.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
aliases: [Backend Host Programs]
---
# Backend Host Programs

Export hostSuccessPrograms, hostCountedPrograms, hostFailurePrograms,
hostLibraryPrograms and hostRefusalPrograms: the
float and lane kernels, clocks and surroundings, files and handles, cells,
locks, channels and threads, tasks and scopes, and tables of functions.
Counted programs also run under the counted-allocation harness; refusal
programs pin failures inside tasks, scopes and kernels with their spans.

## Resolved Grill Log

Every expectation is what the interpreter prints for the same program.
Programs that read the clock or the machine assert relations, never values.
A machine's own answer cannot reach an expectation: the temporary root leaves
the text before any window is cut from it, and a refusal is cut before the
system's own reason, which one operating system words as a permission and
another as an inappropriate type. The same holds for the math library:
a kernel whose last bit is the library's (`floatCbrt(27.0)` is one bit above
three on glibc) reaches a written expectation only through a relation, and
hostLibraryPrograms prints such kernels in full with the interpreter's
output on the same machine as the only expectation.

Resolved Grill Log: use an odd number of lanes and non-finite operands in
each zip operation, so a vectorized implementation must also preserve the
scalar tail, signed zero and unordered comparisons.

## Failing async entries (#1245)

`hostFailurePrograms` holds the async-entry programs that end in a failure, as
(label, source, expected stdout, expected stderr) tuples: cold tasks, awaits and
async lambdas, scopes joining their children on every way out, a failed child of
an inner scope leaving through the outer one, and a failed await inside a loop
joining the scope it leaves. Each expects status 1 and the rendered error on
standard error. They moved out of the counted list, and
[[Backend Native Tests]] and [[Backend Text Leak Tests]] run them.

## Modification time and executable path

The counted file program checks `modifiedTime` and `executablePath`. A missing path
refuses with the file system's getModificationTime diagnostic. An existing file reports
a time between ten minutes ago and one second ahead of the clock. `executablePath`
succeeds with a path that exists. The expected output gains the refusal line and two
`true` lines.

## Mutex close (#935)

The mutex program checks immediate retirement, self-close, repeated close and
rejection of new owners while a closer waits for another thread to release.

## Seek program

The counted host program opens a reader and runs `seekReader` between `readChunk` calls. It covers a position past the end, a negative position and a seek on a closed handle. A second program seeks an appender, which is refused. The expected text is updated to the output of the new lines.

`pipeProgram` runs a reader and a writer on two threads against one named pipe, with either of them arriving late, so the answer cannot depend on scheduling (#1504).

## Grill Log

- **Q:** Why separate counted and library host programs? **A:** Counted programs check allocation, and library programs check the host interface, so each has its own list.
- **Q:** Why do the failing async-entry programs have their own list? **A:** A failing entry exits with status 1 and writes its error to standard error, which the success and counted lists do not express, so the failure corpus carries the stderr expectation beside stdout (#1245).
- **Q:** Why are host refusals checked as refusals? **A:** A host call that fails must refuse with its own diagnostic, not succeed with a default value.
- **Q:** Does the seek program cover refusals as well as successes? **A:** Yes. A negative position, a closed handle and an appender are each in a program.

## Referenced by

[[Backend Native Tests]] · [[Backend Text Leak Tests]] · [[Native Host Services]]

## Native desktop (#856)

Resolved Grill Log: Compare invalid desktop calls and their error precedence with the interpreter without opening a window.

## Native audio (#857)

Resolved Grill Log: Compare audio validation and unsupported operations against the interpreter.

## Native task result layouts (#956)

Resolved Grill Log: cover deferred tasks with stored callable inputs, selected success layouts and scope failures across joined and awaited tasks.
