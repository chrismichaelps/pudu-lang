---
type: module
path: "@root/website/public/assets/docs/contents.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, docs]
aliases: [Docs Contents Marker]
---

# Docs Contents Marker

## Purpose

Marks, in the docs page table of contents, the link to the section being read. The contents are
plain links and work without this script; with it, the link for the section under the reading line
carries `aria-current="location"` as the reader scrolls.

## Interface

The module exports nothing. It runs at load, finds the contents links and their headings, and binds its listeners to the page.

## Algorithm

Each contents link is paired with the heading its hash names. Heading positions are measured in page
coordinates when the document's size changes, not during scroll, so a scroll handler reads no layout.
A scroll or hash change schedules one animation frame. In that frame the last heading above the reading
line is chosen; once the page cannot scroll further, the last section is chosen.

## Negative Logic (Prohibited Paths)

- No layout reads inside the scroll handler. The measurement happens on resize and is reused.
- No more than one pending frame: repeated scroll events collapse into one mark.

## Grill Log

- **Q:** Why are positions cached instead of read during scroll? **A:** Reading layout inside a scroll
  handler forces the browser to lay the page out in the middle of a frame; the cache is rebuilt by a
  resize observer when the page changes size.
- **Q:** Why does the last section win at the bottom of the page? **A:** A short final section may never
  reach the reading line, so at the end of the page the final section is the one being read.

## Referenced by

website/public/assets/docs/constants
