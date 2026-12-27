// A service run by `pudu run --watch` keeps answering while its sources do not
// compile, tells its pages why, loses no request between two starts, and is
// left alone by a source it does not use. A service that takes long to listen
// loses no request either.
//
// Usage: node test/watch-service.mjs <path-to-pudu>

import { spawn } from "node:child_process";
import { mkdirSync, mkdtempSync, realpathSync, rmSync, writeFileSync } from "node:fs";
import { get } from "node:http";
import { createServer } from "node:net";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import process from "node:process";

const given = process.argv[2];
if (!given) {
  console.error("usage: node test/watch-service.mjs <path-to-pudu>");
  process.exit(2);
}
const executable = given.includes("/") ? resolve(given) : given;
// A listening socket is handed from one start to the next where the system can
// pass a descriptor between processes.
const portKept = process.platform !== "win32";

const freePort = () =>
  new Promise((found) => {
    const probe = createServer();
    probe.listen(0, "127.0.0.1", () => {
      const { port } = probe.address();
      probe.close(() => found(port));
    });
  });

const service = (at) => `module Main

import Said as Said
import Std.App.Reload as Reload
import Std.Http as Http
import Std.Http.Server as Server
import Std.Http.Server.Reply as Reply
import Std.Http.Server.Route as Route
import Std.Result as Result

fn main() -> Int {
  let routes = Route.routing(&[Route.get("/", fn(_asked: Route.Request) -> Http.Response { Reply.text(200, Said.greeting()) })])
  let steps = Result.unwrapOr(Reload.watched(), [])
  let target = Server.Server{..Server.server(&routes), middleware: steps}
  match Server.listenAndServe(&target, "127.0.0.1", ${at}, 0) {
    case Ok(_) => 0
    case Err(_) => 1
  }
}
`;

// What the program takes before it listens, as a large one takes to compile.
const slowMs = 12000;
const slowService = (at) => `module Main

import Std.Concurrent as Concurrent
import Std.Io as Io
import Std.Net as Net

fn main() -> Int {
  let _ = Concurrent.sleep(${slowMs})
  match Net.listen("127.0.0.1", ${at}) {
    case Ok(listener) => answering(&listener)
    case Err(problem) => refused("{problem}")
  }
}

fn refused(reason: Str) -> Int {
  Io.writeLine("cannot listen: " + reason)
  1
}

fn answering(listener: &Net.Listener) -> Int {
  while true {
    if let Ok(connection) = Net.accept(listener) {
      let _sent = Net.sendText(&connection, "HTTP/1.1 200 OK\\r\\ncontent-length: 4\\r\\nconnection: close\\r\\n\\r\\nslow")
      let _finished = Net.finish(&connection)
      let _closed = Net.close(&connection)
    }
  }
  0
}
`;

const root = realpathSync(mkdtempSync(join(tmpdir(), "pudu-watch-service-")));
const failures = [];
const file = (name) => join(root, name);
const said = (text) => `module Said\n\nexport fn greeting() -> Str { ${text} }\n`;
const wait = (ms) => new Promise((done) => setTimeout(done, ms));

const port = await freePort();
const slowPort = await freePort();
const ask = (path, at = port, timeout = 15000) =>
  new Promise((done) => {
    const request = get({ host: "127.0.0.1", port: at, path, agent: false, timeout }, (answer) => {
      let body = "";
      answer.setEncoding("utf8");
      answer.on("data", (chunk) => (body += chunk));
      answer.on("end", () => done({ status: answer.statusCode, body }));
      answer.on("error", (problem) => done({ refused: problem.code ?? "cut" }));
    });
    request.on("timeout", () => request.destroy(new Error("no answer")));
    request.on("error", (problem) => done({ refused: problem.code ?? problem.message }));
  });
const until = async (holds, timeoutMs = 20000) => {
  const started = Date.now();
  while (Date.now() - started < timeoutMs) {
    if (await holds()) return true;
    await wait(20);
  }
  return false;
};
const expect = (held, what) => {
  if (!held) failures.push(what);
  return held;
};

writeFileSync(file("Said.pudu"), said('"one"'));
writeFileSync(file("Main.pudu"), service(port));
writeFileSync(file("Unused.pudu"), "module Unused\n\nexport fn nothing() -> Int { 0 }\n");

const slowRoot = join(root, "slow");
mkdirSync(slowRoot);
writeFileSync(join(slowRoot, "pudu.toml"), '[package]\nname = "slow"\nversion = "0.1.0"\n');
writeFileSync(join(slowRoot, "Main.pudu"), slowService(slowPort));

