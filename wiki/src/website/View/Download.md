---
type: module
path: "@root/website/src/View/Download.pudu"
fidelity: Active
tags: [website, view, download]
aliases: [website View Download]
---
# Website Download View

Renders the download page of the current release. Release facts come from [[website Service Releases]]; the
view only arranges them.

- **Banner.** A dark banner with a link naming the release, `Pre-release` or `Latest`, with its version and
  date, a line on what an archive holds, and one button per archive labelled with its operating system and
  its architecture and size. The first button is the primary one. A pre-release notes that the language may
  still change.
- **Install.** A section per archive with its architecture and file name. Each section holds three numbered
  steps: download and check the SHA-256, unpack, and run. Each step is a fenced block of commands in the
  shell of that archive's system. The `SHELLS` table gives each system its shell: `shasum -a 256 -c` on
  macOS, `sha256sum -c` on Linux, and PowerShell on Windows, where the file is fetched with `curl.exe` and
  its hash compared with `Get-FileHash`. Every block names the real file, so it runs as it stands.
- **Checksums.** A table of every archive, with its operating system, architecture, file, size and SHA-256.
- **What to do next.** Three cards: a first program, the release notes, and building from source for a
  platform with no archive. Below them a panel links to the playground.

The page loads the copy script and [[src/website/public/download-platform]]. The script moves the reader's
platform first and turns the install sections into tabs. Without it every archive and every step is shown.

## Interface

| Item | Purpose |
| --- | --- |
| `page` | the download page for one release |

## Invariants

- Each button and install section carries the archive's target as `data-platform`.
- The first download button is the primary button; the platform script may reorder, never remove, them.
- The checksum shown is the one the release publishes, copied without change.
- Each system's steps use that system's shell; no step names a command of another system.

## Grill Log

- **Q:** Put the release metadata in a separate title section? **A:** No; the banner holds the version and the
  pre-release notice. _Rationale:_ the page names the offered release before it lists the archives.
- **Q:** Detect the platform on the server? **A:** No; the page is prerendered and the same for everyone, so
  a script reorders what is already there. _Rationale:_ without script every choice is still shown and correct.
- **Q:** Why steps per archive? **A:** Each archive's file name differs, so the commands name the real file and
  can be run as they stand.
- **Q:** Why a shell per system? **A:** The checking and path commands differ, and a step must run as it stands.
  macOS and Linux share the POSIX shell but check with `shasum` and `sha256sum`; Windows needs PowerShell for
  both the hash and the `PATH` entry. _Rejected:_ one POSIX block for every system, which fails on Windows.

Resolved Grill Log: the page shows the release's archives, checksums and steps as the release publishes them;
the view adds no release facts of its own.

## Referenced by

[[website Service Releases]] · [[website View Banner]] · [[src/website/public/download-platform]] · [[src/website/_MOC|Website source]]
