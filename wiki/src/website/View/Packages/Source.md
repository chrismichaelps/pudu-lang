---
type: module
path: "@root/website/src/View/Packages/Source.pudu"
fidelity: Active
tags: [website, packages, view]
aliases: [website View Packages Source]
---
# Website Package Source

The code view of a release. A light "Files" column (paper background, hairline edge) holds the
release in monospace, a file filter (enhanced by
`assets/packages/source/filter.js`), and the file tree with local per-type icons mapped by extension,
the current file marked by a blue left edge; folders open and close with a small rotating caret. Pudu files reuse the VS Code extension's logo, Markdown and common
configuration/source files have distinct icons, and unknown types use a generic document.
The default file choice is shared with [[website Service LiveFiles]]: README, manifest, then the
first sorted file, so a live Source route fetches the body the view opens.
Beside it: a breadcrumb from the package through the file's
directories, then a file card whose header names the file, its language (`LANGUAGES`), line count, and
size, with Copy path and GitHub actions; its body is the numbered, linkable listing (`#L12`),
highlighted by [[website View Packages Highlight]] for `.pudu`, or the rendered document for `.md`, or a
note for a binary file. A `.pudu` module under `src/` is paired with a Declarations outline from the
release's catalogue, each linking to its anchor on the Docs tab. Every file route derives from the
checked snapshot list; an unknown file has no page. GitHub links use the release's immutable commit.
The file pane carries `data-code-main`, so [[Package source navigation]] replaces only that pane when
a file is chosen; every file still has its own server-rendered page.
Encoded path segments are decoded before lookup; each file page names its own canonical URL. At
narrow widths the sidebar stacks above the file and the listing scrolls inside its card.

See [[architecture/PACKAGES]] · [[website Service Packages]].

## Grill Log

- **Q:** Highlight in the browser? **A:** On the server, per line. _Rationale:_ pages are prerendered and must read the same without script. _Rejected:_ a client highlighter.
- **Q:** Render Markdown files as source? **A:** As the rendered document. _Rationale:_ a README is read, not reviewed. The raw text stays one click away on GitHub.
- **Q:** Where do a Markdown file's relative links and images point? **A:** Relative to the file's own directory: links to the package's source pages, images to the release's tag on `raw.githubusercontent.com`, both through `Markdown.parseReadme` ([[website View MarkdownHtml]]). _Rationale:_ the same file reads the same on the overview and in the source tab.

Resolved Grill Log: source browsing uses registry-mirrored release bytes, so moved or deleted GitHub tags cannot change the page's content until a new snapshot.

## Referenced by

[[Architecture Map]] · [[Handoff — Frontend Foundation]] · [[Product Cache Handoff]] · [[Backend Emit]] · [[Backend Emit State]] · [[Pudu Bundle]] · [[Cache Persist]] · [[Pudu CLI]] · [[Compiler Pipeline]] · [[Compiler Cache]] · [[Compiler Lower]] · [[Compiler Lower Types]] · [[Compiler Manifest]] · [[Compiler Program]] · [[Pudu Core]] · [[Derive Capture Inference]] · [[Derive Residual State]] · [[Derive Syntax]] · [[Diagnostic Model]] · [[Native Diagnostic Contracts]] · [[Diagnostic Render]] · [[Eval Data Tests]] · [[Eval Range]] · [[Macro Expansion]] · [[Lexer Cursor]] · [[Parser]] · [[src/Pudu/Frontend/Syntax]] · [[Syntax Located]] · [[Token]] · [[src/Pudu/Lsp/Context]] · [[src/Pudu/Lsp/Receiver]] · [[Repl Session]] · [[Resolve Canonical]] · [[Scope Index]] · [[Symbol Model]] · [[Type Boundary]] · [[Pudu Module Map]] · [[Module Map]] · [[Native Solved Types Tests]] · [[Derive Catalogue Spec]] · [[Derive Graph Spec]] · [[Generated Identity Spec]] · [[Website Package Highlight]] · [[Website source]] · [[src/website/public/package-file-icons]] · [[src/website/public/packages-source-navigate]]
