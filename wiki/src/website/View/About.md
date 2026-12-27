---
type: module
path: "@root/website/src/View/About.pudu"
fidelity: Active
tags: [website, view, about, author]
aliases: [website View About]
---
# Website About View

The about page. It opens with the shared dark `Stage` banner and reads as continuous prose. The opening
paragraphs say what the language is for and how it treats failure, absence, change and matching. Three
short sections follow it: what an installation contains, where the language stands, and who makes it.

It states the version as pre-release, 0.1.5, and names macOS, Linux x86-64 and Windows x86-64 as tested.
The author is named once, with the profile links inside the sentence. The page ends with the repository
and the donation page.

## Interface

| Item | Purpose |
| --- | --- |
| `page` | the about page for a site URL |

## Invariants

- The version is stated as pre-release; the page makes no claim of a stable release.
- The page is written in paragraphs; it holds no list.
- The page makes no comparison with other languages and no claim about the future.
- The author's name appears once in the text; the links carry the profile labels.

## Grill Log

- **Q:** Are comparative or future-release claims made on the about page? **A:** No. The page describes
  implemented identity and provenance in direct language, and states the version as pre-release.
- **Q:** How is the author credited? **A:** By name once, with profile links labelled by their sites.
- **Q:** Why prose rather than a list of features? **A:** A reader who arrives here wants to know what the
  language is like. Paragraphs can connect a rule to the moment it helps; the documentation holds the lists.

Resolved Grill Log: the page is direct, states the pre-release version, and credits the author once.

## Referenced by

[[website Site]] · [[website View Donation]] · [[website Constants]]
