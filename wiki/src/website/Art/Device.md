---
type: module
path: "@root/website/src/Art/Device.pudu"
fidelity: Active
tags: [website, art, device]
aliases: [website Art Device]
---
# Website Art Device

The drawing of two phones over a shared program, used by the multiplatform page. The drawing shows how much of
an application its platforms share. Each scene is a list of five parts on a phone's screen, and each part is
owned either by the shared program or by the platform.

`SceneKind` is closed with three members. `Whole` shares every part. `Pieces` shares all but one part, which each
platform brings itself. `Logic` leaves every part to the platform, and only the code under the two interfaces is
shared. `Owner` is `Shared` or `Platform`, and it is private to the module.

The five parts run from the top of a screen: a title, a picture, two lines of text and a button. `SCENES` names the
owner of each part in each scene. `FILLS` gives each owner its colour: the shared program in the accent blue, a
platform's part in amber. Both are constant tables.

Two phones stand side by side, labelled iOS and Android, above a bar that reads "Shared Pudu code". A line joins
each phone to the bar. Every scene is drawn once while the site compiles, and `scene` returns the stored SVG. The
drawing is hidden from assistive technology, since the text of the choice names it.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `SceneKind` | closed kind | `Whole`, `Pieces` or `Logic` |
| `SCENES` | const | the owner of each part, per scene |
| `FILLS` | const | the fill of each owner |
| `scene` | function | the stored SVG of a scene |

## Invariants

- Each scene assigns exactly one owner to each of the five parts.
- Every scene is drawn at compile time; `scene` performs no drawing.
- The drawing carries no script and no text other than the platform names and the shared bar label.

## Grill Log

- **Q:** Draw the scenes at each request? **A:** No. _Rationale:_ the three scenes depend only on constant
  tables, so they are written once while the site compiles. _Rejected:_ per-request drawing.
- **Q:** Show the platforms as photographs of devices? **A:** No. _Rationale:_ a plain outline carries the
  ownership of each part, and a photograph would not. _Rejected:_ device images.

Resolved Grill Log: three scenes drawn once from constant ownership and colour tables, with the shared part in
the accent colour and the platform part in amber.

## Referenced by

[[website View Multiplatform]] · [[website Art Icon]] · [[src/website/_MOC|Website source]]
