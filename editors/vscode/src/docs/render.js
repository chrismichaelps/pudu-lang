// Parsed doc comments rendered as markdown sections.

const { renderAuthor, renderInline } = require("./inline");
const { parseDoc } = require("./parse");
const { SECTION_ORDER } = require("./tags");

/** A tag's body on one line, or its lines as written for code. */
function joined(tag) {
  if (tag.spec && tag.spec.shape === "code") return tag.body.join("\n");
  return tag.body.map((line) => line.trim()).filter(Boolean).join(" ");
}

function code(text) {
  return text.includes("`") ? "`` " + text + " ``" : "`" + text + "`";
}

/** `name` · `type` · *optional, default `v`* — text, nested two spaces per dotted level
 *  under a documented parent. */
function namedItem(tag, documented) {
  const parts = [];
  if (tag.subject) parts.push(code(tag.subject));
  if (tag.type) parts.push(code(tag.type));
  const notes = [];
  if (tag.optional) notes.push("optional");
  if (tag.fallback !== null && tag.fallback !== "") notes.push("default " + code(tag.fallback));
  if (notes.length) parts.push("*" + notes.join(", ") + "*");
  const text = renderInline(joined(tag));
  const head = parts.join(" · ");
  const line = head && text ? `${head} — ${text}` : head || text;
  return "  ".repeat(depthOf(tag.subject, documented)) + "- " + line;
}

/** How many documented parents a dotted name sits under: `a.b` under `a`, `a[].b` under `a`. */
function depthOf(subject, documented) {
  if (!subject) return 0;
  const segments = subject.replace(/\[\]/g, "").split(".");
  let depth = 0;
  for (let at = 1; at < segments.length; at += 1) {
    if (documented.has(segments.slice(0, at).join("."))) depth += 1;
  }
  return depth;
}

function typedLine(tag) {
  const text = renderInline(joined(tag));
  if (tag.type && text) return `${code(tag.type)} — ${text}`;
  return tag.type ? code(tag.type) : text;
}

function labelledLine(tag) {
  const label = tag.spec.label;
  let value;
  if (tag.name === "author") value = renderAuthor(joined(tag));
  else if (tag.spec.shape === "path") value = [tag.type && code(tag.type), tag.subject && code(tag.subject)].filter(Boolean).join(" ");
  else if (tag.spec.shape === "typed") value = typedLine(tag);
  else if (tag.name === "default") value = code(joined(tag));
  else value = renderInline(joined(tag));
  return value ? `**${label}** ${value}` : `**${label}**`;
}

function flagWord(tag) {
  if (tag.name === "access") return joined(tag) || "access";
  return tag.spec.word || tag.name;
}

function exampleBlock(tag) {
  const fence = "```pudu\n" + joined(tag) + "\n```";
  return tag.caption ? `*${renderInline(tag.caption)}*\n\n${fence}` : fence;
}

function sectionBlock({ section, heading, layout }, tags) {
  const found = tags.filter((tag) => tag.spec && tag.spec.section === section);
  if (found.length === 0) return "";
  const titled = (body) => (heading ? `**${heading}**\n\n${body}` : body);
  switch (layout) {
    case "named": {
      const documented = new Set(found.map((tag) => tag.subject).filter(Boolean).map((name) => name.replace(/\[\]/g, "")));
      return titled(found.map((tag) => namedItem(tag, documented)).join("\n"));
    }
    case "typed":
      return `**${heading}** ${found.map(typedLine).join(" ")}`;
    case "typedList":
      return titled(found.map((tag) => "- " + typedLine(tag)).join("\n"));
    case "prose": {
      const text = found.map((tag) => renderInline(joined(tag))).filter(Boolean).join(" ");
      return text ? `**${heading}** ${text}` : `**${heading}**`;
    }
    case "flags":
      return "*" + found.map(flagWord).join(" · ") + "*";
    case "labelled":
      return found.map(labelledLine).join("  \n");
    case "code":
      return titled(found.map(exampleBlock).join("\n\n"));
    default:
      return titled(found.map((tag) => "- " + reference(joined(tag))).join("\n"));
  }
}

/** A bare name such as `Team` or `Project#assign` as code; any other text with its inline tags. */
function reference(text) {
  return /^[\w$.#~:/-]+$/.test(text) && !/^https?:/.test(text) ? code(text) : renderInline(text);
}

function unknownLine(tag) {
  const text = renderInline(joined(tag));
  return `**@${tag.written}**${text ? " " + text : ""}`;
}

/** One doc block as markdown: the description, then each section in reading order,
 *  then any tag outside the table as written. */
function renderDoc(lines) {
  const { description, tags } = parseDoc(lines);
  const extra = tags.filter((tag) => tag.spec && tag.spec.section === "description").map(joined).filter(Boolean);
  const prose = description.concat(extra.length && description.length ? [""] : [], extra).map(renderInline).join("\n");
  const blocks = [prose, ...SECTION_ORDER.map((each) => sectionBlock(each, tags))];
  tags.filter((tag) => !tag.spec).forEach((tag) => blocks.push(unknownLine(tag)));
  return blocks.filter(Boolean).join("\n\n");
}

/** Each parameter's `@param` text: by name, or by place among the top-level `@param`s when
 *  no name is known and they number the parameters. */
function parameterTexts(lines, names) {
  const params = parseDoc(lines).tags.filter((tag) => tag.name === "param" && tag.subject && !/[.[]/.test(tag.subject));
  const describe = (tag) => renderInline(joined(tag)) || null;
  if (names.some(Boolean)) {
    return names.map((name) => {
      const tag = params.find((each) => name && each.subject === name);
      return tag ? describe(tag) : null;
    });
  }
  return params.length === names.length ? params.map(describe) : names.map(() => null);
}

module.exports = { parameterTexts, renderDoc };
