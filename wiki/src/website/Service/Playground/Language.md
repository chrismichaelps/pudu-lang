---
type: module
path: "@root/website/src/Service/Playground/Language.pudu"
fidelity: Active
tags: [website, playground, service]
aliases: [website Service Playground Language]
---
# Website Playground Language

Writes one complete language-server conversation (initialize, open, one question, shutdown, exit) and reads the answer and the published diagnostics back from the transcript.

Resolved Grill Log: each question starts a fresh server, so any number of runners can answer with nothing to route back.

## Grill Log

- **Q:** Is a language-server session shared between questions? **A:** No; each question starts a fresh server, so any number of runners can answer with nothing to route back.
- **Q:** What does the reader get back from a conversation? **A:** The answer and the diagnostics published in the transcript.

## Referenced by

[[website Site]]
