// @Test.CrossTargets — builds one constants program for every desktop target
// whose compiler is present, checks the file it wrote, runs it where this
// machine can, and compares the values that differ between systems. Each
// target builds twice: as one C unit and split into several.
//
//   node test/cross-targets.mjs [--require <triple>,<triple>]
//
// A required target whose compiler is missing fails instead of being skipped.

import { spawnSync } from 'node:child_process'
import { closeSync, mkdtempSync, openSync, readSync, rmSync, writeFileSync } from 'node:fs'
import { tmpdir } from 'node:os'
import { join } from 'node:path'

const PUDU = process.env.PUDU ?? 'pudu'
const BUILD_TIMEOUT = 300_000
const RUN_TIMEOUT = 60_000
const SPLIT_UNITS = 3

const ELF_MACHINE = { aarch64: 183, x86_64: 62 }
const PE_MACHINE = { aarch64: 0xaa64, x86_64: 0x8664 }
const MACHO_CPU = { aarch64: 0x0100000c, x86_64: 0x01000007 }

const elf = (arch) => (bytes) => bytes.readUInt32BE(0) === 0x7f454c46 && bytes.readUInt16LE(18) === ELF_MACHINE[arch]
const macho = (arch) => (bytes) => bytes.readUInt32LE(0) === 0xfeedfacf && bytes.readUInt32LE(4) === MACHO_CPU[arch]
const pe = (arch) => (bytes) => {
  const header = bytes.readUInt32LE(0x3c)
  return bytes.toString('latin1', 0, 2) === 'MZ' && bytes.readUInt16LE(header + 4) === PE_MACHINE[arch]
}

// platformOs, sizeof(long), O_CREAT, MAP_ANONYMOUS, AF_INET6, EAGAIN
const LINUX = [1, 8, 64, 32, 10, 11]
const MACOS = [2, 8, 512, 4096, 30, 35]
const WINDOWS = [6, 4, -1, -1, -1, 11]

const ARCH_ID = { x86_64: 1, aarch64: 2 }
const target = (triple, arch, format, values) =>
  ({ triple, arch, format: format(arch), expected: [...values, ARCH_ID[arch]].join(' ') })

const TARGETS = [
  target('aarch64-apple-darwin', 'aarch64', macho, MACOS),
  target('x86_64-apple-darwin', 'x86_64', macho, MACOS),
  target('aarch64-linux-gnu', 'aarch64', elf, LINUX),
  target('x86_64-linux-gnu', 'x86_64', elf, LINUX),
  target('aarch64-linux-musl', 'aarch64', elf, LINUX),
  target('x86_64-linux-musl', 'x86_64', elf, LINUX),
  target('aarch64-w64-mingw32', 'aarch64', pe, WINDOWS),
  target('x86_64-w64-mingw32', 'x86_64', pe, WINDOWS),
]

const PROGRAM = `module Main

import Std.C.Errno as Errno
import Std.C.Types as CTypes
import Std.Posix.Mman as Mman
import Std.Posix.Socket as Socket
import Std.Posix.Unistd as Unistd
import Std.Sys.Native as Sys

fn main() -> Int {
  let system = unsafe(foreign) { Sys.i32ToInt(Sys.platformOs()) }
  let machine = unsafe(foreign) { Sys.i32ToInt(Sys.platformArch()) }
  let values = [system, CTypes.sizeofLong(), Unistd.oCreat(), Mman.mapAnonymous(), Socket.afInet6(), Errno.eagain(), machine]
  print(values.map(fn(value) => show(value)).join(" "))
  0
}
`

const run = (command, args, timeout) => spawnSync(command, args, { encoding: 'utf8', timeout })
const present = (command) => run('sh', ['-c', `command -v ${command}`], 5_000).status === 0

// The command that starts a built file here, or null where nothing can.
const runner = ({ triple, arch }, file) => {
  const native = arch === (process.arch === 'arm64' ? 'aarch64' : 'x86_64')
  if (triple.endsWith('apple-darwin') && process.platform === 'darwin')
    return native || run('arch', ['-x86_64', '/usr/bin/true'], 5_000).status === 0 ? [file] : null
  if (triple.endsWith('linux-gnu') && process.platform === 'linux') {
    if (native) return [file]
    return present(`qemu-${arch}`) ? [`qemu-${arch}`, '-L', `/usr/${triple}`, file] : null
  }
  if (triple.endsWith('mingw32') && process.platform === 'win32' && native) return [file]
  return null
}

// A Linux machine runs every glibc target it requires, natively or emulated.
const mustRun = ({ triple }) =>
  required.has(triple) && process.platform === 'linux' && triple.endsWith('linux-gnu')

const readHead = (file) => {
  const head = Buffer.alloc(4096)
  const handle = openSync(file, 'r')
  try { readSync(handle, head, 0, head.length, 0) } finally { closeSync(handle) }
  return head
}

const requireAt = process.argv.indexOf('--require')
const required = new Set(requireAt < 0 ? [] : process.argv[requireAt + 1].split(','))
const unknown = [...required].filter((name) => !TARGETS.some(({ triple }) => triple === name))
if (unknown.length > 0) throw new Error(`unknown target: ${unknown.join(', ')}`)

const root = mkdtempSync(join(tmpdir(), 'pudu-cross-'))
const source = join(root, 'Main.pudu')
writeFileSync(source, PROGRAM)

const check = (chosen, units) => {
  const file = join(root, `${chosen.triple}-${units}`)
  const built = spawnSync(PUDU, ['build', source, '--native', '--target', chosen.triple, '-o', file], {
    encoding: 'utf8',
    timeout: BUILD_TIMEOUT,
    env: { ...process.env, PUDU_CACHE: 'off', PUDU_C_UNITS: String(units) },
  })
  const said = `${built.stdout}${built.stderr}`
  if (built.status !== 0) {
    if (said.includes('E6002') && !required.has(chosen.triple)) return { skipped: 'no compiler' }
    return { failure: `build failed\n${said}` }
  }
  if (/warning:/.test(said)) return { failure: `the C compiler warned\n${said}` }
  if (!chosen.format(readHead(file))) return { failure: 'the file is for another system or machine' }
  const command = runner(chosen, file)
  if (command === null)
    return mustRun(chosen) ? { failure: 'no emulator runs this target' } : { passed: 'built' }
  const ran = run(command[0], command.slice(1), RUN_TIMEOUT)
  const answer = ran.stdout.trim()
  return ran.status === 0 && answer === chosen.expected
    ? { passed: 'built and ran' }
    : { failure: `expected "${chosen.expected}", got "${answer}" (status ${ran.status})\n${ran.stderr}` }
}

let failures = 0
let passes = 0
try {
  for (const chosen of TARGETS) {
    const whole = check(chosen, 1)
    const outcome = whole.passed ? check(chosen, SPLIT_UNITS) : whole
    if (outcome.failure) { failures += 1; console.error(`FAIL ${chosen.triple}: ${outcome.failure}`) }
    else if (outcome.passed) { passes += 1; console.log(`ok ${chosen.triple}: ${outcome.passed}`) }
    else console.log(`skip ${chosen.triple}: ${outcome.skipped}`)
  }
} finally {
  rmSync(root, { recursive: true, force: true })
}
if (failures > 0 || passes === 0) process.exit(1)
