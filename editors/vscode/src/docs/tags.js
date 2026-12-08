// Every doc comment tag: its canonical name, how its value reads, and where it renders.
//
// shape   named  `{type} name - text`, with `[name]` and `[name=default]` for optional ones
//         typed  `{type} text`
//         path   `{type} name`, a name the declaration relates to
//         text   free text
//         code   lines kept as written, with an optional `<caption>` on the tag line
//         flag   no value, or a single word (`@access private`)
// section the block the tag renders in; see SECTION_ORDER.

const TAGS = {
  param: { shape: "named", section: "params" },
  typeParam: { shape: "named", section: "typeParams" },
  property: { shape: "named", section: "properties" },
  field: { shape: "named", section: "fields" },
  returns: { shape: "typed", section: "returns" },
  yields: { shape: "typed", section: "yields" },
  throws: { shape: "typed", section: "throws" },
  type: { shape: "typed", section: "details", label: "Type" },
  example: { shape: "code", section: "examples" },
  see: { shape: "text", section: "see" },
  todo: { shape: "text", section: "todo" },
  deprecated: { shape: "text", section: "deprecated" },
  description: { shape: "text", section: "description" },
  summary: { shape: "text", section: "description" },
  classdesc: { shape: "text", section: "description" },
  file: { shape: "text", section: "description" },
  since: { shape: "text", section: "meta", label: "Since" },
  version: { shape: "text", section: "meta", label: "Version" },
  author: { shape: "text", section: "meta", label: "Author" },
  copyright: { shape: "text", section: "meta", label: "Copyright" },
  license: { shape: "text", section: "meta", label: "License" },
  tutorial: { shape: "text", section: "see" },
  default: { shape: "text", section: "details", label: "Default" },
  augments: { shape: "path", section: "details", label: "Extends" },
  implements: { shape: "path", section: "details", label: "Implements" },
  mixes: { shape: "path", section: "details", label: "Mixes" },
  memberof: { shape: "path", section: "details", label: "Member of" },
  alias: { shape: "path", section: "details", label: "Alias" },
  borrows: { shape: "text", section: "details", label: "Borrows" },
  lends: { shape: "path", section: "details", label: "Lends" },
  requires: { shape: "path", section: "details", label: "Requires" },
  exports: { shape: "path", section: "details", label: "Exports" },
  module: { shape: "path", section: "details", label: "Module" },
  namespace: { shape: "path", section: "details", label: "Namespace" },
  typedef: { shape: "path", section: "details", label: "Type definition" },
  callback: { shape: "path", section: "details", label: "Callback" },
  enum: { shape: "path", section: "details", label: "Enum" },
  event: { shape: "path", section: "details", label: "Event" },
  fires: { shape: "path", section: "details", label: "Fires" },
  listens: { shape: "path", section: "details", label: "Listens" },
  this: { shape: "path", section: "details", label: "This" },
  kind: { shape: "path", section: "details", label: "Kind" },
  name: { shape: "path", section: "details", label: "Name" },
  external: { shape: "path", section: "details", label: "External" },
  function: { shape: "path", section: "details", label: "Function" },
  member: { shape: "path", section: "details", label: "Member" },
  constant: { shape: "path", section: "details", label: "Constant" },
  class: { shape: "path", section: "details", label: "Class" },
  interface: { shape: "path", section: "details", label: "Interface" },
  mixin: { shape: "path", section: "details", label: "Mixin" },
  constructs: { shape: "path", section: "details", label: "Constructs" },
  variation: { shape: "path", section: "details", label: "Variation" },
  access: { shape: "flag", section: "flags" },
  abstract: { shape: "flag", section: "flags" },
  async: { shape: "flag", section: "flags" },
  generator: { shape: "flag", section: "flags" },
  global: { shape: "flag", section: "flags" },
  hideconstructor: { shape: "flag", section: "flags" },
  ignore: { shape: "flag", section: "flags" },
  inheritdoc: { shape: "flag", section: "flags", word: "inherits documentation" },
  inner: { shape: "flag", section: "flags" },
  instance: { shape: "flag", section: "flags" },
  override: { shape: "flag", section: "flags" },
  package: { shape: "flag", section: "flags" },
  private: { shape: "flag", section: "flags" },
  protected: { shape: "flag", section: "flags" },
  public: { shape: "flag", section: "flags" },
  readonly: { shape: "flag", section: "flags", word: "read-only" },
  static: { shape: "flag", section: "flags" },
};

// Other spellings of the same tag, all compared in lower case.
const SYNONYMS = {
  arg: "param",
  argument: "param",
  template: "typeParam",
  typeparam: "typeParam",
  prop: "property",
  return: "returns",
  yield: "yields",
  exception: "throws",
  desc: "description",
  fileoverview: "file",
  overview: "file",
  extends: "augments",
  emits: "fires",
  func: "function",
  method: "function",
  var: "member",
  const: "constant",
  constructor: "class",
  host: "external",
  defaultvalue: "default",
  virtual: "abstract",
};

// Section headings, in the order a reader meets them.
const SECTION_ORDER = [
  { section: "deprecated", heading: "Deprecated", layout: "prose" },
  { section: "flags", heading: "", layout: "flags" },
  { section: "typeParams", heading: "Type parameters", layout: "named" },
  { section: "params", heading: "Parameters", layout: "named" },
  { section: "properties", heading: "Properties", layout: "named" },
  { section: "fields", heading: "Fields", layout: "named" },
  { section: "returns", heading: "Returns", layout: "typed" },
  { section: "yields", heading: "Yields", layout: "typed" },
  { section: "throws", heading: "Throws", layout: "typedList" },
  { section: "details", heading: "", layout: "labelled" },
  { section: "examples", heading: "Example", layout: "code" },
  { section: "see", heading: "See", layout: "list" },
  { section: "todo", heading: "To do", layout: "list" },
  { section: "meta", heading: "", layout: "labelled" },
];

const CANONICAL = Object.fromEntries(Object.keys(TAGS).map((name) => [name.toLowerCase(), name]));

/** The canonical tag for a written name, or null for a tag outside the table. */
function canonicalTag(written) {
  const lower = written.toLowerCase();
  return CANONICAL[lower] || SYNONYMS[lower] || null;
}

module.exports = { SECTION_ORDER, TAGS, canonicalTag };
