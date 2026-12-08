// Doc tag layout: sections, continuation lines, role headers, and untouched prose.
const assert = require("node:assert/strict");
const Module = require("node:module");
const test = require("node:test");

class MarkdownString {
  constructor(value) {
    this.value = value;
  }
}
const load = Module._load;
Module._load = function (request, ...rest) {
  if (request === "vscode") return { MarkdownString };
  return load.call(this, request, ...rest);
};
const { docMiddleware, formatDocText } = require("../src/docs");

const HOVER = [
  "```pudu",
  "inspectorPage : Str -> Str",
  "```",
  "",
  "since 0.1.0 · unstable: inspector",
  "",
  "Renders the inspector document.",
  "",
  "@param title   page title",
  "@param inj     injector whose signals",
  "               and layers are inspected",
  "@returns the complete document text",
  "",
  "*function in `PuduLangSmf`*",
].join("\n");

test("parameters become a list and returns its own section", () => {
  const out = formatDocText(HOVER);
  assert.match(out, /\*\*Parameters\*\*\n\n- `title` — page title\n- `inj` — injector whose signals and layers are inspected/);
  assert.match(out, /\*\*Returns\*\* the complete document text/);
  assert.ok(out.startsWith("```pudu\ninspectorPage : Str -> Str\n```"));
  assert.ok(out.endsWith("*function in `PuduLangSmf`*"));
});

test("a role header becomes the summary and examples stay fenced", () => {
  const out = formatDocText("@Smf.Store.Entities — ordered entity collection\n\n@field ids ordered keys\n@example\nlet a = 1\nlet b = 2");
  assert.ok(out.startsWith("ordered entity collection"));
  assert.match(out, /\*\*Fields\*\*\n\n- `ids` — ordered keys/);
  assert.match(out, /```pudu\nlet a = 1\nlet b = 2\n```/);
});

test("unknown tags are kept", () => {
  assert.match(formatDocText("Text.\n@custom detail"), /\*\*@custom\*\* detail/);
});

test("prose without tags is unchanged", () => {
  const prose = "Mail me@example.com.\nSecond line.";
  assert.equal(formatDocText(prose), prose);
});

test("tags inside a code fence are left alone", () => {
  const fenced = "```pudu\n@param x inside code\n```";
  assert.equal(formatDocText(fenced), fenced);
});

test("signature help documents each parameter by name", async () => {
  const help = {
    signatures: [
      {
        label: "area(width: Int, height: Int) -> Int",
        documentation: new MarkdownString("Area.\n@param width across\n@param height up"),
        parameters: [{ label: [5, 15] }, { label: [17, 28] }],
      },
    ],
  };
  const out = await docMiddleware.provideSignatureHelp(null, null, null, null, async () => help);
  assert.equal(out.signatures[0].parameters[0].documentation.value, "across");
  assert.equal(out.signatures[0].parameters[1].documentation.value, "up");
  assert.match(out.signatures[0].documentation.value, /\*\*Parameters\*\*/);
});

test("signature help falls back to place when no label names a parameter", async () => {
  const help = {
    signatures: [
      {
        label: "area(Int, Int) -> Int",
        documentation: "@param width across\n@param height up",
        parameters: [{ label: [5, 8] }, { label: [10, 13] }],
      },
    ],
  };
  const out = await docMiddleware.provideSignatureHelp(null, null, null, null, async () => help);
  assert.equal(out.signatures[0].parameters[1].documentation.value, "up");
});

test("hover and completion documentation are reformatted", async () => {
  const hover = await docMiddleware.provideHover(null, null, null, async () => ({ contents: [new MarkdownString(HOVER)] }));
  assert.match(hover.contents[0].value, /\*\*Parameters\*\*/);
  const items = await docMiddleware.provideCompletionItem(null, null, null, null, async () => [{ documentation: new MarkdownString("@returns one") }]);
  assert.equal(items[0].documentation.value, "**Returns** one");
});

