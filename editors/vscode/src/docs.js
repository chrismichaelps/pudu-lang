// Doc comment tags laid out as markdown sections for hover, completion, and signature help.
// The server sends each doc line on its own line; markdown folds single breaks into spaces,
// so `@param` lines would otherwise run into one paragraph.

const { MarkdownString } = require("vscode");

const SUBJECT_TAGS = new Set(["param", "field", "throws", "typeParam"]);
const VERBATIM_TAGS = new Set(["example"]);

const SECTIONS = [
  { tag: "param", heading: "Parameters", layout: "list" },
  { tag: "typeParam", heading: "Type parameters", layout: "list" },
  { tag: "field", heading: "Fields", layout: "list" },
  { tag: "returns", heading: "Returns", layout: "prose" },
  { tag: "throws", heading: "Throws", layout: "list" },
  { tag: "example", heading: "Example", layout: "fenced" },
  { tag: "see", heading: "See", layout: "list" },
];
const KNOWN_TAGS = new Set(SECTIONS.map((section) => section.tag));

const TAG_LINE = /^\s*@([a-z][A-Za-z]*)(?:\s+(.*))?$/;
const ROLE_HEADER = /^\s*@[A-Z][\w.]*\s+—\s*(.*)$/;
const FENCE = /^\s*```/;

function openTag(line) {
  const found = TAG_LINE.exec(line);
  if (!found) return null;
  const name = found[1];
  const rest = (found[2] || "").trim();
  if (!SUBJECT_TAGS.has(name)) return { name, subject: null, body: rest ? [rest] : [] };
  const space = rest.search(/\s/);
  const subject = space < 0 ? rest : rest.slice(0, space);
  const text = space < 0 ? "" : rest.slice(space).trim();
  return { name, subject: subject || null, body: text ? [text] : [] };
}

function trimBlank(lines) {
  let start = 0;
  let end = lines.length;
  while (start < end && !lines[start].trim()) start += 1;
  while (end > start && !lines[end - 1].trim()) end -= 1;
  return lines.slice(start, end);
}

/** Splits doc lines into the description before the first tag and the tags in order. */
function parseDoc(lines) {
  const description = [];
  const tags = [];
  let open = null;
  lines.forEach((line, index) => {
    const header = index === 0 ? ROLE_HEADER.exec(line) : null;
    if (header) {
      if (header[1]) description.push(header[1]);
      return;
    }
    const tag = openTag(line);
    if (tag) {
      open = tag;
      tags.push(tag);
    } else if (open) {
      open.body.push(line);
    } else {
      description.push(line);
    }
  });
  tags.forEach((tag) => {
    tag.body = trimBlank(tag.body);
  });
  return { description: trimBlank(description), tags };
}

function joined(tag) {
  if (VERBATIM_TAGS.has(tag.name)) return tag.body.join("\n");
  return tag.body.map((line) => line.trim()).filter(Boolean).join(" ");
}

function listed(tag) {
  const text = joined(tag);
  if (!tag.subject) return `- ${text}`;
  return text ? `- \`${tag.subject}\` — ${text}` : `- \`${tag.subject}\``;
}

function section({ tag, heading, layout }, tags) {
  const found = tags.filter((each) => each.name === tag);
  if (found.length === 0) return "";
  if (layout === "prose") return `**${heading}** ${found.map(joined).join(" ")}`;
  if (layout === "fenced") return `**${heading}**\n\n${found.map((each) => "```pudu\n" + joined(each) + "\n```").join("\n\n")}`;
  return `**${heading}**\n\n${found.map(listed).join("\n")}`;
}

function other(tag) {
  const subject = tag.subject ? ` ${tag.subject}` : "";
  const text = joined(tag);
  return `**@${tag.name}**${subject}${text ? ` ${text}` : ""}`;
}

/** One doc block as markdown: its description, then a section per kind of tag. */
function renderDoc(lines) {
  const { description, tags } = parseDoc(lines);
  const blocks = [description.join("\n"), ...SECTIONS.map((each) => section(each, tags))];
  tags.filter((tag) => !KNOWN_TAGS.has(tag.name)).forEach((tag) => blocks.push(other(tag)));
  return blocks.filter(Boolean).join("\n\n");
}

