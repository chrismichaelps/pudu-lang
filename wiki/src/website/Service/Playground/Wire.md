---
type: module
path: "@root/website/src/Service/Playground/Wire.pudu"
fidelity: Active
tags: [website, playground, service]
aliases: [website Service Playground Wire]
---
# Website Playground Wire

The JSON shapes of run requests, outcomes, questions, and answers, shared by the site, the function, and the runner.

A run request is `{"source", "action", "arguments"}`. `arguments` is optional in the body: `requestOf` reads a missing or non-text value as the empty line, so a request from a client that predates arguments still decodes. `action` defaults to `run` the same way.

The outcome words (`finished`, `timedOut`, `formatted`, `refused`, `unavailable`, `answered`,
`notAnswered`) are named constants shared by both directions, so the encoder and the decoder write and
read the same spelling. `OUTCOMES` and `ANSWERS` map a word to the reader of that shape, and an
unknown word reads as nothing (`None`). A field read for an answer is kept as the JSON it was written
as, or the given default when it is absent.

Resolved Grill Log: answers carry the server's own JSON so a new language-server feature needs no translation.

## Grill Log

- **Q:** Do answers need translation for new language-server features? **A:** No; answers carry the server's own JSON, so a new feature needs no translation.
- **Q:** Is `arguments` required in a run request? **A:** No; it is optional and reads as the empty line when absent, so older clients keep working.
- **Q:** Which shapes does the wire module define? **A:** Requests, outcomes, questions, and answers, shared by the site, the function, and the runner.

## Referenced by

[[website Site]]
