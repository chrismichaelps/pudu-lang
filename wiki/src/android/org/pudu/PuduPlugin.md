---
type: module
path: "@root/packages/pudu/v0.1/android/org/pudu/PuduPlugin.java"
fidelity: Active
domain: "[[Android Host]]"
subsystem: "[[Android Host]]"
tags: [module, android, plugin, api]
aliases: [Android Plugin Runtime]
---

# Android Plugin Runtime

## Purpose and interface

Public runtime for external or app-local native plugins on Android, API version 1 (`API_VERSION`).
A plugin is called by name and method with a string payload, and its reply arrives as an
asynchronous event (`EVENT_PLUGIN`, 110) carrying the caller's tag.

The runtime provides:

- an asynchronous command and event bus, reached through opcode 209;
- forwarding of activity results, permission results, new intents and lifecycle changes to plugins;
- a registry of custom native views, reached through kind 25 and opcode 210. Each registered view
  type is created by a factory, and its properties are set through `customProp`.

Internal view tags are fixed constants so that a plugin's container can be found on the view tree.

## Grill Log

- **Q:** Why is an API version exported? **A:** `API_VERSION` is a public constant (1) that a plugin can compare against the runtime before it calls an entry point.
- **Q:** Why do internal view tags have fixed values? **A:** The runtime finds its own containers and factories by these tags, so the values are constants rather than generated.

## Referenced by

[[Android Host]]
