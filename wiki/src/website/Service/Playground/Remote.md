---
type: module
path: "@root/website/src/Service/Playground/Remote.pudu"
fidelity: Active
tags: [website, playground, service]
aliases: [website Service Playground Remote]
---
# Website Playground Remote

Sends runs and questions to a runner service with the shared bearer token and the reader's name, and maps its statuses to outcomes. A run body carries the submission's arguments line beside the source and action ([[website Service Playground Wire]]).

Resolved Grill Log: a runner answer that is not an outcome is `Unavailable`, never shown raw.

## Grill Log

- **Q:** What happens when a runner answer is not a known outcome? **A:** It is reported as Unavailable and never shown raw.
- **Q:** How is the reader passed to the runner? **A:** In a client header with the shared bearer token.

## Referenced by

[[website Site]]
