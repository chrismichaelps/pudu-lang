#!/usr/bin/env bash
# Run one playground program in isolation.
#
#   sandbox.sh --workdir DIR --program REL --compiler PUDU --library LIB \
#              --isolation bwrap|confined|none --memory-mb N --cpu-seconds N \
#              [--action run|fmt|lsp] -- [ARGUMENT...]
#
# `run` compiles and runs the program with the arguments after `--`, `fmt`
# writes it formatted to standard output, and `lsp` starts the language server
# with the program beside it, for the runner to ask one question of. All three
# read what a reader wrote, so all three are isolated alike.
#
# The playground runner calls this for every program and never runs one
# directly. It owns everything a program must not be able to do:
#
#   * reach the network, other processes, or the runner's environment and
#     files: under `bwrap` the program gets fresh user, network, process, IPC,
#     and host-name namespaces, a read-only view of the system, a private /tmp,
#     and an environment holding only what is set below;
#   * grow without bound: the runtime's heap is capped with GHCRTS, a built
#     program's address space, CPU time, file size, open files, and processes
#     with ulimit, and each directory held in memory by its size. The C
#     compiler a native run starts is bounded by time and file size alone;
#   * outlive the runner's decision to stop it: this script `exec`s, so the
#     runner's signal reaches bubblewrap itself, and `--die-with-parent` takes
#     everything inside down with it.
#
# A reader's arguments are only ever the program's: `--RTS` before the first of
# them ends the runtime's own options, so none can raise the heap bound or name
# a file for the runtime to write.
#
# Every program is run with `pudu run --confined`, whatever the isolation: the
# runtime itself refuses files, programs, connections, and foreign calls, and
# keeps printing, the clock, and threads.
#
# The wall-clock deadline and the output bound are the runner's, because only
# the process reading the output can tell how much has been written.
#
# `--isolation confined` runs the program with the limits, an emptied
# environment, and the runtime's confinement, and no namespaces. It is for a
# host that cannot create namespaces and runs nothing else a program could
# reach — a serverless function, whose own credentials are in an environment
# the program never receives and in files the program cannot open.
#
# `--isolation none` is the same, named for a developer's own machine, where
# bubblewrap is usually unavailable. Neither is chosen unless asked for by name. When `bwrap`
# is asked for and cannot create its namespaces, the script exits 125 without
# running anything: a playground that cannot isolate a program says so rather
# than running it anyway.
set -euo pipefail

readonly REFUSED=125

# How much each private directory inside the namespaces may hold.
readonly SCRATCH_BYTES=67108864

refuse() {
  echo "sandbox: $*" >&2
  exit "$REFUSED"
}

workdir="" program="" compiler="" library="" isolation="" memory_mb="" cpu_seconds="" action="run"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --workdir) workdir="$2"; shift 2 ;;
    --program) program="$2"; shift 2 ;;
    --compiler) compiler="$2"; shift 2 ;;
    --library) library="$2"; shift 2 ;;
    --isolation) isolation="$2"; shift 2 ;;
    --memory-mb) memory_mb="$2"; shift 2 ;;
    --cpu-seconds) cpu_seconds="$2"; shift 2 ;;
    --action) action="$2"; shift 2 ;;
    --) shift; break ;;
    *) refuse "unknown argument $1" ;;
  esac
done

[[ -d "$workdir" ]] || refuse "no work directory"
[[ "$program" =~ ^[A-Z][A-Za-z0-9_]*(/[A-Z][A-Za-z0-9_]*)*\.pudu$ ]] || refuse "the program path is not a module path"
[[ -f "$workdir/$program" ]] || refuse "no program at $program"
[[ "$memory_mb" =~ ^[1-9][0-9]*$ ]] || refuse "the memory bound is not a positive number"
[[ "$cpu_seconds" =~ ^[1-9][0-9]*$ ]] || refuse "the CPU bound is not a positive number"
case "$action" in
  run) command_line=(run --confined "$program" "$@") ;;
  fmt) command_line=(fmt --stdout "$program") ;;
  lsp) command_line=(lsp) ;;
  run-native) command_line=(run-native) ;;
  *) refuse "the action must be run, fmt, lsp, or run-native" ;;
esac
compiler="$(command -v "$compiler" 2>/dev/null)" || refuse "no compiler"
[[ -d "$library" ]] || refuse "no standard library at $library"
compiler="$(cd "$(dirname "$compiler")" && pwd -P)/$(basename "$compiler")"
library="$(cd "$library" && pwd -P)"

