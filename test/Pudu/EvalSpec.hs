{-| @Test.EvalSpec — coordinator for Pudu program evaluation properties -}
module Pudu.EvalSpec (evalProperties) where

import Test.QuickCheck (Property)
import Pudu.Eval.NamedSumSpec (namedSumProperties)

import Pudu.Eval.ArithmeticSpec
  ( testArithmetic
  , testIntegerWidths
  , testTupleOrdering
  )
import Pudu.Eval.BindingFlowSpec
  ( testBindings
  , testBranching
  , testLoops
  , testPureCalls
  , testUnwindFrameCleanup
  )
import Pudu.Eval.DataSpec
  ( testDecimalEquality
  , testArrayConcat
  , testData
  , testInterpolation
  , testKeyed
  , testNumericOccurrences
  , testTextMethods
  )
import Pudu.Eval.FunctionClosureSpec
  ( testDecimalImpls
  , testBuiltinImpls
  , testClosures
  , testFunctions
  , testSlotScopes
  , testTraitMethodValues
  )
import Pudu.Eval.SystemSpec
  ( testAsync
  , testBorrowing
  , testClock
  , testEffects
  , testFailures
  , testResourceIsolation
  , testResourceDisposal
  , testChannelWait
  , testScopes
  , testUnsafeRegions
  )
import Pudu.Eval.LoopStepSpec (testLoopSteps)
import Pudu.Eval.TextViewSpec (testTextView, testTextByteBoundary)
import Pudu.Eval.SystemsApiSpec (testSystemsApiAbiAndGuards)
import Pudu.Eval.VmDifferentialSpec
  ( testVmAggregateDifferential
  , testVmBytecodeVerifier
  , testVmCallDifferential
  , testVmEscapeBounds
  , testVmFloatDifferential
  , testVmIntDifferential
  )
import Pudu.Runtime.SeriesMapSpec (testSeriesMaps)

evalProperties :: [(String, IO Property)]
evalProperties = namedSumProperties <>
  [ ("Decimal equality follows numbers inside every structure", testDecimalEquality)
  , ("Decimal implementations reach direct generic and qualified calls", testDecimalImpls)
  , ("arithmetic and comparison follow declared operators", testArithmetic)
  , ("tuple relations follow lexicographic value ordering", testTupleOrdering)
  , ("bindings assignment and blocks evaluate in order", testBindings)
  , ("functions defaults and recursion evaluate", testFunctions)
  , ("conditionals and pattern matching select branches", testBranching)
  , ("loops iterate and jumps leave them", testLoops)
  , ("pure loop calls preserve parameters limits and fallback", testPureCalls)
  , ("loop step results preserve ordering refusals and cleanup", testLoopSteps)
  , ("byte-addressed text reads match a byte-level model", testTextView)
  , ("raw text-byte reads retain carriers and call spans", testTextByteBoundary)
  , ("control unwinds restore lexical frames", testUnwindFrameCleanup)
  , ("sum and record values construct and destructure", testData)
  , ("runtime failures report exact diagnostics", testFailures)
  , ("async calls stay cold until an async entry awaits them", testAsync)
  , ("borrowing and dereferencing read the same value", testBorrowing)
  , ("unsafe regions evaluate their block", testUnsafeRegions)
  , ("structured scopes join every task they start", testScopes)
  , ("built-in text methods answer with new values", testTextMethods)
  , ("function literals capture the environment they were written in", testClosures)
  , ("slot admission preserves ordered lexical scope and capture", testSlotScopes)
  , ("array concatenation joins two arrays", testArrayConcat)
  , ("maps and sets keep their contents in key order", testKeyed)
  , ("numeric occurrence storage preserves representatives and bounds", testNumericOccurrences)
  , ("persistent series maps preserve all snapshots and representatives", testSeriesMaps)
  , ("effects answer with a result and are refused at compile time", testEffects)
  , ("interpolated strings render their holes", testInterpolation)
  , ("calendar time and subprocesses answer with results", testClock)
  , ("fixed-width integers keep their width at run time", testIntegerWidths)
  , ("implementations reach built-in types", testBuiltinImpls)
  , ("a trait-qualified method value selects by its first argument", testTraitMethodValues)
  , ("runtime resource stores isolate concurrent evaluations", testResourceIsolation)
  , ("explicit disposal removes completed runtime resources", testResourceDisposal)
  , ("bounded channel waits preserve atomic admission and timer lifetime", testChannelWait)
  , ("VM integer JIT matches Tier-1 interpreter across random verified programs", testVmIntDifferential)
  , ("VM float64 JIT matches Tier-1 interpreter across IEEE-754 edge cases", testVmFloatDifferential)
  , ("VM aggregate JIT matches Tier-1 interpreter across array and record bounds", testVmAggregateDifferential)
  , ("VM recursive call JIT matches Tier-1 interpreter with memoization", testVmCallDifferential)
  , ("VM bytecode verifier rejects malformed opcodes registers targets and immediates", testVmBytecodeVerifier)
  , ("VM HTML and JSON escapers never write past destination capacity", testVmEscapeBounds)
  , ("native systems shim preserves target C ABI, overflow checks, MMIO alignment, and atomics", testSystemsApiAbiAndGuards)
  ]
