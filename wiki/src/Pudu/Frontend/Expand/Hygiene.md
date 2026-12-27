---
type: module
path: "@root/packages/pudu/v0.1/src/Pudu/Frontend/Expand/Hygiene.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
depth_score: 0.7
depth_status: DEEP
coupling: 4.0
interface_stability: 0.8
tags: [module, deep, expand, hygiene]
aliases: [Template Hygiene, Expand Hygiene]
---

# Template Hygiene

## Purpose

Keep every name an exported `template`, `type` or shape-bounded function resolves bound to the module that declares it. An importer receives the declaration with its names already rewritten, so the importer never needs the declaring module's imports, aliases, or private helpers to expand it correctly. Fixes #1153.

## Interface

The module exports these functions. Each works on one module's syntax, and none reads the filesystem.

- `DeclarationScope` describes one module's names: its whole-module import qualifiers, its selective import items, the exported types, traits and templates it declares, and its exported values.
- `declarationScope` builds the scope of a module from its declarations and imports.
- `dependencyQualifier` produces the reserved qualifier `__PuduDep_` followed by the module's segments joined with `__`, where an underscore inside a segment is written `_x`. The qualifier is never a name a source file can write, and two distinct modules never share one: `Lib.Shape` gives `__PuduDep_Lib__Shape` and `Lib__Shape` gives `__PuduDep_Lib_x_xShape`.
- `dependencyImport` produces the hidden import `import M as <qualifier>` for a dependency module.
- `hygienicTemplate` and `hygienicTypeDecl` rewrite a declaration so that every name its module resolves reads `<dependency qualifier of the declaring module>.<item>`.
- `hygienicTypeDecl` covers the bounds of the type parameters, the base of an extended record and every type of the definition.
- `hygienicFunction` does the same for a shape-bounded function: every value, constructor, type and trait its body reads.
- `templateDependencies`, `typeDeclDependencies` and `functionDependencies` list the modules a rewritten declaration reaches through dependency qualifiers.
- `readableName :: Text -> Text` rewrites every dependency qualifier in a text back to the module it stands for (`__PuduDep_Std__Http.Method` reads `Std.Http.Method`, decoding `_x` as an underscore and `__` as a segment separator), so editor hover and other reader-facing output never show the reserved qualifier.

## Governance

- **Rewrite what the declaring module resolves, and nothing else.** A name the declaration binds itself is left as written: template parameters, `infer` variables, comprehension keys, variadic names, match-arm captures, and type parameters. A name the declaring module does not resolve, such as a built-in template or a primitive, is also left as written.
- **Rewrite at export.** `Pudu.Compiler.Program.finish` makes each exported template and type hygienic within its declaring module, once, before any importer sees it.
- **Closure over dependencies.** `expandImportedTemplates` follows the dependency closure of what an importer receives. It adds the dependencies' exported templates and types under their qualifiers and appends the hidden dependency imports that make those qualifiers resolve. The importer itself is never added as a dependency of its own imports.
- **One statement of what is free.** Names are found and replaced through [[Expand Names]]. A path of two names reads a module before a type of the same name.
- **Reserved qualifiers.** The `__PuduDep_` prefix cannot collide with an authored module name, so a hidden qualifier never shadows a name the importer wrote.
- **Replaces `qualifyTypeDecl`.** The earlier export rewrite in [[Expand Template]] qualified only type references. Hygiene subsumes it for both templates and types, and that function was removed.
- **Std declarations depend on explicit imports.** [[Std Types Web]] imports Std.Html, Std.Http, Std.Http.Server, Std.Http.Server.Guard, Std.Http.Server.Route, Std.Http.Sse, and Std.Web.Style. [[Std Types Ui]] imports Std.Html, Std.Ui, and Std.Web.Style. Each declaration reaches its names through those imports, so a caller needs no import under a fixed alias.

## Algorithm

For each module that exports templates or types, compute its `DeclarationScope`. Rewrite each exported declaration by replacing every resolved name with its dependency qualifier form. Record the dependency modules the rewritten declarations reach. An importer that imports a template or type then receives the rewritten declaration, the dependency closure, and the hidden imports for that closure. Expansion in the importer resolves the qualifiers against those imports.

## Negative Logic (Prohibited Paths)

- No filesystem reads and no module loading. The module receives syntax and returns syntax.
- No rewriting of a name the declaration binds, and no rewriting of an unresolved name. Rewriting either would change the declaration's meaning.
- No hidden import of the importer into its own closure.
- No reliance on importer aliases. Two importers with different aliases receive the same rewritten declaration.

## Edge Cases

- A template that names an imported type through a selective import rewrites that name to the dependency qualifier, so importing the template alone is enough.
- A type parameter that shares a name with an imported type stays a parameter.
- A built-in template name, such as `Partial`, stays as written because no module resolves it.
- A dependency reached by two exported declarations is imported once.
- Module names that differ only in `.` versus `__` (`Lib.Shape` and `Lib__Shape`) get distinct qualifiers, so an importer of both keeps each declaration's names. Fixes #1177.

## Verification

- Invariants: a rewritten name denotes what it denoted in its declaring module; a name the declaring module does not resolve is untouched; two importers with any aliases agree on the result, for template bodies and whole type terms.
- The integration properties "imported templates and types resolve their names where they are declared" and "the Std.Types fixture checks with no diagnostics" in `test/Pudu/Frontend/TemplateScopeSpec.hs` exercise the same wiring through the compiler.
- The properties "modules whose names differ only in `.` and `__` keep their own template names" and "dependency qualifiers are distinct and read back as their modules" in `test/Pudu/Frontend/TemplateScopeSpec.hs` cover the qualifier encoding.

## Depth

DEPTH 0.7 (DEEP). The module hides scope computation, declaration rewriting, dependency closure, and hidden-import construction behind a small set of total functions.

## Grill Log

- **Q:** Why rewrite at export instead of resolving template bodies in the declaring module's scope at expansion time? **A:** Expansion runs inside the importer before name resolution. A rewritten name carries its meaning with it, and the import pass only has to add the hidden imports. _Rejected:_ requiring every Std.Types caller to import std modules under fixed aliases.
- **Q:** Why escape underscores instead of choosing another separator? **A:** Module segments may contain any identifier character, so every single-character separator can occur in a segment. Writing `_` as `_x` keeps the qualifier a plain identifier and makes decoding a single left-to-right scan: after `_` comes `x` (an underscore) or `_` (a separator). _Rejected:_ a length prefix per segment, which hover output would have to strip.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[Expand Template]] · [[Compiler Program]] · [[Std Types]] · [[Std Types Web]] · [[Std Types Ui]] · [[Shape Key]] · [[Expand Names]]