function isDocBlock(lines) {
  return lines.some((line) => TAG_LINE.test(line)) || (lines.length > 0 && ROLE_HEADER.test(lines[0]));
}

/** Rewrites every paragraph outside code fences that carries doc tags; leaves the rest as sent. */
function formatDocText(text) {
  if (typeof text !== "string" || !text.includes("@")) return text;
  const out = [];
  let paragraph = [];
  let fenced = false;
  const flush = () => {
    if (paragraph.length === 0) return;
    out.push(isDocBlock(paragraph) ? renderDoc(paragraph) : paragraph.join("\n"));
    paragraph = [];
  };
  for (const line of text.split("\n")) {
    if (FENCE.test(line)) {
      if (!fenced) flush();
      fenced = !fenced;
      out.push(line);
    } else if (fenced) {
      out.push(line);
    } else if (!line.trim()) {
      flush();
      out.push("");
    } else {
      paragraph.push(line);
    }
  }
  flush();
  return out.join("\n");
}

function formatMarkdown(value) {
  if (typeof value === "string") return formatDocText(value);
  if (value instanceof MarkdownString) {
    const next = new MarkdownString(formatDocText(value.value), value.supportThemeIcons);
    next.isTrusted = value.isTrusted;
    next.supportHtml = value.supportHtml;
    next.baseUri = value.baseUri;
    return next;
  }
  if (value && typeof value.value === "string" && value.language) return value;
  return value;
}

function markdownText(value) {
  if (typeof value === "string") return value;
  return value && typeof value.value === "string" ? value.value : "";
}

/** Each parameter's `@param` text: by the name in its label, or by place when no label names one. */
function parameterDocs(signature) {
  const params = parseDoc(markdownText(signature.documentation).split("\n")).tags.filter((tag) => tag.name === "param");
  const names = (signature.parameters || []).map((parameter) => {
    const label = Array.isArray(parameter.label) ? signature.label.slice(parameter.label[0], parameter.label[1]) : String(parameter.label);
    const colon = label.indexOf(":");
    return colon > 0 ? label.slice(0, colon).trim() : null;
  });
  if (names.some(Boolean)) {
    return names.map((name) => {
      const tag = params.find((each) => name && each.subject === name);
      return tag ? joined(tag) : null;
    });
  }
  return params.length === names.length ? params.map(joined) : names.map(() => null);
}

function formatSignatureHelp(help) {
  if (!help || !Array.isArray(help.signatures)) return help;
  help.signatures.forEach((signature) => {
    const described = parameterDocs(signature);
    (signature.parameters || []).forEach((parameter, index) => {
      if (!parameter.documentation && described[index]) parameter.documentation = new MarkdownString(described[index]);
    });
    if (signature.documentation) signature.documentation = formatMarkdown(signature.documentation);
  });
  return help;
}

function formatCompletionItem(item) {
  if (item && item.documentation) item.documentation = formatMarkdown(item.documentation);
  return item;
}

function formatCompletions(result) {
  if (!result) return result;
  const items = Array.isArray(result) ? result : result.items;
  (items || []).forEach(formatCompletionItem);
  return result;
}

function formatHover(hover) {
  if (!hover || !Array.isArray(hover.contents)) return hover;
  hover.contents = hover.contents.map(formatMarkdown);
  return hover;
}

/** Language client middleware applying the doc layout to every documentation surface. */
const docMiddleware = {
  provideHover: async (document, position, token, next) => formatHover(await next(document, position, token)),
  provideCompletionItem: async (document, position, context, token, next) =>
    formatCompletions(await next(document, position, context, token)),
  resolveCompletionItem: async (item, token, next) => formatCompletionItem(await next(item, token)),
  provideSignatureHelp: async (document, position, context, token, next) =>
    formatSignatureHelp(await next(document, position, context, token)),
};

module.exports = { docMiddleware, formatDocText, parseDoc, renderDoc };
