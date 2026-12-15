---
type: module
path: "@root/website/public/assets/packages/install/picker.js"
fidelity: Active
domain: "[[Website]]"
subsystem: "[[architecture/DELIVERY]]"
tags: [module, website, packages, install]
aliases: [Install Version Picker]
---

# Install Version Picker

## Purpose and interface

- `bindVersionPickers(root)`: for each `.install-select` under `root`, a change rewrites the install command
  shown in the enclosing `.install-panel`. The command is `pudu install <package>`, with `@<version>` appended
  when a version is chosen.

## Algorithm

The package name comes from the command's `data-package` attribute. The displayed text and the copy button's
`data-copy` value are rewritten together, so copying always yields the command on screen. Missing elements
end the handler without change.

## Negative Logic (Prohibited Paths)

- The copy value and the displayed text are never updated separately; a copy must match what the reader sees.

## Grill Log

- **Q:** Why is the version appended only when one is chosen? **A:** An empty choice means the latest version,
  and the bare install line is the command for that case.

## Referenced by

website/public/assets/packages/clipboard/copy
