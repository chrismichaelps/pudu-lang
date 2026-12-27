{-# LANGUAGE DefaultSignatures, FlexibleContexts, TypeOperators #-}
{-| @Syntax.Provenance — checks source ownership before deferred cache storage. -}
module Pudu.Frontend.Syntax.Provenance (cacheableDeclarations, cacheableModule, cacheableSpan) where

import Data.List.NonEmpty (NonEmpty)
import Data.Text (Text)
import GHC.Generics
  ( Generic, K1 (..), M1 (..), Rep, U1, (:+:) (..), (:*:) (..), from )
import Pudu.Cache.Persist (Sources (..))
import Pudu.Foreign.Extent (ExtentUnit)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName)
import Pudu.Frontend.Syntax.Tree
  ( ArrayRest, Attribute, AttributeDeclarationValue, AttributeParameter, BindingKind, Block, Capability, ComptimeFor, Constraint
  , Declaration, Derive, DeriveRequest, DeriveShape, Expression, FieldDeclaration
  , FieldInit, FieldPattern, Foreign, ForeignCallback, ForeignCallbackParameter
  , ForeignCallbackGroup, ForeignCallbackMember, ForeignDelegate, ForeignDelegateMethod, ForeignCallbackPassing, ForeignClass
  , ForeignFunction, ForeignLength, ForeignMethod, ForeignParameter, Function
  , FunctionBody, Impl, Import, Literal, Macro, MacroKind, MacroParam, MatchArm
  , Module, Parameter, Pattern, Statement, Template, TemplateBody, TemplateFieldFilter, TemplateKeyTarget, TemplateMatchArm, TemplateParam, TemplatePattern, TemplateTypeExpr, Trait, TypeDeclarationValue
  , TypeDefinition, TypeParam, TypeSyntax, Variant, VariantPayload, Visibility )
import Pudu.IntegerLiteral (IntegerKind)
import Pudu.Source (Span, emptySpan, sameSpanSource, spanOrigin)

cacheableModule :: Sources -> Module -> Bool
cacheableModule = ownedBy . anchorsOf

cacheableSpan :: Sources -> Span -> Bool
cacheableSpan = ownedBy . anchorsOf

cacheableDeclarations :: Sources -> [Located Declaration] -> Bool
cacheableDeclarations = ownedBy . anchorsOf

{-| Where a stored span may point. A module stored for its own text alone holds
    no generated span; one stored with guests may, when both the definition
    and the request are among them. -}
data Anchors = Anchors ![Span] !Bool

anchorsOf :: Sources -> Anchors
anchorsOf sources = Anchors (map emptySpan (ownSource sources : guestSources sources)) (not (null (guestSources sources)))

class Owned a where
  ownedBy :: Anchors -> a -> Bool
  default ownedBy :: (Generic a, GOwned (Rep a)) => Anchors -> a -> Bool
  ownedBy anchor = gowned anchor . from

class GOwned f where
  gowned :: Anchors -> f a -> Bool

instance GOwned U1 where
  gowned _ _ = True

instance Owned c => GOwned (K1 i c) where
  gowned anchor (K1 value) = ownedBy anchor value

instance GOwned f => GOwned (M1 i c f) where
  gowned anchor (M1 value) = gowned anchor value

instance (GOwned f, GOwned g) => GOwned (f :*: g) where
  gowned anchor (left :*: right) = gowned anchor left && gowned anchor right

instance (GOwned f, GOwned g) => GOwned (f :+: g) where
  gowned anchor (L1 value) = gowned anchor value
  gowned anchor (R1 value) = gowned anchor value

instance Owned Span where
  ownedBy (Anchors anchors generated) value = among value && case spanOrigin value of
    Nothing -> True
    Just (definition, request, _) -> generated && among definition && among request
   where
    among found = any (sameSpanSource found) anchors

instance Owned a => Owned (Located a) where
  ownedBy anchor (Located at value) = ownedBy anchor at && ownedBy anchor value

instance Owned a => Owned [a] where
  ownedBy anchor = all (ownedBy anchor)

instance Owned a => Owned (NonEmpty a) where
  ownedBy anchor = all (ownedBy anchor)

instance Owned a => Owned (Maybe a) where
  ownedBy anchor = maybe True (ownedBy anchor)

instance Owned Text where ownedBy _ _ = True
instance Owned Int where ownedBy _ _ = True
instance Owned Integer where ownedBy _ _ = True
instance Owned Bool where ownedBy _ _ = True
instance Owned Char where ownedBy _ _ = True
instance Owned ModuleName where ownedBy _ _ = True
instance Owned IntegerKind where ownedBy _ _ = True

instance Owned Module
instance Owned Import
instance Owned Visibility
instance Owned Capability
instance Owned BindingKind
instance Owned Declaration
instance Owned Function
instance Owned TypeParam
instance Owned Constraint
instance Owned TypeDeclarationValue
instance Owned TypeDefinition
instance Owned FieldDeclaration
instance Owned Variant
instance Owned VariantPayload
instance Owned Trait
instance Owned Impl
instance Owned Macro
instance Owned MacroParam
instance Owned MacroKind
instance Owned Attribute
instance Owned AttributeDeclarationValue
instance Owned AttributeParameter
instance Owned DeriveShape
instance Owned Derive
instance Owned DeriveRequest
instance Owned ComptimeFor
instance Owned Parameter
instance Owned TypeSyntax
instance Owned Template
instance Owned TemplateParam
instance Owned TemplateBody
instance Owned TemplateFieldFilter
instance Owned TemplateKeyTarget
instance Owned TemplateMatchArm
instance Owned TemplatePattern
instance Owned TemplateTypeExpr
instance Owned FunctionBody
instance Owned Block
instance Owned Statement
instance Owned Literal
instance Owned Pattern
instance Owned ArrayRest
instance Owned FieldPattern
instance Owned Foreign
instance Owned ForeignClass
instance Owned ForeignMethod
instance Owned ForeignCallbackGroup
instance Owned ForeignDelegate
instance Owned ForeignDelegateMethod
instance Owned ForeignCallbackMember
instance Owned ForeignCallbackPassing
instance Owned ForeignLength
instance Owned ExtentUnit
instance Owned ForeignCallback
instance Owned ForeignCallbackParameter
instance Owned ForeignFunction
instance Owned ForeignParameter
instance Owned FieldInit
instance Owned MatchArm
instance Owned Expression
