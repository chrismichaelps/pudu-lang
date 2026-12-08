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
need no VS Code installation.

## Stubbed `vscode` module

The module imports `MarkdownString` from `vscode`, which exists only inside the editor host. The
test file intercepts `require("vscode")` and returns a stub object whose `MarkdownString` class
keeps its text in a `value` field. Every other module loads normally. The stub is installed before
`../src/docs` is required, so the layout code sees the stub.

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

## Running

```
cd editors/vscode
npm test
```

A failing test prints the assertion that did not hold. The suite covers success paths (named
parameters, role headers, examples), a regression guard (prose with an `@` stays unchanged, and
fenced code is never rewritten), a diagnostic-style output case (unknown tags stay visible), and
both parameter matching strategies.

## Negative Logic (Prohibited Paths)

- Never update an expected output without reading the rendered text against the layout rules in
  [[VS Code Doc Layout]].
- Never test against a running VS Code host from this suite. The stub is the only `vscode`
  surface it uses.

## Referenced by

[[VS Code Doc Layout]] · [[src/_MOC]]
