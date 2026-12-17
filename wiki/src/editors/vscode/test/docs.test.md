---
type: module
path: "@root/editors/vscode/test/docs.test.js"
fidelity: Active
tags: [editor, vscode, docs, test]
aliases: [VS Code Doc Layout Tests]
---
# VS Code Doc Layout Tests

The unit tests for [[VS Code Doc Layout]], run with `npm test` in `editors/vscode`, which executes
`node --test test/*.test.js`. The tests use the Node built-in runner and strict assertions, and
need no VS Code installation. The file holds 15 tests, and each one exercises the folder's modules
together through `formatDocText` or the middleware.

## Stubbed `vscode` module

The module imports `MarkdownString` from `vscode`, which exists only inside the editor host. The
test file intercepts `require("vscode")` and returns a stub object whose `MarkdownString` class
keeps its text in a `value` field. Every other module loads normally. The stub is installed before
`../src/docs` is required, which resolves to the folder's `index.js`, so the layout code sees the
stub.

## Tests

| Test | What it proves |
| --- | --- |
| parameters become a list and returns its own section | A hover block with two `@param` tags, one with a continuation line, renders as a `Parameters` list with the continuation joined by a space. `@returns` renders as a prose `Returns` line. The fenced signature stays first and the trailing italic line stays last. |
| a role header becomes the summary and examples stay fenced | A role header's text becomes the leading summary. A `@field` renders under `Fields`. An `@example` renders in a fenced `pudu` block with its lines kept. |
| unknown tags are kept | An unrecognised `@custom` tag renders as `**@custom** detail` and is not dropped. |
| prose without tags is unchanged | A paragraph with an `@` inside a word (an address) and no tag at a line start is returned byte for byte. |
| tags inside a code fence are left alone | A `@param` line inside a fence is returned unchanged. |
| signature help documents each parameter by name | Parameters labelled by range are matched to `@param` tags by the name in the label. Each parameter gets its own text, and the signature documentation gains a `Parameters` section. |
| signature help falls back to place when no label names a parameter | When labels carry no names and the counts agree, `@param` tags are matched by position. |
| hover and completion documentation are reformatted | `provideHover` reformats a hover's markdown contents, and `provideCompletionItem` reformats an item's documentation, so `@returns one` becomes `**Returns** one`. |
| inline links render as code, text, or markdown links | `{@link Project|the project}` renders as the label with the target in code, `{@linkcode Team}` renders as a code span, and `{@link https://jsdoc.app|JSDoc}` renders as a markdown link to the URL. |
| param forms: types, nesting, optional, defaults, variadic, closure optional, synonyms | `@param {Object} employee` with a dotted `employee.name` nested under it, `[tags=[]]` as optional with a default, `{...number}` keeping its `...`, `{string=}` as optional, and the `@arg` synonym with a nullable `{?number}` type. |
| returns, yields, and throws keep their types; synonyms map to one section | `@return` and `@yield` map to the `Returns` and `Yields` lines with their types. `@throws` and `@exception` both list under `Throws`, the first with its type and the second as free text. |
| deprecation, flags, relations, defaults, and meta read as labelled lines | `@deprecated` renders as a bold label with its link to `assignAll`. `@async` and `@access private` share one italic flag line. `@extends`, `@default`, `@since`, and `@author` render as labelled lines, and the author becomes a mail link. |
| examples keep their lines and caption; see, todo, and unknown tags are listed | An example with a `<caption>` renders the caption in italic above a fenced block whose continuation line keeps its indent. A bare `@see Team` renders as code, `@todo` renders as a list item, and `@foo` renders as `**@foo** custom`. |
| sections follow one reading order | Deprecated, flags, Parameters, Returns, Yields, Throws, Extends, Example, See, To do, Since, and the unknown `@foo` line appear in that order in one block, whatever order the tags were written in. |
| signature help skips nested @param names when matching by place | With a documented `employee.name` between two top-level `@param` tags, the two signature parameters still take the first and last top-level texts. The nested name does not take a position. |

## Running

```
cd editors/vscode
npm test
```

A failing test prints the assertion that did not hold. The suite covers success paths (named
parameters, role headers, examples, inline links, the full tag set), a regression guard (prose with
an `@` stays unchanged, fenced code is never rewritten, and the section order holds), a
diagnostic-style output case (unknown tags stay visible), and both parameter matching strategies,
including the one that skips nested names.

## Negative Logic (Prohibited Paths)

- Never update an expected output without reading the rendered text against the layout rules in
  [[VS Code Doc Layout]] and the tag table in [[VS Code Doc Tags]].
- Never test against a running VS Code host from this suite. The stub is the only `vscode`
  surface it uses.

## Grill Log

- **Q:** Why stub the `vscode` module rather than run in the editor? **A:** `MarkdownString` exists only inside the editor host. The test intercepts `require("vscode")` with a stub, so the tests run under the Node built-in runner without VS Code.
- **Q:** Why strict assertions on the Node runner? **A:** No extra test dependency is needed, and `node:assert/strict` fails on loose equality.

## Referenced by

[[VS Code Doc Layout]] · [[VS Code Doc Render]] · [[src/_MOC]]
