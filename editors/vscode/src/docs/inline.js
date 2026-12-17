// Inline tags and author addresses turned into markdown.

const URL = /^(?:https?|mailto):/i;

// `[text]{@link target}`, `{@link target|text}`, `{@link target text}`, `{@link target}`,
// and the `linkcode`, `linkplain`, `tutorial`, and `code` variants.
const LINK = /(?:\[([^\]]+)\])?\{@(link|linkcode|linkplain|tutorial|code)\s+([^}|\s]+)(?:\s*\|\s*|\s+)?([^}]*)\}/g;
const INHERIT = /\{@inheritdoc\}/gi;

function linked(kind, target, text) {
  const label = text.trim();
  if (kind === "code") return "`" + [target, label].filter(Boolean).join(" ") + "`";
  if (URL.test(target)) {
    const shown = label || target;
    return `[${kind === "linkcode" ? "`" + shown + "`" : shown}](${target})`;
  }
  if (kind === "linkplain") return label || target;
  if (label && kind !== "linkcode") return `${label} (\`${target}\`)`;
  return "`" + (label || target) + "`";
}

/** A line with its inline tags rendered. */
function renderInline(text) {
  return text
    .replace(LINK, (_, before, kind, target, after) => linked(kind, target, before || after || ""))
    .replace(INHERIT, "*inherits documentation*");
}

/** `Name <address>` as a mail link; anything else as written. */
function renderAuthor(text) {
  const found = /^(.*?)\s*<([^>\s]+@[^>\s]+)>\s*$/.exec(text);
  if (!found) return renderInline(text);
  const name = found[1].trim() || found[2];
  return `[${name}](mailto:${found[2]})`;
}

module.exports = { renderAuthor, renderInline };
