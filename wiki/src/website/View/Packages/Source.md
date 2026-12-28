---
type: module
path: "@root/website/src/View/Packages/Source.pudu"
fidelity: Active
tags: [website, packages, view]
aliases: [website View Packages Source]
---
# Website Package Source

The code view of a release. A two-column layout: a sidebar of 260 pixels on the left and the file on the
right, inside one bordered surface. The sidebar sits on the paper tone and holds a "Files" heading with the
release's version (or "unreleased"), a monospace filter field, the file tree, and a file count at its foot.

The file tree lists folders before files at each level. Folders open with a small triangle that turns when the
folder is open; a folder on the path to the chosen file starts open. Each file has an icon chosen by its
extension from a local set, with a generic document for unknown types. The chosen file is shown with a
surface background, bold text, and an accent edge on its left.

The file pane has a breadcrumb from the project through each directory to the file, the last segment in bold. Its
card has a header with the file's icon and name, the language (`LANGUAGES`), the line count for text, the size,
and two actions: Copy path, and GitHub, which links to the file at the release's immutable commit.

The card body is the numbered listing. Each line has a linkable number (`#L12`) and is highlighted on the
server by [[website View Packages Highlight]] for `.pudu` files. A `.md` file is shown as its rendered document,
with an H1 title when it has one. A binary file shows a note that there is no text preview. For a `.pudu` module
under `src/`, a Declarations outline beside the card lists the module's declarations from the release's
catalogue, each linking to its anchor on the Docs tab.

The file shown is chosen by [[website Service LiveFiles]] `shownFile`, shared with the live overlay: the file
named, the directory's README, index, or first file, else README, manifest, then the first sorted file.
Every file route derives from the checked snapshot list, and an unknown file has no page. Encoded path
segments are decoded before lookup, and each file page names its own canonical URL. The file pane carries
`data-code-main`, so [[Package source navigation]] replaces only that pane when a file is chosen; every
file still has its own server-rendered page.

At widths up to 1060 pixels the outline moves below the listing. At widths up to 760 pixels the sidebar
stacks above the file with its own scroll area, and the listing scrolls inside its card.

See [[architecture/PACKAGES]] · [[website Service Packages]].

## Grill Log

- **Q:** Highlight in the browser? **A:** On the server, per line. _Rationale:_ pages are prerendered and must read the same without script. _Rejected:_ a client highlighter.
- **Q:** Render Markdown files as source? **A:** As the rendered document. _Rationale:_ a README is read, not reviewed. The raw text stays one click away on GitHub.
- **Q:** Where do a Markdown file's relative links and images point? **A:** Relative to the file's own directory: links to the package's source pages, images to the release's tag on `raw.githubusercontent.com`, both through `Markdown.parseReadme` ([[website View MarkdownHtml]]). _Rationale:_ the same file reads the same on the overview and in the source tab.

Resolved Grill Log: source browsing uses registry-mirrored release bytes, so moved or deleted GitHub tags cannot change the page's content until a new snapshot.

## The tree a page carries

A page lists the files beside the open one and beside each directory above it (`Beside`). A closed
directory is a link to the first file in it, which works without script. `wholeTree` renders every file
(`Whole`) at the project's `/tree` address, and [[Package source tree]] asks for it when a reader opens a
directory or filters.

- **Q:** Why not list every file on every page? **A:** The list of a package with 421 files was 158 of the
  page's 184 kilobytes, repeated on each of its 421 pages. The page is now 32.

## Referenced by

[[Architecture Map]] · [[Handoff — Frontend Foundation]] · [[Product Cache Handoff]] · [[Backend Emit]] · [[Backend Emit State]] · [[Pudu Bundle]] · [[Cache Persist]] · [[Pudu CLI]] · [[Compiler Pipeline]] · [[Compiler Cache]] · [[Compiler Lower]] · [[Compiler Lower Types]] · [[Compiler Manifest]] · [[Compiler Program]] · [[Pudu Core]] · [[Derive Capture Inference]] · [[Derive Residual State]] · [[Derive Syntax]] · [[Diagnostic Model]] · [[Native Diagnostic Contracts]] · [[Diagnostic Render]] · [[Eval Data Tests]] · [[Eval Range]] · [[Macro Expansion]] · [[Lexer Cursor]] · [[Parser]] · [[src/Pudu/Frontend/Syntax]] · [[Syntax Located]] · [[Token]] · [[src/Pudu/Lsp/Context]] · [[src/Pudu/Lsp/Receiver]] · [[Repl Session]] · [[Resolve Canonical]] · [[Scope Index]] · [[Symbol Model]] · [[Type Boundary]] · [[Pudu Module Map]] · [[Module Map]] · [[Native Solved Types Tests]] · [[Derive Catalogue Spec]] · [[Derive Graph Spec]] · [[Generated Identity Spec]] · [[Website Package Highlight]] · [[Website source]] · [[src/website/public/package-file-icons]] · [[src/website/public/packages-source-navigate]]
