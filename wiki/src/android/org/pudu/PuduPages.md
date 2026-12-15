---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduPages.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, pages, control]
aliases: [Android Page Control]
---

# Android Page Control

## Purpose and interface

A page indicator for a Pudu app on Android: one dot per page, with the current page drawn in the
accent color. Tapping a dot reports `VALUED` (21) with the index of that page.

The control is a horizontal linear layout. It is a display and selection control only and does not
itself change pages; the app's pager responds to the reported index.

## Grill Log

- **Q:** What marks the current page? **A:** It is drawn in the accent color, and each other dot is drawn in the default color.

## Referenced by

[[Android Host]]
