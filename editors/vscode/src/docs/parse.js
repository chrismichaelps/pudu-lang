// Doc comment lines read into a description and tags.

const { TAGS, canonicalTag } = require("./tags");

const TAG_LINE = /^\s*@([A-Za-z][A-Za-z]*)(?=\s|$)(.*)$/;
const ROLE_HEADER = /^\s*@[A-Z][\w]*\.[\w.]*\s+—\s*(.*)$/;

/** The tag a line opens: a known tag in any case, or any lower-case word. */
function tagOpened(line) {
  const found = TAG_LINE.exec(line);
  if (!found) return null;
  return canonicalTag(found[1]) || /^[a-z]/.test(found[1]) ? found : null;
}

/** The text inside a balanced opener at the start, and what follows it. */
function balanced(text, open, close) {
  if (!text.startsWith(open)) return null;
  let depth = 0;
  for (let at = 0; at < text.length; at += 1) {
    if (text[at] === open) depth += 1;
    else if (text[at] === close) depth -= 1;
    if (depth === 0) return { inner: text.slice(1, at), rest: text.slice(at + 1) };
  }
  return null;
}

/** A leading `{type}`, with a trailing `=` read as optional and `...` as variadic. */
function readType(text) {
  const found = balanced(text.trimStart(), "{", "}");
  if (!found) return { type: null, optional: false, rest: text.trim() };
  let type = found.inner.trim();
  const optional = type.endsWith("=");
  if (optional) type = type.slice(0, -1).trim();
  return { type, optional, rest: found.rest.trim() };
}

/** A name, `[name]`, or `[name=default]`, then the description without a leading hyphen. */
function readName(text) {
  const bracketed = balanced(text, "[", "]");
  let name;
  let rest;
  let optional = false;
  let fallback = null;
  if (bracketed && !/^\[\]/.test(text)) {
    optional = true;
    const equals = bracketed.inner.indexOf("=");
    name = (equals < 0 ? bracketed.inner : bracketed.inner.slice(0, equals)).trim();
    fallback = equals < 0 ? null : bracketed.inner.slice(equals + 1).trim();
    rest = bracketed.rest;
  } else {
    const space = text.search(/\s/);
    name = space < 0 ? text : text.slice(0, space);
    rest = space < 0 ? "" : text.slice(space);
  }
  return { name: name || null, optional, fallback, rest: rest.trim().replace(/^-\s+|^-$/, "") };
}

/** A tag from the text after its name, read in its tag's shape. */
function readTag(written, value) {
  const name = canonicalTag(written);
  const spec = name ? TAGS[name] : null;
  const tag = { written, name: name || written, spec, type: null, subject: null, optional: false, fallback: null, caption: null, body: [] };
  const text = value.trim();
  const shape = spec ? spec.shape : "text";
  if (shape === "named") {
    const typed = readType(text);
    const named = readName(typed.rest);
    Object.assign(tag, { type: typed.type, subject: named.name, optional: typed.optional || named.optional, fallback: named.fallback });
    if (named.rest) tag.body.push(named.rest);
  } else if (shape === "typed") {
    const typed = readType(text);
    tag.type = typed.type;
    const rest = typed.rest.replace(/^-\s+/, "");
    if (rest) tag.body.push(rest);
  } else if (shape === "path") {
    const typed = readType(text);
    tag.type = typed.type;
    if (typed.rest) tag.subject = typed.rest;
  } else if (shape === "code") {
    const caption = /^<caption>(.*?)<\/caption>\s*(.*)$/i.exec(text);
    tag.caption = caption ? caption[1].trim() : null;
    const rest = caption ? caption[2] : text;
    if (rest) tag.body.push(rest);
  } else if (text) {
    tag.body.push(text);
  }
  return tag;
}

function trimBlank(lines) {
  let start = 0;
  let end = lines.length;
  while (start < end && !lines[start].trim()) start += 1;
  while (end > start && !lines[end - 1].trim()) end -= 1;
  return lines.slice(start, end);
}

/** The description before the first tag, and the tags in source order. A first line
 *  `@Role.Name — text` is a summary header, and its text starts the description. */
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
    const found = tagOpened(line);
    if (found) {
      open = readTag(found[1], found[2]);
      tags.push(open);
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

/** Whether a line opens a tag or a summary header. */
function opensTag(line, first) {
  return Boolean(tagOpened(line)) || (first && ROLE_HEADER.test(line));
}

module.exports = { opensTag, parseDoc };
