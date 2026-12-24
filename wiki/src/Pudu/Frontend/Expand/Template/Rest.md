---
type: module
path: "@root/src/Pudu/Frontend/Expand/Template/Rest.hs"
fidelity: Active
domain: "[[Pudu Program]]"
subsystem: "[[Frontend]]"
grammar: "[[grammar/haskell]]"
tags: [module, frontend, expand, template]
aliases: [Expand Template Rest]
---

# Expand Template Rest

## Purpose

Pure helpers for a `..` inside a tuple pattern of a template condition. They split a tuple's elements between the patterns before the `..`, the patterns after it, and the rest that the `..` binds, and they move a rest between its element list and its tuple form.

## Interface

```haskell
data Alignment = Alignment
  { alignedElements :: ![(Located TypeSyntax, Located TypeSyntax)]
  , alignedRest :: !(Maybe (Located TypeSyntax, [Located TypeSyntax]))
  }

alignRest :: [Located TypeSyntax] -> [Located TypeSyntax] -> Maybe Alignment
elementsOf :: TypeSyntax -> Maybe [Located TypeSyntax]
holdsSpread :: [Located TypeSyntax] -> Bool
isPacked :: TypeSyntax -> Bool
packed :: Span -> [Located TypeSyntax] -> Located TypeSyntax
written :: Located TypeSyntax -> Located TypeSyntax
```

## Governance

- **Front and back:** `alignRest` takes the patterns before the `..` from the front of the elements and the patterns after it from the back. The rest is whatever lies between, and it may be empty.
- **One rest only:** A pattern holds at most one `..`. Two would leave the boundary between them undecided.
- **Too few is no match:** An element list shorter than the number of named patterns yields no alignment, so the condition takes its other branch.
- **Tuples only:** `elementsOf` reads a tuple's own elements, reads the unit type as no elements, and returns nothing for any other type, so a non-tuple never matches a tuple pattern.
- **Packed while in flight:** `packed` keeps a list of elements as a tuple whatever its length. A rest is carried in that form while templates are evaluated.
- **Written at the boundary:** `written` turns a one-element tuple into its element, because a tuple of one type is written as the type. The rest is written only where a type leaves the evaluation.
- **One element in flight:** A packed list of one element is compared as that element. Every pattern except a tuple pattern and `infer` reads it through `written`, and so do bound values and a repeated `infer`. A packed rest is never re-read through the argument as written, because that would split a tuple held as its only element.

## Grill Log

- **Q:** Why not write a rest of one element at once? **A:** The list holding a pair and the list of the pair's two elements would then be the same type, and no later step could tell them apart, so a recursion would stop early or enter the last element. The rest stays packed until it leaves the evaluation.
- **Q:** Why at most one `..`? **A:** A second one would leave the boundary between the two rests undecided, so the same tuple could split in more than one way.
- **Q:** What does `T extends (infer A, ..infer A)` answer for `(Int, Int)`? **A:** It matches, so `Twice[(Int, Int)]` is the first branch. A repeated name is two names and a comparison: `(infer A, ..infer A)` answers what `(infer A, ..infer B)` followed by "A and B are the same type" answers, for every tuple. The rest of one element is compared as that element, as `Same[Str, TupleTail[(Int, Str)]]` already is. _Rejected:_ comparing the rest as a tuple only when a name repeats, which would make the two spellings of one question disagree.

## Referenced by

[[src/Pudu/Frontend/_MOC]] · [[Expand Template]] · [[Template Pattern Spec]]
