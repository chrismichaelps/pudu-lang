# Pudu Systems API Architecture & Compatibility Matrix

## 1. Layered Namespace Design

Pudu separates native compatibility layers from portable abstractions so developers never confuse ISO C, POSIX, OS-specific interfaces, and portable Pudu APIs:

| Layer | Module(s) | Origin & Contract | Availability |
|---|---|---|---|
| **Native Shim** | `Std.Sys.Native` (`cbits/pudu_sys.c`) | Built-in `foreign "pudu_sys"` ABI bridge linked into both interpreter and native C11 builds | All hosted targets |
| **ISO C23** | `Std.C`, `Std.C.Types`, `Std.C.Errno`, `Std.C.Stdlib`, `Std.C.String`, `Std.C.Stdio`, `Std.C.Time`, `Std.C.Math`, `Std.C.Stdbit`, `Std.C.Stdckdint`, `Std.C.Stdatomic`, `Std.C.Limits` | ISO/IEC 9899:2024 semantics; host-queried `sizeof`/`_Alignof` and thread-local `errno` | Linux, Darwin, BSD, Windows |
| **POSIX.1-2024** | `Std.Posix`, `Unistd`, `Mman`, `Stat`, `Dlfcn`, `Time`, `Utsname`, `Signal`, `Socket`, `Resource` | POSIX.1-2024 interfaces; host-queried `O_*`, `PROT_*`, `MAP_*`, `SIG*`, `CLOCK_*`, `AF_*` | Linux, Darwin, BSD (`Err(Unavailable)` on Windows) |
| **Darwin / macOS** | `Std.Darwin` | `kqueue`, `kevent`, `mach_absolute_time`, `mach_timebase_info`, `sysctlbyname`, `arc4random` | Darwin only (`Err(Unavailable)` elsewhere) |
| **Linux UAPI** | `Std.Linux` | `epoll_create1`, `epoll_ctl`, `epoll_wait`, `eventfd`, `timerfd_create`, `getrandom`, `memfd_create`, `sysinfo` | Linux only (`Err(Unavailable)` elsewhere) |
| **BSD** | `Std.Bsd` | `kqueue`, `arc4random` | FreeBSD, OpenBSD, NetBSD, DragonFly (`Err(Unavailable)` elsewhere) |
| **Windows Win32** | `Std.Windows` | `VirtualAlloc`, `VirtualFree`, `VirtualProtect`, `GetLastError`, `GetCurrentProcessId`, `LoadLibraryA`, `GetProcAddress`, `FreeLibrary`, `QueryPerformanceCounter`/`Frequency` | Windows only (`Err(Unavailable)` elsewhere) |
| **CPU Intrinsics** | `Std.Arch` | `clz`, `ctz`, `popcnt`, `bswap16/32/64`, `rotl`, `rotr`, `bitReverse`, memory fences, spin-wait relax, runtime SIMD/crypto feature detection | All targets (hardware-accelerated on x86_64, AArch64, RISC-V) |
| **Embedded / MMIO** | `Std.Embedded` | Volatile `MmioReg` 8/16/32/64-bit register loads/stores, bit masking, plus GPIO/UART/SPI/I2C/PWM/CAN transport contracts | Hosted MMIO today; freestanding bare-metal targets require future linker/startup support |
| **Portable OS** | `Std.Os` | Cross-platform Pudu wrappers over `Std.Posix` and `Std.Windows` (`osName`, `pid`, `pageSize`, `cpuCount`, `monotonicNanos`, `allocAligned`, `mapAnonymous`/`unmap`) | Linux, Darwin, BSD, Windows |

## 2. Memory Ownership & VM Isolation

- **Distinct pointer type**: `RawPtr` (`Std.C.Types`) wraps a target-width native address (`UInt64` converted through `uintptr_t` in C) and rejects null-pointer dereferences (`Err(InvalidArg)`).
- **Zero VM arena coupling**: Allocations from `Std.C.Stdlib.malloc`/`alignedAlloc`, `Std.Posix.Mman.mmap`, and `Std.Windows.virtualAlloc` live completely outside temporary VM evaluation arenas. Arena resets never invalidate live native memory.
- **Strict allocator pairing**:
  - `Std.C.Stdlib.malloc` / `calloc` / `realloc` → `Std.C.Stdlib.free`
  - `Std.C.Stdlib.alignedAlloc` → `Std.C.Stdlib.alignedFree`
  - `Std.Posix.Mman.mmap` → `Std.Posix.Mman.munmap`
  - `Std.Windows.virtualAlloc` → `Std.Windows.virtualFree`
- **Explicit capability boundary**: Every foreign call executes inside Pudu's existing `unsafe(foreign)` capability region.

## 3. Explicit Scope Boundaries (Hosted vs Bare-Metal)

- **Supported today (Hosted)**: Full ISO C23 core, POSIX.1-2024 I/O/VM/dlfcn/clocks/sockets/rlimits, OS-specific event loops (`kqueue`/`epoll`), Win32 VM/DLL/QPC, C11 atomics (`Std.C.Stdatomic`), CPU intrinsics & runtime feature detection (`Std.Arch`), volatile MMIO register access (`Std.Embedded`), and direct `foreign "c"` / `foreign "<lib>"` FFI with structs, handles, out-params, and callbacks.
- **Explicitly deferred (Future Compiler/Linker Milestones)**:
  - `va_list` / variadic C call ABI and `setjmp`/`longjmp` (require compiler-level ABI lowering).
  - Target-specific inline assembly syntax.
  - Freestanding / bare-metal compilation mode (custom linker scripts, interrupt vector tables, libc-free startup code).
  - Automated C header binding generator (`bindgen`).

## 4. Hardening, Stability Tiers & Verification

- **Stability tiers**:
  - **Public (`@since("0.1.5")`)**: `Std.C.*`, `Std.Posix.*`, `Std.Os`, `Std.Darwin`, `Std.Linux`, `Std.Bsd`, `Std.Windows`, `Std.Arch`, `Std.Embedded`.
  - **Internal ABI Bridge**: `Std.Sys.Native` — intended as the shared foreign bridge for `Std.*` modules rather than a direct user-facing API.
- **Safety & Sanitizer Hardening**:
  - `cbits/pudu_sys.c` resolves all 183 native symbols via binary search (`bsearch`) over a strictly sorted symbol table. The constant selectors of the system bridge (`platform_os` through `c_clocks_per_sec`) are settled by the target's headers in native builds and are not resolved through this table; the interpreter keeps resolving them here ([[Pudu Sys Constants]]).
  - `ptr_read_hex` uses a bounded `_Thread_local` 8 KB buffer (chunked in `Std.C.Types.copyToBytes`) so worker threads exit with zero heap leaks under ASan/LSan.
  - Volatile MMIO operations (`mmio_read_*`/`mmio_write_*` and `Std.Embedded.readU*Checked`/`writeU*Checked`) enforce strict natural alignment and non-null checks before dereferencing.
  - `Std.C.Stdlib.HeapBlock` and `Std.Os.MappedRegion` provide distinct, non-interchangeable ownership-tracked wrappers that reject use-after-free, double-free, and double-unmap.
  - Verified under `-fsanitize=address,undefined` with 8 concurrent OS threads executing 80,000 atomic increments, isolated `errno`, and zero memory leaks.
