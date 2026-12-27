---
type: moc
tags: [moc, module]
---

# Syntax Internals Map

- [[Syntax Cache Provenance]] — refuse unsupported spans before deferred storage.

- [[Syntax Located]] — uniform source locations and safe span composition.
- [[Syntax Name]] — dotted module/name paths.
- [[Syntax Printer]] — checked syntax rendered back to Pudu source.
- [[Statement Inlining]] — splices statement blocks that bind nothing.
- [[Syntax Compound]] — `place op= value` written as the assignment it stands for, with each index worked out once.
- [[Syntax Dropped]] — the values nothing reads are dropped by rewriting the branches of statements, loop bodies and `-> ()` bodies.
- [[Syntax Rewrite]] — rebuilds a tree by one step at each node; shared by macro and template expansion.
- [[Syntax Walk]] — every expression a declaration holds, found with an explicit work stack; shared by lint and lifecycle uses.
- [[Syntax Tree]] — mutually recursive untyped declarations, blocks, statements, types, and expressions.

The mutually recursive tree remains one data-only file; behavior belongs to parser and semantic modules.
- [[Syntax Stored]] — the stored form of every tree node, with deferred declarations and bodies.

## Referenced by

[[Syntax]] · [[src/Pudu/Frontend/_MOC]]

- [[Syntax Pattern Bindings]] — names introduced by one alternative path (#542).
