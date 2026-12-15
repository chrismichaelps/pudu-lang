---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduServices.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, network, files, reminders]
aliases: [Android Services]
---

# Android Services

## Purpose and interface

Native services for a Pudu app on Android: network details, file download and upload with progress,
and a reminders store.

Events used:

| Event | Code | Carries |
|---|---|---|
| `EVENT_COMPLETED` | 47 | completion of a request |
| `EVENT_NET_DETAILS` | 106 | the network status query |
| `EVENT_TRANSFER_PROGRESS` | 107 | progress of a download or upload |
| `EVENT_TRANSFER_DONE` | 108 | the end of a transfer |
| `EVENT_REMINDERS_LIST` | 109 | the result of a reminders query |

Entry points: `netDetails`, `downloadFile(tag, url, destPath)`, `uploadFile(tag, url, srcPath,
method)`, `remindersQuery`, `remindersAdd` and `remindersComplete`.

## Grill Log

- **Q:** Why does a transfer report progress separately from completion? **A:** Progress and the end of a transfer are separate events (107 and 108), so the Pudu side can update a progress display and then close the transfer's tag.
- **Q:** What method does an upload use when none is given? **A:** An empty method name falls back to `POST`.

## Referenced by

[[Android Host]]
