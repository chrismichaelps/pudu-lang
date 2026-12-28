---
type: module
path: "@root/website/src/App/Static.pudu"
fidelity: Active
tags: [website, application, mediator]
aliases: [website App Static]
---
# Website App Static

The complete site's application: [[website Site]], the mediator built over it once, its kinds, and its logger. `assemble`
registers [[website App Pipeline]], [[website App Playground]], and one handler per page kind, each calling the same service
and view; a build problem is answered as `ApplicationInvalid` and stops startup. [[website Main]], [[website Platform Render]],
[[website Prerender]], and the suites serve this value through [[website Web Routes]].

The fixed screens include the community page and the home page, which takes the blog's posts for its news. The blog's
handlers answer a category listing from the category slug and a post page from the post slug, both from the blog the site
loaded.

Resolved Grill Log: handlers close over the site they were built with, so a suite that serves two sites builds two
applications. _Rejected:_ reading the site from the message context (a lookup that can miss, on every message).

Added in the video lessons work: the static pages include the course listing at `/lessons` and each lesson's page, built from the lessons held at start-up by [[website Service Lessons]].

## Grill Log

- **Q:** Why do handlers close over the site instead of reading it from the message context? **A:** A context lookup can miss on every message; closing over the site builds the mediator once.
- **Q:** What happens when the mediator cannot be built? **A:** The build problem is answered as ApplicationInvalid and stops startup.

## Referenced by

[[website Site]] · [[website View Blog]] · [[website View Community]]
