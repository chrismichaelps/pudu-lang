// A live run end to end, with this script as the screen: a stranger, a wrong
// token and a token sent too slowly are turned away, a commit and the events it answers cross, and
// a program whose screen closed ends with the status that starts it again.
//
// Usage: node test/live-run.mjs <path-to-pudu>
import { spawn } from "node:child_process";
import { connect, createServer } from "node:net";
import { strict as assert } from "node:assert";
import { fileURLToPath } from "node:url";

const TAPPED = 1;
const ADD_ONE = 1;
const CLOSED = 75;
const TOKEN = "0123456789abcdef0123456789abcdef";
const LIMIT_MS = 60_000;
const TRICKLE_MS = 400;

const pudu = process.argv[2] ?? "pudu";
const program = fileURLToPath(new URL("../examples/mobile/Counter.pudu", import.meta.url));
const pause = (ms) => new Promise((done) => setTimeout(done, ms));

const freePort = () =>
  new Promise((done) => {
    const probe = createServer().listen(0, "127.0.0.1", () => {
      const { port } = probe.address();
      probe.close(() => done(port));
    });
  });

// Connects once the program listens, and says hello with `hello`.
async function join(port, hello) {
  for (const started = Date.now(); Date.now() - started < LIMIT_MS; await pause(50)) {
    const socket = connect(port, "127.0.0.1");
    const opened = await new Promise((done) => {
      socket.once("connect", () => done(true));
      socket.once("error", () => done(false));
    });
    if (opened) {
      socket.write(hello);
      return socket;
    }
  }
  throw new Error("the program never listened");
}

// Commits in order, each the bytes after its length.
async function* commits(socket) {
  let held = Buffer.alloc(0);
  for await (const chunk of socket) {
    held = Buffer.concat([held, chunk]);
    while (held.length >= 4 && held.length >= 4 + held.readUInt32LE(0)) {
      const end = 4 + held.readUInt32LE(0);
      yield held.subarray(4, end);
      held = held.subarray(end);
    }
  }
}

function event(kind, tag) {
  const bytes = Buffer.alloc(20);
  bytes.writeUInt32LE(tag, 0);
  bytes.writeUInt32LE(kind, 4);
  return bytes;
}

const ended = (socket) => new Promise((done) => socket.once("close", done).on("error", () => {}).resume());

// Sends the rest of the token a byte at a time, slower than the program waits
// for it; true when every byte went out before the program closed the socket.
async function trickle(socket) {
  let closed = false;
  socket.once("close", () => (closed = true)).on("error", () => {}).resume();
  for (const byte of TOKEN.slice(1)) {
    await pause(TRICKLE_MS);
    if (closed) return false;
    socket.write(byte);
  }
  await pause(TRICKLE_MS);
  socket.destroy();
  return !closed;
}

const port = await freePort();
const running = spawn(pudu, ["run", program], {
  env: { ...process.env, PUDU_LIVE: `${port}:${TOKEN}` },
  stdio: ["ignore", "ignore", "pipe"],
});
let complaints = "";
running.stderr.on("data", (text) => (complaints += text));
const status = new Promise((done) => running.once("exit", (code) => done(code)));
const watchdog = setTimeout(() => running.kill("SIGKILL"), LIMIT_MS);

try {
  await ended(await join(port, "GET / HTTP/1.1\r\nHost: localhost\r\n\r\n"));
  await ended(await join(port, "f".repeat(TOKEN.length)));
  assert.equal(await trickle(await join(port, TOKEN[0])), false, "a token sent too slowly is turned away");

  const screen = await join(port, TOKEN);
  const shown = commits(screen);
  const first = (await shown.next()).value;
  assert.ok(first.includes("Count: 0"), "the first commit shows the program's first screen");
  for (const count of [1, 2, 3]) {
    screen.write(event(TAPPED, ADD_ONE));
    const next = (await shown.next()).value;
    assert.ok(next.includes(`Count: ${count}`), `tap ${count} shows its count`);
  }
  screen.destroy();
  assert.equal(await status, CLOSED, complaints);
  console.log("live run: strangers refused, 3 taps answered, closed screen reported");
} finally {
  clearTimeout(watchdog);
  running.kill();
}
