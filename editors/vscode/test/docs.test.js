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
