// Doc comment layout for hover, completion, and signature help.
// The server sends each doc line on its own line; markdown folds single breaks into spaces,
// so tag lines would otherwise run into one paragraph. The client rewrites the text instead.

const { MarkdownString } = require("vscode");
const { opensTag } = require("./parse");
const { parameterTexts, renderDoc } = require("./render");

const FENCE = /^\s*```/;

function isDocBlock(lines) {
  return lines.some((line, index) => opensTag(line, index === 0));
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
  return value;
}

function markdownText(value) {
  if (typeof value === "string") return value;
  return value && typeof value.value === "string" ? value.value : "";
}

/** The parameter names a signature label writes as `name: type`, or null where it writes none. */
function labelNames(signature) {
  return (signature.parameters || []).map((parameter) => {
    const label = Array.isArray(parameter.label) ? signature.label.slice(parameter.label[0], parameter.label[1]) : String(parameter.label);
    const colon = label.indexOf(":");
    return colon > 0 ? label.slice(0, colon).trim() : null;
  });
}

function formatSignatureHelp(help) {
  if (!help || !Array.isArray(help.signatures)) return help;
  help.signatures.forEach((signature) => {
    const described = parameterTexts(markdownText(signature.documentation).split("\n"), labelNames(signature));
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

module.exports = { docMiddleware, formatDocText };
