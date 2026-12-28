{-| @Test.Compiler.Program.AttributeSpec — attributes name declarations.

    An attribute nothing declares would change nothing and say nothing, so each
    refusal here is a typo or a misuse that used to pass in silence. -}
module Pudu.Compiler.Program.AttributeSpec
  ( testDeclaredAttributes
  ) where

import Pudu.Compiler.Program.Common (codes, runEntry)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

{-| A declared attribute is accepted with arguments of its kinds; an unknown
    name, a wrong argument kind, a name one module declares twice, an undeclared
    read in a derive, and a parameter kind that is no literal are refused. -}
testDeclaredAttributes :: IO Property
testDeclaredAttributes = do
  accepted <- codes "test-fixtures/attributes/DeclaredAttribute.pudu"
  unknown <- codes "test-fixtures/attributes/UnknownAttribute.pudu"
  wrongKind <- codes "test-fixtures/attributes/WrongAttributeArgument.pudu"
  repeatedDeclaration <- codes "test-fixtures/attributes/RepeatedDeclaration.pudu"
  apart <- runEntry "test-fixtures/attributes/apart/Main.pudu"
  apartMisfit <- codes "test-fixtures/attributes/apart/Misfit.pudu"
  own <- codes "test-fixtures/attributes/apart/Own.pudu"
  undeclaredRead <- codes "test-fixtures/attributes/UndeclaredRead.pudu"
  unsupported <- codes "test-fixtures/attributes/UnsupportedKind.pudu"
  lifecycle <- codes "test-fixtures/attributes/LifecycleDeclarations.pudu"
  typeOnFunction <- codes "test-fixtures/attributes/TypeAttributeOnFunction.pudu"
  redeclared <- codes "test-fixtures/attributes/RedeclaredLifecycle.pudu"
  onConstant <- codes "test-fixtures/attributes/AttributeOnConstant.pudu"
  typeOnConstant <- codes "test-fixtures/attributes/TypeAttributeOnConstant.pudu"
  afterExport <- codes "test-fixtures/attributes/AttributeAfterExport.pudu"
  repeatedField <- codes "test-fixtures/attributes/RepeatedFieldName.pudu"
  repeatedVariant <- codes "test-fixtures/attributes/RepeatedVariantName.pudu"
  repeatedPayload <- codes "test-fixtures/attributes/RepeatedPayloadName.pudu"
  skippedName <- codes "test-fixtures/attributes/SkippedName.pudu"
  misfit <- codes "test-fixtures/attributes/DefaultMisfit.pudu"
  misread <- codes "test-fixtures/attributes/MisreadKind.pudu"
  pure $ conjoin
    [ counterexample "declared attributes with arguments of their kinds are accepted" (accepted === [])
    , counterexample "an attribute nothing declares is refused" (unknown === ["E3104"])
    , counterexample "an argument of the wrong literal kind is refused" (wrongKind === ["E3105"])
    , counterexample "a module declaring one attribute twice is refused" (repeatedDeclaration === ["E3106"])
    , counterexample "modules declare one name apart, each derive reading its own" (apart === Just "\"2,11x,\"")
    , counterexample "a use must suit every derived trait's module" (apartMisfit === replicate 3 "E3105")
    , counterexample "a module's own declaration is the one it uses" (own === ["E3105"])
    , counterexample "a derive reading an undeclared attribute is refused" (undeclaredRead === ["E3104"])
    , counterexample "a parameter kind that is no literal is refused" (unsupported === ["E1069"])
    , counterexample "lifecycle attributes annotate modules, functions, traits, members and implementations" (lifecycle === [])
    , counterexample "a type's attribute on a function is refused" (typeOnFunction === ["E1064"])
    , counterexample "a lifecycle name declared outside Std.Lifecycle is refused" (redeclared === ["E3106"])
    , counterexample "a constant takes lifecycle attributes" (onConstant === [])
    , counterexample "a type's attribute on a constant is refused" (typeOnConstant === ["E1064"])
    , counterexample "attributes written after export are refused" (afterExport === ["E1064"])
    , counterexample "two fields under one name are refused" (repeatedField === ["E3093"])
    , counterexample "two variants under one name are refused by each derive" (repeatedVariant === ["E3093", "E3093"])
    , counterexample "two payload fields under one name are refused" (repeatedPayload === ["E3093"])
    , counterexample "a skipped field holds no name" (skippedName === [])
    , counterexample "a default its field cannot hold is refused" (misfit === replicate 5 "E3105")
    , counterexample "a derive reading an attribute as another kind is refused unused" (misread === replicate 4 "E3105")
    ]
