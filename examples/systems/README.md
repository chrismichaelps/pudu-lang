# Pudu Systems API Examples

End-to-end validation suite exercising Pudu's layered native Systems API (`Std.C.*`, `Std.Posix.*`, `Std.Darwin`, `Std.Linux`, `Std.Bsd`, `Std.Windows`, `Std.Arch`, `Std.Embedded`, `Std.Os`) across both the interpreter and native C11 builds.

## Run

```bash
pudu run examples/systems/SystemsSuite.pudu
pudu run --native examples/systems/SystemsSuite.pudu
```
