---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Cli/Banner.hs"
fidelity: Active
grammar: "[[grammar/haskell]]"
tags: [module, cli, branding]
aliases: [Pudu CLI Banner]
---
# Pudu CLI Banner

## Purpose and interface

Renders the official pixelated Pudu `"P"` mark and styled CLI help banner for `pudu --help` and
`pudu help`, using Unicode half-block pixels (`▀`, `▄`, `█`) and exact 24-bit TrueColor ANSI
escapes sampled directly from `website/public/assets/pudu-lang-full-logo.png`:

- Top rounded pill of `"P"`: `#6786FC` (`RGB(103, 134, 252)`)
- Bottom vertical stem of `"P"` with rounded bottom-right: `#BADDFC` (`RGB(186, 221, 252)`)

Exports:
- `renderLogo :: Bool -> [Text]` — renders the 7-row half-block pixelated `"P"` mark (TrueColor ANSI when `True`, plain Unicode blocks when `False`).
- `renderHelp :: Bool -> Text -> [Text]` — renders the static CLI header (pixelated `"P"` side-by-side with title, version, and quickstart) plus grouped command sections. The sections are read from [[CLI Usage]], so the help screen and the per-command help share one table.
- `printHelp :: Bool -> Bool -> Text -> IO ()` — renders the CLI help screen; when animation is requested and stdout is a terminal, plays a fast ~210 ms in-place diagonal pixel-sweep reveal of the `"P"` mark using `\ESC[?25l` / `\ESC[7A` / `\ESC[?25h` (cursor restored via `bracket_`) before printing the command sections.
- `printReplBanner :: Bool -> Bool -> Text -> IO ()` — plays the same pixelated `"P"` brand header beside `puduci` interactive session tips (`:?`, `:load`, `:type`, `:quit`) when running interactively in a TTY.

## Invariants and negative logic

- Pure frame generation (`renderLogo`, `renderHelp`, `renderHeaderFrame`) stays separate from `IO` playback (`printHelp`).
- When color is disabled (`False`), emits zero ANSI escape sequences so piped output and scripts remain clean.
- Animation never runs when stdout is non-TTY, `NO_COLOR` is set, `CI` is set, or `PUDU_NO_ANIM=1` is set; `bracket_` guarantees the terminal cursor is always restored even on interruption.
- Does not change `pudu --version` single-line output.

## Grill Log

- **Q:** Does the banner use plain blocks when color is off? **A:** Yes. renderLogo answers TrueColor ANSI escapes when color is on and plain Unicode blocks when it is off.

- **Q:** Why use Unicode half-block characters (`▀`, `▄`, `█`) for the `"P"` mark? **A:** Standard terminal cells are ~2× taller than wide; packing 2 vertical pixels per row produces true square pixels and faithfully preserves the rounded geometry and two-tone horizontal split of `pudu-lang-full-logo.png`.
- **Q:** Should color escapes be emitted when stdout is piped? **A:** No, unless `PUDU_COLOR=1` is explicitly set; `NO_COLOR` always disables color.

## Dependencies and consumers

Uses `Data.Text`. Command sections come from `usageSections` in [[CLI Usage]]. Consumed by `app/Main.hs`. Registered in [[Pudu Cabal Manifest]].

## Referenced by

[[Pudu CLI]]
