// Every request a mobile program can send must reach code that does
// something on each host. A handler that reads its arguments and returns
// leaves the program waiting for an answer that never comes.
import { readFileSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const root = join(dirname(fileURLToPath(import.meta.url)), "../packages/pudu/v0.1");
const failures = [];

// Requests a host reads and has nothing to do for, and why. The program is
// promised no answer to these.
const NOTHING_TO_DO = new Map(Object.entries({
  "Android PUDU_UI_BADGE": "launchers count the application's notifications themselves",
  "Android PUDU_UI_REVIEW": "the system has no rating prompt",
}));

// Strings are matched first, so a comment mark inside one is left alone.
const uncommented = (text) =>
  text.replace(/"(?:[^"\\\n]|\\.)*"|\/\*[\s\S]*?\*\/|\/\/[^\n]*/g, (found) => (found[0] === '"' ? found : ""));
const read = (path) => uncommented(readFileSync(path, "utf8"));
const readAll = (folder, pattern) =>
  readdirSync(join(root, folder)).filter((name) => pattern.test(name)).map((name) => read(join(root, folder, name))).join("\n");

/** The text between the brace that opens at or after `from` and its match. */
const blockFrom = (text, from) => {
  const open = text.indexOf("{", from);
  let depth = 0;
  for (let at = open; at < text.length; at++) {
    if (text[at] === "{") depth++;
    if (text[at] === "}" && --depth === 0) return text.slice(open + 1, at);
  }
  return "";
};

const routes = (text) => new Map([...text.matchAll(/\[(PUDU_UI_\w+)\]\s*=\s*(pudu_\w+)/g)].map((found) => [found[1], found[2]]));

const functionBody = (text, name) => {
  const found = new RegExp(`static void ${name}\\([^;{]*\\)\\s*\\{`).exec(text);
  return found === null ? null : blockFrom(text, found.index + found[0].length - 1);
};

/** The statements left once argument reads and discards are taken away. */
const work = (body) => body.split(";").map((part) => part.trim()).filter((part) => part !== "" && part !== "}"
  && !/^\(void\)\s*\w+$/.test(part)
  && !/^(const )?\w+ \**(\w+ = (\(\w+\))?pudu_(word|text|node_id)\([^()]*\)(,\s*\**)?)+$/.test(part)
  && !/^(\(void\)\s*)?pudu_(word|text)\([^()]*\)$/.test(part));

const android = readAll("cbits", /^pudu_android_.*\.[ch]$/);
const ios = readAll("cbits", /^pudu_ios_.*\.[hm]$/);
const java = new Map(readdirSync(join(root, "android/org/pudu")).filter((name) => name.endsWith(".java"))
  .map((name) => [name.slice(0, -5), read(join(root, "android/org/pudu", name))]));

const javaBodies = (type, method) => {
  const text = java.get(type) ?? "";
  return [...text.matchAll(new RegExp(`static [\\w<>\\[\\], .]+ ${method}\\([^)]*\\)\\s*(throws [\\w, ]+)?\\{`, "g"))]
    .map((found) => blockFrom(text, found.index + found[0].length - 1).trim());
};

const androidRoutes = routes(android), iosRoutes = routes(ios);
if (androidRoutes.size < 100 || iosRoutes.size < 100) failures.push("a host's route table was not found");

for (const request of new Set([...androidRoutes.keys(), ...iosRoutes.keys()])) {
  if (!androidRoutes.has(request)) failures.push(`${request} has no handler on Android`);
  if (!iosRoutes.has(request)) failures.push(`${request} has no handler on iOS`);
}

for (const [host, table, text] of [["Android", androidRoutes, android], ["iOS", iosRoutes, ios]]) {
  for (const [request, handler] of table) {
    const body = functionBody(text, handler);
    const excused = NOTHING_TO_DO.has(`${host} ${request}`);
    if (body === null) failures.push(`${request}: ${handler} is not defined on ${host}`);
    else if (work(body).length === 0 && !excused) failures.push(`${request}: ${handler} does nothing on ${host}`);
    else if (work(body).length > 0 && excused) failures.push(`${request}: ${handler} is listed as doing nothing on ${host} and does something`);
  }
}

// The Android bridge passes a request on to the class that serves it.
for (const [, method] of new Set([...android.matchAll(/pudu_bridge\w*\(env, "(\w+)"/g)].map((found) => [found[0], found[1]]))) {
  const bodies = javaBodies("PuduBridge", method);
  if (bodies.length === 0) failures.push(`PuduBridge.${method} is called and not defined`);
  for (const body of bodies) {
    if (body === "") failures.push(`PuduBridge.${method} does nothing`);
    const passed = /^(return )?(Pudu\w+)\.(\w+)\([^;]*\);$/.exec(body);
    if (passed !== null && javaBodies(passed[2], passed[3]).some((inner) => inner === "")) {
      failures.push(`${passed[2]}.${passed[3]} does nothing`);
    }
  }
}

if (failures.length > 0) {
  console.error(`mobile handlers: every request must be served or refused.\n\n  ${failures.join("\n  ")}\n`);
  process.exit(1);
}
console.log(JSON.stringify({ android: androidRoutes.size, ios: iosRoutes.size, nothingToDo: NOTHING_TO_DO.size }));
