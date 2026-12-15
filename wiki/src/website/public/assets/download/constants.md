---
type: module
path: "@root/website/public/assets/download/constants.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, download, constants]
aliases: [Download Constants]
---

# Download Constants

## Purpose and interface

Names the selectors, class names, and archive targets used by the download page scripts.

```javascript
export const BUTTONS = ".download-buttons";
export const BUTTON = ".download-button";
export const PRIMARY = "button-light";
export const SECONDARY = "button-ghost";
export const PLATFORMS = ".download-platforms";
export const PLATFORM = ".download-platform";
export const TABLIST_CLASS = "download-tabs";
export const TAB_CLASS = "download-tab";
export const TABBED_CLASS = "is-tabbed";
export const TARGETS = { mac: "darwin-arm64", linux: "linux-amd64" };
```

`TARGETS` maps an operating system to the single archive that system ships.

## Grill Log

- **Q:** Why is there one archive per system in `TARGETS`? **A:** Each system has one archive in the release,
  so a reader's system names exactly one download to prefer.

## Referenced by

website/public/assets/download/buttons · website/public/assets/download/tabs