# Bounds every process started below inherits. The file bound is in blocks of
# 1024 bytes.
ulimit -t "$cpu_seconds"
ulimit -f 8192
ulimit -n 256
ulimit -c 0

heap="-M${memory_mb}m"

case "$isolation" in
  bwrap)
    command -v bwrap >/dev/null 2>&1 || refuse "bubblewrap is not installed"
    # Creating namespaces is what isolation is. A host that forbids it — a
    # container without user namespaces, a seccomp profile refusing unshare —
    # is found here, before the program is written anywhere it could run.
    bwrap --unshare-all --die-with-parent --ro-bind / / true >/dev/null 2>&1 \
      || refuse "bubblewrap cannot create namespaces on this host"

    # The process bound counts every process this user owns. In the runner's
    # container that is the runner and its programs; on a workstation it would
    # be the whole desktop, which is why it is set only here.
    ulimit -u 256

    binds=()
    for system in /usr /lib /lib64 /bin /sbin /etc/alternatives; do
      if [[ -e "$system" ]]; then binds+=(--ro-bind "$system" "$system"); fi
    done
    compiler_dir="$(dirname "$compiler")"
    binds+=(--ro-bind "$compiler_dir" "$compiler_dir" --ro-bind "$library" "$library")

    if [[ "$action" == "run-native" ]]; then
      # The build and the run share one namespace: the binary the compiler
      # writes is executed here, still without network, users, or anything the
      # binds do not show it. The exec keeps the runner's signal reaching the
      # program through bubblewrap. Both work on a copy of the source in memory,
      # so nothing they write reaches the host. GHCRTS bounds only the
      # compiler's heap, so the built program runs under an address-space
      # bound, which each process it starts has for itself. A missing C compiler is a host gap, not
      # isolation failing, so it answers as its own message rather than 125.
      exec bwrap \
        --unshare-all \
        --die-with-parent \
        --new-session \
        --clearenv \
        "${binds[@]}" \
        --ro-bind "$workdir" /source \
        --size "$SCRATCH_BYTES" --tmpfs /work \
        --size "$SCRATCH_BYTES" --tmpfs /tmp \
        --proc /proc \
        --dev /dev \
        --chdir /work \
        --hostname playground \
        --setenv PATH /usr/bin:/bin \
        --setenv HOME /work \
        --setenv TMPDIR /tmp \
        --setenv LANG C.UTF-8 \
        --setenv PUDU_LIB "$library" \
        --setenv GHCRTS "$heap" \
        /bin/sh -eu -c '
          command -v cc >/dev/null 2>&1 || { echo "sandbox: this runner carries no C compiler, so it cannot build a native program" >&2; exit 1; }
          cp -R /source/. /work
          "$1" --RTS build --native -o pudu-native-run "$2" || exit $?
          ulimit -v "$3"
          shift 3
          exec ./pudu-native-run "$@"
        ' sh "$compiler" "$program" "$((memory_mb * 1024))" "$@"
    fi
    exec bwrap \
      --unshare-all \
      --die-with-parent \
      --new-session \
      --clearenv \
      "${binds[@]}" \
      --bind "$workdir" /work \
      --size "$SCRATCH_BYTES" --tmpfs /tmp \
      --proc /proc \
      --dev /dev \
      --chdir /work \
      --hostname playground \
      --setenv PATH /usr/bin:/bin \
      --setenv HOME /work \
      --setenv TMPDIR /tmp \
      --setenv LANG C.UTF-8 \
      --setenv PUDU_LIB "$library" \
      --setenv GHCRTS "$heap" \
      "$compiler" --RTS "${command_line[@]}"
    ;;
  confined|none)
    # Defense in depth beside the runner's own gate: without namespaces there
    # is nothing between a native binary's system calls and this host.
    if [[ "$action" == "run-native" ]]; then
      refuse "a native program needs bubblewrap isolation; this host runs programs without namespaces"
    fi
    cd "$workdir"
    exec env -i \
      PATH=/usr/bin:/bin \
      HOME="$workdir" \
      TMPDIR="$workdir" \
      LANG=C.UTF-8 \
      PUDU_LIB="$library" \
      GHCRTS="$heap" \
      "$compiler" --RTS "${command_line[@]}"
    ;;
  *)
    refuse "isolation must be bwrap, confined, or none, not '$isolation'"
    ;;
esac
