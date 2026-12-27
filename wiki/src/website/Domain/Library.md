---
type: module
path: "@root/website/src/Domain/Library.pudu"
fidelity: Active
tags: [website, domain, api, library]
aliases: [website Domain Library]
---
# Website Domain Library

The standard library arranged the way a reader looks for it: by what a module is for. `SECTIONS` is a
module constant table of `Section { id, title, lead, modules }` — core values, text, numbers,
collections, files and processes, data formats, bytes, networking, applications and databases,
concurrency, interfaces and media, native systems, and testing. `SUMMARIES` maps each module a section opens with to
one sentence.

A section lists families, not files. `childrenOf` answers the catalogue modules whose names continue a
listed module and are not listed themselves, so `Std.Http.Server.Route` appears beneath `Std.Http`.
`unplaced` answers catalogue modules no section reaches, which [[website View Documentation]] shows
under Other and the website suite requires to be empty, so a module added to the library without a
place is caught. `Std.Human` sits with text, `Std.Stats` with numbers, `Std.Term` and `Std.Cron`
with the machine and time, `Std.Dotenv` with data formats, `Std.Checksum`, `Std.Base32`, and `Std.Pem` with the byte-level
encodings and hashes,
and `Std.Site` and `Std.Ip` with the web. `Std.Meta` sits with core values beside `Std.Order` and
`Std.Show`, whose traits its derives implement, and `Std.Index` sits there too: it is the protocol
`[]` uses rather than a container of its own.

The native systems section, titled "Native systems", has the lead "The host beneath a program: C and POSIX interfaces, each operating system's own calls, the processor, and memory-mapped hardware." It lists Std.Os, Std.C, Std.Posix, Std.Linux, Std.Darwin, Std.Bsd, Std.Windows, Std.Arch, Std.Embedded and Std.Sys, each with a one-sentence summary in `SUMMARIES`. Modules beneath them, such as Std.C.Errno, Std.Posix.Socket and Std.Sys.Native, show under their parent.

A section may list a family that has no module of its own, such as `Std.Mobile` or `Std.Desktop`: its children are placed through it, and [[website View Documentation]] renders the family as a heading over them. The catalogue documents `Std` alone, so every listed name is a standard-library module or family. Resolved Grill Log: listing each child of a large family individually was rejected, because a new child would fall to Other until someone edited the list.

Values hold names and sentences only; no HTML.

Resolved Grill Log: grouping by the first name segment alone was rejected, because `Std.Compress.Gzip`
and `Std.Archive.Zip` have no parent module and belong beside the byte-level modules. Per-module
sentences are written here rather than derived from the first documented declaration, whose line
describes that declaration and not the module.

## Grill Log

- **Q:** Why are sections grouped by purpose rather than by the first name segment? **A:** The first segment alone misplaces modules such as Std.Compress.Gzip and Std.Archive.Zip, which have no parent module, so placement follows what a module is for.
- **Q:** Should each child of a large family be listed individually? **A:** No; a listed family places its children automatically, so a new child is not left under Other until someone edits the list.
- **Q:** Why a new section rather than the "Files, processes, and time" section? **A:** That section is the portable surface a program uses every day, while the native systems modules expose one host's own calls and ABI, and a reader looking for them is asking a different question.
- **Q:** Where do `Std.MessagePack` and `Std.Compress.Codec` sit? **A:** `Std.MessagePack` sits with data formats, since programs exchange it as they do JSON. `Std.Compress.Codec` sits beside `Std.Compress.Gzip` with the byte-level modules, because it reads and writes the same members over plain bytes.

## Referenced by

[[website Site]]
