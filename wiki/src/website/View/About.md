---
type: module
path: "@root/website/src/View/About.pudu"
fidelity: Active
tags: [website, view, about, author]
aliases: [website View About]
---
# Website About View

The about page. It opens with the shared dark `Stage` banner and then these sections, in order: what Pudu is built
around, what ships with the compiler, where the language stands, the implementation language, the author,
and how to take part.

It lists five ideas: failure as a value, absence as a value, visible change, checked patterns and explicit
imports. It names the one command, the standard library's areas, and that this site is itself a Pudu
program. It states the version as pre-release, 0.1.5, with programs run on a bytecode virtual machine or
built natively, and with macOS, Linux x86-64 and Windows x86-64 tested.

The implementation section links the implementation language's home page and says that the language keeps its
own syntax, so no knowledge of another language is needed to read or write Pudu. The author section names the
author once and links the author's profiles, labelled by their sites. The page ends with the repository and
the donation page.

## Interface

| Item | Purpose |
| --- | --- |
| `page` | the about page for a site URL |

## Invariants

- The version is stated as pre-release; the page makes no claim of a stable release.
- The page makes no comparison with other languages and no claim about the future.
- The author's name appears once in the text; the links carry the profile labels.

## Grill Log

- **Q:** Are comparative or future-release claims made on the about page? **A:** No. The page describes
  implemented identity and provenance in direct language, and states the version as pre-release.
- **Q:** How is the author credited? **A:** By name once, with profile links labelled by their sites.
- **Q:** Name the implementation language in the text? **A:** Only as a link. _Rationale:_ the page explains
  the compiler's origin without making another language part of the Pudu explanation. _Rejected:_ a
  section comparing the two.

Resolved Grill Log: the page is direct, states the pre-release version, and credits the author once.

## Referenced by

[[website Site]] · [[website View Donation]] · [[website Constants]]
