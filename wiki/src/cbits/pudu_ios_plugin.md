---
type: module
path: "@root/packages/pudu/v0.1/cbits/pudu_ios_plugin.h"
fidelity: Active
domain: "[[iOS Host Adapter]]"
subsystem: "[[iOS Host Adapter]]"
tags: [module, ios, plugin, api]
aliases: [iOS Plugin Header]
---

# iOS Plugin Header

## Purpose and interface

Native iOS plugin runtime, API version 1. It is the iOS side of the plugin runtime of the Android
host, and it follows the same command and event numbering.

Provided:

- an asynchronous command and event bus, reached through opcode 209, with replies as event 110;
- lifecycle, URL-open, push-token and presenter hooks;
- a registry of custom native view types, reached through kind 25 and opcode 210.

The header includes the event, node and stream headers of the iOS host and the platform's
runtime support of the platform.

## Grill Log

- **Q:** Why do both platforms use the same opcode and event numbers? **A:** A plugin addresses the same command bus on either host, so its calls do not change between platforms.
- **Q:** Why does the iOS runtime have presenter hooks? **A:** Presenting view controllers is an iOS-specific hook, so the header declares it and the Android runtime does not.

## Referenced by

[[iOS Host Adapter]]
