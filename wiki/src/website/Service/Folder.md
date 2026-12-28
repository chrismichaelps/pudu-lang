---
type: module
path: "@root/website/src/Service/Folder.pudu"
fidelity: Active
tags: [website, service, files]
aliases: [website Service Folder]
---
# Website Service Folder

Reads a directory of Markdown files as article sources. The documentation service and the blog service both read
their files through it, so the naming and address rules are held once.

`read(directory, prefix, kept)` lists the directory, keeps the names ending `.md`, sorts them, and reads each
file. A source's `address` is the prefix followed by the file's slug, `file` is the kept repository path with the
file name, and `text` is the file as written. `slugOf` removes the `.md` extension and then a leading number
followed by a dash, so `02-basics.md` has the slug `basics`. A name without such a number is its own slug.

A directory that cannot be listed, or that holds no Markdown file, returns `Err` with the directory. A file that
cannot be read returns `Err` with that file's path. Each caller chooses the error it reports: the documentation
service returns `DocsUnreadable` and the blog returns `PostsUnreadable`.

## Interface

| Item | Kind | Purpose |
| --- | --- | --- |
| `read` | function | the sources of a directory, in the order their names give |

## Invariants

- The sources follow the sorted file names, so the number prefix sets the reading order.
- An empty directory is an error, not an empty list.
- Every read happens once, when the site loads.

## Grill Log

- **Q:** Keep one reader for both services? **A:** Yes. The two services need the same rules for file names and addresses, and two readers would have to agree on sorting and slugs by hand.
- **Q:** Why refuse an empty directory? **A:** A site with no chapters or posts would start with an empty section that no reader can tell from a fault. Refusing at start-up names the directory instead.

Resolved Grill Log: one reader gives every Markdown directory the same order and address rules, and a directory that cannot be read stops the site from starting.

## Referenced by

[[website Service Docs]] · [[website Service Blog]] · [[website Site]] · [[src/website/_MOC|Website source]]
