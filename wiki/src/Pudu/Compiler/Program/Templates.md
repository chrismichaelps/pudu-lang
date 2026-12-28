---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Compiler/Program/Templates.hs"
fidelity: Active
subsystem: "[[Tooling]]"
grammar: "[[grammar/haskell]]"
tags: [module, compiler, templates]
aliases: [Compiler Program Templates]
---

# Compiler Program Templates

## Purpose and interface

Export `expandImportedTemplates`, which expands the templates, types, refinements and shape-bounded
functions that a module's imports bring in. `Supplied` holds what one module gives its importers, and
those of several modules combine, so an import, a dependency and the whole scope are one kind of value.

## Algorithm and invariants

- `expandImportedTemplates` runs the import pass over each module that imports templates or
  types, and also over any module whose `hasPendingTemplateWork` reports deferred template work,
  so a declaration deferred by [[Expand Template]] is resolved even when its module imports no
  templates itself.
- It maps each import to the refinement type names it brings into scope (selective items, or
  `Qualifier.Name` for whole-module imports) and runs the import pass when that set is non-empty,
  so direct construction of an imported refinement type is rejected with `E1075`.
- It follows the dependency closure of what an importer receives. It adds the dependencies'
  exported templates, types and functions under their qualifiers and appends the hidden dependency imports
  for them. The importer itself is never added.
- Hidden dependency imports never name the importer, so an importer's own aliases cannot change
  what an exported declaration resolves to.
- A selected template, or a function or type bounded by a shape, is removed from the import it was written in, since
  expansion replaces every use of it. An import that selected nothing else is removed.
- Importers receive only the exported refinements: `frontendRefinements` is filtered by the
  module's exported types. The import pass also receives the module's own `frontendRefinements`,
  so shape naming never lets a refinement own a generated shape ([[Expand Template]]).

## Linkage and referenced by

Requires [[Expand Template]] and [[Template Hygiene]]. Consumed by [[Compiler Program]].
[[src/Pudu/Compiler/_MOC]] · [[Compiler Program]]

## Imported trait names

The imported trait names of a module are supplied to template expansion, so a template that names an
imported trait is judged against that trait.