// A request sent while a service starts again waits for it, however long the
// service takes, and the service listens on the same port.
const slowly = async () => {
  const slow = spawn(executable, ["run", "--watch", join(slowRoot, "Main.pudu")], { cwd: slowRoot, stdio: ["ignore", "pipe", "pipe"] });
  let shown = "";
  slow.stdout.on("data", (chunk) => (shown += chunk));
  slow.stderr.on("data", (chunk) => (shown += chunk));
  try {
    if (!expect(await until(async () => (await ask("/", slowPort)).body === "slow", 40000), `the slow service never answered:\n${shown}`)) return;
    writeFileSync(join(slowRoot, "Main.pudu"), `${slowService(slowPort)}\n// Saved again.\n`);
    expect(await until(() => shown.includes("starting again")), "the slow service was not started again");
    await wait(500);
    const waited = await ask("/", slowPort, 40000);
    if (portKept) expect(waited.body === "slow", `a request was lost while the slow service started: ${waited.refused}\n${shown}`);
    expect(await until(async () => (await ask("/", slowPort)).body === "slow", 40000), `the slow service did not listen again:\n${shown}`);
  } finally {
    const stopped = new Promise((done) => slow.on("exit", done));
    slow.kill("SIGTERM");
    await Promise.race([stopped, wait(10000)]);
  }
};
const slowChecked = slowly();

const watcher = spawn(executable, ["run", "--watch", file("Main.pudu")], { cwd: root, stdio: ["ignore", "pipe", "pipe"] });
let output = "";
watcher.stdout.on("data", (chunk) => (output += chunk));
watcher.stderr.on("data", (chunk) => (output += chunk));

const measured = {};
try {
  if (!expect(await until(async () => (await ask("/")).body === "one"), "the service never answered")) throw new Error(`no service:\n${output}`);

  // A mistake leaves the running program answering, and its pages are told.
  writeFileSync(file("Said.pudu"), said("1 +"));
  expect(await until(async () => (await ask("/_pudu/reload")).body?.includes("Said.pudu:3:")), "the page was not told of the mistake");
  expect((await ask("/")).body === "one", "the service stopped for a source that does not compile");
  expect(output.includes("Said.pudu:3:"), "the terminal does not show the mistake");

  // Undoing it starts nothing, and clears what the page was told.
  const before = (await ask("/_pudu/reload")).body.split("\n")[0];
  writeFileSync(file("Said.pudu"), said('"one"'));
  expect(await until(async () => (await ask("/_pudu/reload")).body === before), "the mistake was not cleared, or the service started again");

  // A source nothing imports starts nothing.
  writeFileSync(file("Unused.pudu"), "module Unused\n\nexport fn nothing() -> Int { 1 }\n");
  expect(await until(() => output.includes("Unused.pudu changed, nothing the program uses")), "an unused source was not said to be unused");
  expect((await ask("/_pudu/reload")).body === before, "an unused source started the service again");

  // Asked without a pause across a change, no request is refused.
  let answered = 0;
  const refused = [];
  let asking = true;
  const asker = (async () => {
    while (asking) {
      const answer = await ask("/");
      if (answer.status === 200) answered += 1;
      else refused.push(answer.refused ?? answer.status);
    }
  })();
  await wait(200);
  const saved = Date.now();
  writeFileSync(file("Said.pudu"), said('"two"'));
  expect(await until(async () => (await ask("/")).body === "two"), "a change was not picked up");
  measured.changeMs = Date.now() - saved;
  asking = false;
  await asker;
  measured.answered = answered;
  // A request the old program had taken when it was stopped is cut, not refused.
  const turnedAway = refused.filter((reason) => reason === "ECONNREFUSED");
  if (portKept) expect(turnedAway.length === 0, `${turnedAway.length} requests were refused while it started again`);
} finally {
  const stopped = new Promise((done) => watcher.on("exit", done));
  watcher.kill("SIGTERM");
  await Promise.race([stopped, wait(10000)]);
  expect((await ask("/")).refused === "ECONNREFUSED", "the port is still held after the watcher stopped");
  await slowChecked;
  rmSync(root, { recursive: true, force: true });
}

if (failures.length > 0) {
  console.error("watch-service:\n  " + failures.join("\n  ") + "\n--- output ---\n" + output);
  process.exit(1);
}
console.log(JSON.stringify(measured));