const JSDOC = [
  "Assigns work. See {@link Project|the project} and {@linkcode Team}.",
  "@deprecated since 0.2.0, use {@link assignAll}",
  "@async",
  "@access private",
  "@param {Object} employee - The employee.",
  "@param {string} employee.name - The name.",
  "@param {string[]} [tags=[]] optional tags",
  "@param {...number} nums variadic",
  "@param {string=} nick closure optional",
  "@arg {?number} weight nullable",
  "@return {Promise<boolean>} whether it worked",
  "@yield {number} the next id",
  "@throws {RangeError} when out of range",
  "@exception free text failure",
  "@extends Base",
  "@default 42",
  "@example <caption>One call</caption>",
  "assign(project)",
  "  .then(done)",
  "@see {@link https://jsdoc.app|JSDoc}",
  "@see Team",
  "@todo cache it",
  "@since 0.1.0",
  "@author Jane Smith <jsmith@example.com>",
  "@foo custom",
].join("\n");

test("inline links render as code, text, or markdown links", () => {
  const out = formatDocText(JSDOC);
  assert.match(out, /See the project \(`Project`\) and `Team`\./);
  assert.match(out, /- \[JSDoc\]\(https:\/\/jsdoc\.app\)/);
});

test("param forms: types, nesting, optional, defaults, variadic, closure optional, synonyms", () => {
  const out = formatDocText(JSDOC);
  assert.match(out, /- `employee` · `Object` — The employee\.\n  - `employee\.name` · `string` — The name\./);
  assert.match(out, /- `tags` · `string\[\]` · \*optional, default `\[\]`\* — optional tags/);
  assert.match(out, /- `nums` · `\.\.\.number` — variadic/);
  assert.match(out, /- `nick` · `string` · \*optional\* — closure optional/);
  assert.match(out, /- `weight` · `\?number` — nullable/);
});

test("returns, yields, and throws keep their types; synonyms map to one section", () => {
  const out = formatDocText(JSDOC);
  assert.match(out, /\*\*Returns\*\* `Promise<boolean>` — whether it worked/);
  assert.match(out, /\*\*Yields\*\* `number` — the next id/);
  assert.match(out, /\*\*Throws\*\*\n\n- `RangeError` — when out of range\n- free text failure/);
});

test("deprecation, flags, relations, defaults, and meta read as labelled lines", () => {
  const out = formatDocText(JSDOC);
  assert.match(out, /\*\*Deprecated\*\* since 0\.2\.0, use `assignAll`/);
  assert.match(out, /\*async · private\*/);
  assert.match(out, /\*\*Extends\*\* `Base`/);
  assert.match(out, /\*\*Default\*\* `42`/);
  assert.match(out, /\*\*Since\*\* 0\.1\.0/);
  assert.match(out, /\*\*Author\*\* \[Jane Smith\]\(mailto:jsmith@example\.com\)/);
});

test("examples keep their lines and caption; see, todo, and unknown tags are listed", () => {
  const out = formatDocText(JSDOC);
  assert.match(out, /\*One call\*\n\n```pudu\nassign\(project\)\n  \.then\(done\)\n```/);
  assert.match(out, /- `Team`/);
  assert.match(out, /\*\*To do\*\*\n\n- cache it/);
  assert.match(out, /\*\*@foo\*\* custom/);
});

test("sections follow one reading order", () => {
  const out = formatDocText(JSDOC);
  const order = ["**Deprecated**", "*async", "**Parameters**", "**Returns**", "**Yields**", "**Throws**", "**Extends**", "**Example**", "**See**", "**To do**", "**Since**", "**@foo**"];
  const places = order.map((heading) => out.indexOf(heading));
  assert.ok(places.every((place) => place >= 0), "every section present");
  assert.deepEqual([...places].sort((a, b) => a - b), places);
});

test("signature help skips nested @param names when matching by place", async () => {
  const help = {
    signatures: [
      {
        label: "hire(Object, Int) -> Bool",
        documentation: "@param {Object} employee the employee\n@param {string} employee.name the name\n@param {number} salary the pay",
        parameters: [{ label: [5, 11] }, { label: [13, 16] }],
      },
    ],
  };
  const out = await docMiddleware.provideSignatureHelp(null, null, null, null, async () => help);
  assert.equal(out.signatures[0].parameters[0].documentation.value, "the employee");
  assert.equal(out.signatures[0].parameters[1].documentation.value, "the pay");
});
