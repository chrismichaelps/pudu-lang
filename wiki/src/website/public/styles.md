---
type: module
path: "@root/website/public/styles"
fidelity: Active
tags: [website, frontend, css]
aliases: [website public styles]
---
# Website Public Styles

The stylesheet sources of the site, one `.css` file per layer or page family. [[website Service Assets]] joins
the layers of each sheet in order, so a later file overrides an earlier one without repeating its selectors. No
file imports another.

The common sheet, `site.css`, joins `tokens`, `base`, `controls`, `frame`, `banner`, `finder`, `code`, `document`,
`docs`, `reference` and `library`. `tokens.css` holds the colours, spacing and the Inter and JetBrains Mono type
scale, and it is the only place a colour is written. `base.css` holds the element defaults and the `page-width`
measure that page sections share. `controls.css` holds `.tiled` and `.panel`: `.tiled` is the dark ground every
dark container stands on, with the panel artwork at its end, and `.panel` is the padded box that holds a section's
heading and actions. `library.css` draws the reference tree, whose rows are indented by 14 and 28 pixels from the
gutter.

Two widths are set in `tokens.css`. `--max` (1144px) is the page width: banners, frames and the package list fill
it. `--measure` (736px) is the one width of prose, lists, code and callouts on every document and docs page. An
index beside a list of pages may be 1128px wide, because no contents column sits beside it and its cards and
tables need the room. On screens up to 900px the home words stand on the darkened pattern, so the ground darkens
under them rather than the words moving onto a plain field.

The other sheets are one per page family: `home.css` (`home`, `pudu`, `try`, `posts`, `puda`), `packages.css` (the package layers),
`playground.css` (`workspace`, `playground`, `editor`), `download.css`, `multiplatform.css`, which is a sheet of one layer for the
multiplatform page, `blog.css` (`posts`, `blog`), and `community.css` (`community`, `puda`).

`posts.css` holds the post card and its cover, and it is joined into the home and blog sheets. A cover is the post's words over a
category's pattern: `.cover-news`, `.cover-releases`, `.cover-multiplatform` and `.cover-ecosystem` each name the motif file of that
category (`art/news.svg` and so on, written by [[website Art Motif]]), and darken the start of the ground under the words. A post's opening swaps its cover for the category's moving drawing (`art/*-moving.svg`),
so the header moves like the home page's opening, while the cards keep the still cover.

`blog.css` lays out the blog's opening, its sticky category tabs, the leading post, the follow block, and a post page: the reading
column of `--measure` beside a 240px contents column, which folds above the body below 960px. `community.css` lays out the community
page's hero with the logo mark, its channel cards in three columns, the three ways to take part, the requests list, and the closing band.

`puda.css` lays out the PUDA panel on the dark ground, with `art/puda.svg` at the right edge. Its drawing is the one written by
[[website Art Puda]].

Spacing between sections is one token, `--space-section`, set in `tokens.css` to 64px and to 44px at 760px and below. Each section
of a page takes it as its top or bottom distance, and the last section of a page ends with it too, so the distance is one value
in one place. The finder layer is in the common sheet, so the dialog is styled on
every page.

The Home sheet joins `home`, `pudu` and `try`, in that order. `pudu.css` is a layer of the Home sheet after `home`,
and it holds the pudu of the news section. `.pudu` places the drawing over the last story, and the keyframe rules
(`pudu-body`, `pudu-lean`, `pudu-head`, `pudu-ear`, `pudu-face`, `pudu-eyes`, `pudu-mouth`, `pudu-arm`,
`pudu-forearm`, `pudu-hoof`, `pudu-left`, `pudu-right`) run on one nine-second clock. Each part has its own
keyframes, written out as explicit percentage stops, and each part is assigned its rule by class. [[website Art Pudu]]
draws the parts.

The clock is one cycle of nine seconds. The figure pops up until its eyes show, looks to each side with a blink and
an ear twitch, dips, springs up, leans and waves, hops, and drops out of sight at about five seconds. It stays out of
sight for the rest of the cycle. Each move runs for 100 to 200 milliseconds, with an overshoot and a settle back to
rest. A child part follows its parent by tens of milliseconds, and only transforms are animated, so the browser
does not lay the page out again. The `--side` property is set to -1 on the left ear and 1 on the right, so one
keyframe rule turns each ear the other way. Without motion the figure stands still, waving.

The rules sit inside a `prefers-reduced-motion: no-preference` block.

`docs.css` lays out the documentation's contents column beside the article from 1000px wide. Below 1000px the
column is hidden, and the same sections appear in a folded `docs-toc-fold` disclosure above the article. The page
list folds in the same way at the narrow width (`docs-nav-mobile`).

`download.css` numbers each install step with a counter (`download-steps`, `download-step`), sets the commands of a
step beside its text (`download-commands`), and lays the archive table out as cards on a narrow screen.

Added in the video lessons work: two stylesheets, `lessons.css` for the course and the lesson pages and `player.css` for the video player, are built as the `Lessons` sheet and the player's layer.

## Invariants

- Every colour is a custom property defined in `tokens.css`.
- Motion rules respect `prefers-reduced-motion`, and the reduced rule set stops every animation.
- No file names a page address; selectors address structure and classes.
- The dark containers of every page use the `tiled` class, so one rule sets their ground.
- Prose, lists, code and callouts on document pages share the `--measure` width; no page sets its own text width.

## Grill Log

- **Q:** Should each document page set its own text width? **A:** No; one `--measure` width for prose, lists,
  code and callouts, with the index exception at 1128px. _Rationale:_ documents and docs pages read the same
  at every address, and a single token keeps the measure in one place. _Rejected:_ a width per page family.
- **Q:** One stylesheet by hand? **A:** No. _Rationale:_ layers let a page family change without reading the
  whole sheet, and the join keeps one request per sheet. _Rejected:_ a single file of several thousand lines.
- **Q:** Import between layers? **A:** No. _Rationale:_ the join is the only ordering rule; an import would add a
  second one. _Rejected:_ `@import` chains.
- **Q:** Give the multiplatform page its own sheet? **A:** Yes. _Rationale:_ its hero, choices and program blocks
  are used nowhere else, so they load only where they are shown. _Rejected:_ adding them to the common sheet.
- **Q:** Why explicit keyframes for each part rather than one eased loop? **A:** Overlap and overshoot are what make
  the parts read as joined. _Rationale:_ a child part that starts tens of milliseconds after its parent, and passes
  its mark before it settles, reads as one body; a single eased loop moves every part together and reads as
  separate shapes sliding. _Rejected:_ one eased loop applied to the whole figure.

Resolved Grill Log: the stylesheet is a fixed ordered set of layers joined once per sheet and addressed by content.

## Referenced by

[[website Service Assets]] · [[website public fonts]] · [[website View Layout]] · [[website View Multiplatform]] · [[website Art Motif]] · [[website Art Puda]] · [[website View Blog]] · [[website View Community]] · [[website View Puda]] · [[src/website/_MOC|Website source]]
