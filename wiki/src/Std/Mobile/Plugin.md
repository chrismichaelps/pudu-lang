---
type: module
path: "@root/packages/pudu/v0.1/lib/Std/Mobile/Plugin.pudu"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Standard Library]]"
grammar: "[[grammar/pudu]]"
tags: [module, stdlib, mobile, plugin, custom-view, unstable]
aliases: [Std Mobile Plugin]
---

# Std Mobile Plugin

## Purpose and interface

Calls into native plugins and hosts custom native views. Marked `@unstable("mobile")`.

- `call(reported, plugin, method, payload) -> Bytes`: invokes a registered native plugin, answered by
  `View.PluginEvent(reported, ok, responsePayload)`.
- `createView(node) -> Bytes`: creates a container node of the custom view kind.
- `mountView(node, typeName, initialProps) -> Bytes` and `setViewProp(node, typeName, key, value) -> Bytes`:
  mount a registered custom view and update one of its properties.

## Grill Log

- **Q:** Why does `mountView` pass the initial props under the key `__type__`?
  **A:** The native side reads the view's type name through that key, so the mount carries the type
  and its initial properties in one property write.

## Referenced by

Std Mobile
