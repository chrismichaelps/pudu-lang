---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Posix/Unistd.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, posix, file, process]
aliases: [Std Posix Unistd]
---

# Std Posix Unistd

## Purpose and interface

File descriptor and process calls from POSIX `<unistd.h>`.

- `type PipeFds = { readFd, writeFd }`.
- Open flags: `oRdonly`, `oWronly`, `oRdwr`, `oCreat`, `oExcl`, `oTrunc`, `oAppend`, `oNonblock`,
  `oCloexec`. Access modes: `fOk`, `rOk`, `wOk`, `xOk`. `sysconf` names: `scPagesize`, `scNprocessorsOnln`.
- Descriptors: `open`, `close`, `read`, `write`, `pread`, `pwrite`, `lseek`, `fsync`, `ftruncate`, `dup`,
  `dup2`, `pipe`, `isatty`, `access`, `unlink`.
- Process and identity: `getpid`, `getppid`, `getuid`, `geteuid`, `getgid`, `getegid`, `sysconf`.

Every call checks availability first and answers `Unavailable` on a host without POSIX.

## Grill Log

- **Q:** Why does `access` answer a Bool rather than the native status?
  **A:** The native call returns zero when access is allowed, so the function converts that to `true`
  at this boundary and callers never read the inverted value.
- **Q:** Why does `read` take a raw pointer rather than a byte array?
  **A:** The native call writes into the memory it is given, and a byte array would need copying in and
  out, so the caller supplies the buffer.

## Referenced by

[[Std Posix]]
