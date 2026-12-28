---
type: module
path: "@root/lib/Std/Http/Precondition.pudu"
fidelity: Active
domain: "[[Standard Library]]"
subsystem: "[[architecture/STDLIB]]"
tags: [module, stdlib, http, caching, conditional]
aliases: [Std Http Precondition]
---
# Std Http Precondition
## Purpose
Decide whether a request still wants a resource, given the version of it the client already holds, and state the
headers that tell a client which version it received.
## Interface
`Version` holds a resource's entity tag and the time it last changed, in milliseconds. `Verdict` is `Proceed`,
`NotModified` or `Failed`. `verdictOf(request, version)` gives the verdict of the request's conditions.
`rangeStands(request, version)` says whether a range request's `If-Range` still names this version. `describing(version)`
gives the `ETag` and `Last-Modified` headers.
## Governance and algorithm
Conditions are asked in two groups. The first group is `If-Match` and then `If-Unmodified-Since`. The second is
`If-None-Match` and then `If-Modified-Since`. Within a group the first header present decides, and a condition that
holds passes the decision on to the next group. A tag is therefore asked before a time, and the time is ignored when
the tag was given.

**A read and a write answer differently.** For `GET` and `HEAD`, a matching `If-None-Match` or an unchanged
`If-Modified-Since` gives `NotModified`. For other methods, a matching `If-None-Match` gives `Failed`.

**Strong matching is used for `If-Match`.** A weak tag, one written with `W/`, never matches `If-Match`, and a
request whose tag does not match fails. Tags are compared without their weak prefix, and a list of tags is read
item by item, with `*` matching any version.

**Dates have whole seconds.** The version's time is cut to the second before it is compared with a date from a
header, because the header format has no milliseconds.

**A range is answered only for the version the client holds.** `rangeStands` reads `If-Range` as either a tag or a
date. A stated tag must equal the version's tag, and a date must equal the version's time to the second. An absent
`If-Range` always stands. An unreadable date does not stand.

## Grill Log
- **Q:** Compare time before tags when both are sent? **A:** No. Tags are asked first, and the time is ignored when a
  tag is given.
- **Q:** Let a weak tag satisfy `If-Match`? **A:** No. A weak tag never matches `If-Match`.
- **Q:** Compare times with their milliseconds? **A:** No. Times are compared to the second, the precision a date
  header can state.
- **Q:** Answer a range for a version the client does not hold? **A:** No. A range whose `If-Range` does not stand is
  answered with the whole resource.

## Referenced by
[[src/Std/_MOC]] · [[Std Http Server Files]] · [[Std Http Range]] · [[Std Http]] · [[Std Time Format]]
