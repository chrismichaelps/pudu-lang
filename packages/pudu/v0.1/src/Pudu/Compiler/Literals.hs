{-# LANGUAGE DefaultSignatures #-}
{-# LANGUAGE FlexibleContexts #-}
{-# LANGUAGE TypeOperators #-}

{-| @Compiler.Literals — resolves checked facts into syntax once, after checking

    A literal's kind and value are fixed once checking has run, so the module
    the evaluator runs carries them as `ResolvedInteger` rather than as text to
    parse on every evaluation. The kind is chosen by the evaluator's own rule,
    `integerLiteralValue`, so the rewritten module means what the parsed one
    did. A literal that does not parse is left for the evaluator to answer.

    A reference that chose types for parameters bounded by a trait with a
    static member is rewritten to apply them explicitly, in the declaration's
    parameter order, so the call carries the selection erasure would lose.

    `[]` on a type implementing `Std.Index` becomes a call: `value[i, j]` is
    `#index(value, (i, j))` and `value[i, j] = item` is
    `#setIndex(&mut value, (i, j), item)`, with the key a tuple or an array as
    checking decided. Arguments run in order, so the target, each index and the
    item run in the order they were written, once each. `#` cannot begin a
    written name, so nothing a program declares can stand in for these.

    A use ownership checking found to move a value that needs drop is wrapped
    in `moveOperator`, so each engine reads the move from the module it runs. -}
module Pudu.Compiler.Literals
  ( resolveOwnerSelections
  , resolveLiterals
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Data.Type.Equality ((:~:) (..))
import Data.Typeable (Typeable, eqT)
import GHC.Generics
import Pudu.Eval.Match (integerLiteralValue)
import Pudu.Eval.Value (Value (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree
import Pudu.Ownership (moveOperator)
import Pudu.IntegerLiteral (IntegerKind, parseIntegerLiteral)
import Pudu.Source (Span, mergeSpans)
import Pudu.Type (SubscriptKey (..))
import Pudu.Type.Value (Type (..), OwnerSelection (..), ProviderSelection (..), nominalKey, capabilityList)

{-| The module with every integer literal in expression position resolved to
    the kind checking gave its span. -}
resolveLiterals :: Map Span Text -> Map Span [Type] -> Map Span ProviderSelection -> Map Span OwnerSelection -> Set Span -> Map Span SubscriptKey -> Module -> Module
resolveLiterals kinds selections providers owners moves subscripts = walk (Facts kinds selections providers owners moves subscripts False)

{-| Lower only generated owner annotations into printable ordinary applications. -}
resolveOwnerSelections :: Map Span [Type] -> Module -> Module
resolveOwnerSelections selections
  | Map.null selections = id
  | otherwise = walk (Facts Map.empty selections Map.empty Map.empty Set.empty Map.empty True)

data Facts = Facts
  { factKinds :: !(Map Span Text)
  , factSelections :: !(Map Span [Type])
  , factProviders :: !(Map Span ProviderSelection)
  , factOwners :: !(Map Span OwnerSelection)
  , factMoves :: !(Set Span)
  , factSubscripts :: !(Map Span SubscriptKey)
  , factOwnersOnly :: !Bool
  }

{-| The reference with its selection applied. An explicit application already
    carries the written prefix of the same list, so it is replaced whole. -}
select :: Span -> [Type] -> Expression -> Expression
select spanValue chosen value = TypeApplication target written
 where
  target = stripOwner $ case value of
    TypeApplication inner _ -> inner
    _ -> Located spanValue value
  stripOwner (Located _ (MemberExpression (Located ownerAt (TypeApplication owner _)) member)) =
    Located ownerAt (MemberExpression owner member)
  stripOwner other = other
  written = map (typeSyntax spanValue) chosen

hasSelectedOwner :: Expression -> Bool
hasSelectedOwner value = case value of
  MemberExpression (Located _ TypeApplication{}) _ -> True
  TypeApplication inner _ -> hasSelectedOwner (locatedValue inner)
  _ -> False

{-| A settled type as the syntax naming it. A nominal keeps its full key, so
    only a parameter is written with one segment; what has no name is invalid
    and selects nothing. -}
typeSyntax :: Span -> Type -> Located TypeSyntax
typeSyntax spanValue held = Located spanValue $ case held of
  NominalType owner arguments -> case Text.splitOn "." (nominalKey owner) of
    first : rest -> NamedType (ModuleName (first :| rest)) (map recurse arguments)
    [] -> InvalidType
  RigidType name -> NamedType (ModuleName (NonEmpty.singleton name)) []
  AppliedType headType arguments -> case locatedValue (recurse headType) of
    NamedType path prefix -> NamedType path (prefix <> map recurse arguments)
    _ -> InvalidType
  DynamicTypeValue owner -> case locatedValue (recurse (NominalType owner [])) of
    NamedType path _ -> DynamicType path
    _ -> InvalidType
  FunctionTypeValue asynchronous inputs result -> FunctionType asynchronous (map recurse inputs) (recurse result)
  RestrictedType capabilities target -> UnsafeType (map (Located spanValue) (capabilityList capabilities)) (recurse target)
  NeverType -> NamedType (ModuleName (NonEmpty.singleton "Never")) []
  TupleTypeValue members -> TupleType (map recurse members)
  ReferenceTypeValue mutable target -> ReferenceType mutable (recurse target)
  UnitTypeValue -> UnitType
  _ -> InvalidType
 where
  recurse = typeSyntax spanValue

{-| A literal as the evaluator would build it, when its text parses. -}
resolveOne :: Map Span Text -> Span -> Literal -> Literal
resolveOne kinds spanValue literal = case literal of
  IntegerValue text
    | Just _ <- parseIntegerLiteral text
    , IntValue kind number <- integerLiteralValue (Map.lookup spanValue kinds) literal ->
        ResolvedInteger kind number
  _ -> literal

class Walk a where
  walk :: Facts -> a -> a
  default walk :: (Generic a, GWalk (Rep a)) => Facts -> a -> a
  walk kinds = to . gwalk kinds . from

class GWalk f where
  gwalk :: Facts -> f p -> f p

instance GWalk V1 where
  gwalk _ value = value

instance GWalk U1 where
  gwalk _ value = value

instance Walk c => GWalk (K1 i c) where
  gwalk kinds (K1 value) = K1 (walk kinds value)

instance GWalk f => GWalk (M1 i c f) where
  gwalk kinds (M1 value) = M1 (gwalk kinds value)

instance (GWalk f, GWalk g) => GWalk (f :+: g) where
  gwalk kinds (L1 value) = L1 (gwalk kinds value)
  gwalk kinds (R1 value) = R1 (gwalk kinds value)

instance (GWalk f, GWalk g) => GWalk (f :*: g) where
  gwalk kinds (left :*: right) = gwalk kinds left :*: gwalk kinds right

{-| The one place the walk changes anything: an expression that is an integer
    literal, where the span that keys its kind is at hand. -}
instance (Walk a, Typeable a) => Walk (Located a) where
  walk kinds (Located spanValue value) = case eqT :: Maybe (a :~: Expression) of
    Just Refl
      | not (factOwnersOnly kinds), Just call <- subscriptCall kinds spanValue value ->
          Located spanValue call
      | not (factOwnersOnly kinds), NameExpression (_ :| []) <- value, Set.member spanValue (factMoves kinds) ->
          moved spanValue value
      | not (factOwnersOnly kinds), RecordExpression (ModuleName path) fields <- value ->
          let selected = case Map.lookup spanValue (factOwners kinds) of
                Just (VariantOwner owner label names) -> ModuleName ("::sum::" :| (nominalKey owner : label : names))
                Just (ConcreteOwner owner) -> ModuleName (nominalKey owner :| [])
                _ -> ModuleName (NonEmpty.last path :| [])
           in Located spanValue (RecordExpression selected (walk kinds fields))
      | not (factOwnersOnly kinds), LiteralExpression literal <- value ->
          Located spanValue (LiteralExpression (resolveOne (factKinds kinds) spanValue literal))
      | not (factOwnersOnly kinds) || hasSelectedOwner value
      , Just chosen <- Map.lookup spanValue (factSelections kinds) ->
          Located spanValue (select spanValue chosen (selectProvider kinds spanValue (walk kinds value)))
      | not (factOwnersOnly kinds) ->
          Located spanValue (selectProvider kinds spanValue (walk kinds value))
    _ -> case eqT :: Maybe (a :~: TypeSyntax) of
      Just Refl
        | not (factOwnersOnly kinds)
        , Just selected <- Map.lookup spanValue (factProviders kinds)
        , NamedType _ arguments <- value ->
            typeSyntax spanValue (NominalType (providerIdentity selected) []) `withArguments` walk kinds arguments
      _ -> case eqT :: Maybe (a :~: Pattern) of
        Just Refl
          | not (factOwnersOnly kinds)
          , Just (VariantOwner owner label _) <- Map.lookup spanValue (factOwners kinds)
          , RecordPattern (Just _) fields rest <- value ->
              Located spanValue (RecordPattern (Just (ModuleName ("::sum::" :| [nominalKey owner, label])))
                (walk kinds fields) rest)
          | not (factOwnersOnly kinds)
          , Just (ConcreteOwner owner) <- Map.lookup spanValue (factOwners kinds)
          , ConstructorPattern (ModuleName path) arguments <- value ->
              Located spanValue (ConstructorPattern
                (ModuleName ((nominalKey owner <> "." <> NonEmpty.last path) :| []))
                (walk kinds arguments))
          | not (factOwnersOnly kinds)
          , Just (ConcreteOwner owner) <- Map.lookup spanValue (factOwners kinds)
          , RecordPattern (Just _) fields rest <- value ->
              Located spanValue (RecordPattern (Just (ModuleName (nominalKey owner :| [])))
                (walk kinds fields) rest)
        _ -> Located spanValue (walk kinds value)
   where
    withArguments (Located at (NamedType path _)) arguments = Located at (NamedType path arguments)
    withArguments other _ = other

moved :: Span -> Expression -> Located Expression
moved at value = Located at (UnaryExpression moveOperator (Located at value))

{-| Resolved member symbols cannot be spelled by a source identifier. -}
selectProvider :: Facts -> Span -> Expression -> Expression
selectProvider facts at value
  | not (factOwnersOnly facts)
  , Just (VariantOwner owner label _) <- Map.lookup at (factOwners facts)
  , constructorReference value =
      RecordExpression (ModuleName ("::constructor::" :| [nominalKey owner, label])) []
  | not (factOwnersOnly facts)
  , Just (TraitMethodOwner owner) <- Map.lookup at (factOwners facts)
  , Just member <- methodName value =
      NameExpression ("::trait-method::" :| [nominalKey owner, member])
  | otherwise = selectMember value
 where
  methodName (NameExpression path) = Just (NonEmpty.last path)
  methodName (MemberExpression _ member) = Just (locatedValue member)
  methodName _ = Nothing
  constructorReference NameExpression{} = True
  constructorReference MemberExpression{} = True
  constructorReference _ = False
  selectMember expression = case expression of
    MemberExpression target (Located memberAt member)
      | not (factOwnersOnly facts), Just (ConcreteOwner owner) <- Map.lookup at (factOwners facts) ->
          MemberExpression (Located (locatedSpan target) (NameExpression (nominalKey owner :| [])))
            (Located memberAt member)
      | not (factOwnersOnly facts), Just selected <- Map.lookup at (factProviders facts) ->
          MemberExpression target (Located memberAt ("::" <> nominalKey (providerIdentity selected) <> "::" <> member))
    _ -> value

{-| Indexing or assignment through `[]` on a type implementing `Std.Index`, as
    the call it stands for. -}
subscriptCall :: Facts -> Span -> Expression -> Maybe Expression
subscriptCall facts spanValue value = case value of
  IndexExpression target index -> do
    shape <- shapeAt spanValue
    pure (call "#index" [recurse target, keyOf shape [index]])
  MultiIndexExpression target indices -> do
    shape <- shapeAt spanValue
    pure (call "#index" [recurse target, keyOf shape indices])
  BinaryExpression (Located leftSpan left) "=" item -> do
    shape <- shapeAt leftSpan
    (target, key) <- case (shape, left) of
      (_, IndexExpression target index) -> Just (target, keyOf shape [index])
      (_, MultiIndexExpression target indices) -> Just (target, keyOf shape indices)
      _ -> Nothing
    pure (call "#setIndex"
      [Located (locatedSpan target) (UnaryExpression "&mut" (recurse target)), key, recurse item])
  _ -> Nothing
 where
  shapeAt at = Map.lookup at (factSubscripts facts)
  recurse = walk facts
  call name arguments = CallExpression (Located spanValue (NameExpression (name :| []))) arguments
  keyOf shape indices = case (shape, indices) of
    (SubscriptSingle, [index]) -> recurse index
    (SubscriptArray, _) -> Located (keySpan indices) (ArrayExpression (map recurse indices))
    _ -> Located (keySpan indices) (TupleExpression (map recurse indices))
  keySpan indices = case indices of
    first : _ -> foldr (\(Located at _) merged -> maybe merged id (mergeSpans at merged)) (locatedSpan first) indices
    [] -> spanValue

instance Walk a => Walk (Maybe a) where
  walk kinds = fmap (walk kinds)

instance Walk a => Walk [a] where
  walk kinds = fmap (walk kinds)

instance Walk a => Walk (NonEmpty a) where
  walk kinds = fmap (walk kinds)

instance Walk Text where
  walk _ value = value

instance Walk Bool where
  walk _ value = value

instance Walk Char where
  walk _ value = value

instance Walk Int where
  walk _ value = value

instance Walk Integer where
  walk _ value = value

instance Walk Span where
  walk _ value = value

instance Walk IntegerKind where
  walk _ value = value

instance Walk ModuleName where
  walk _ value = value

instance Walk Literal where
  walk _ value = value

instance Walk Module
instance Walk Import
instance Walk Visibility
instance Walk Capability
instance Walk BindingKind
instance Walk Declaration
instance Walk Function
instance Walk TypeParam
instance Walk Constraint
instance Walk TypeDeclarationValue
instance Walk TypeDefinition
instance Walk FieldDeclaration
instance Walk Variant
instance Walk VariantPayload
instance Walk Trait
instance Walk Impl where
  walk facts value = projected{implTarget = selectedTarget, implTrait = selectedTrait}
   where
    projected = to (gwalk facts (from value))
    selectedTrait = case Map.lookup (locatedSpan (implTrait value)) (factProviders facts) of
      Just selected | not (factOwnersOnly facts) -> typeSyntax (locatedSpan (implTrait value))
        (NominalType (providerIdentity selected) (providerArguments selected))
      _ -> implTrait projected
    selectedTarget = case Map.lookup (locatedSpan (implTarget value)) (factOwners facts) of
      Just (ImplementationOwner target) | not (factOwnersOnly facts) ->
        typeSyntax (locatedSpan (implTarget value)) target
      _ -> legacyTarget
    legacyTarget = case implTarget projected of
      Located at (NamedType _ arguments)
        | not (factOwnersOnly facts), Just (ConcreteOwner owner) <- Map.lookup (locatedSpan (implTarget value)) (factOwners facts)
        , Located _ (NamedType path _) <- typeSyntax at (NominalType owner []) ->
            Located at (NamedType path arguments)
      other -> other
instance Walk AttributeDeclarationValue
instance Walk AttributeParameter
instance Walk Macro
instance Walk MacroParam
instance Walk MacroKind
instance Walk Attribute
instance Walk DeriveShape
instance Walk Derive
instance Walk DeriveRequest
instance Walk ComptimeFor
instance Walk Parameter
instance Walk TypeSyntax
instance Walk Template
instance Walk TemplateParam
instance Walk TemplateBody
instance Walk TemplateFieldFilter
instance Walk TemplateKeyTarget
instance Walk TemplateMatchArm
instance Walk TemplatePattern
instance Walk TemplateTypeExpr
instance Walk FunctionBody
instance Walk Block
instance Walk Statement
instance Walk Pattern
instance Walk ArrayRest
instance Walk FieldPattern
instance Walk Foreign
instance Walk ForeignFunction
instance Walk ForeignClass
instance Walk ForeignMethod
instance Walk ForeignCallbackGroup
instance Walk ForeignCallbackMember
instance Walk ForeignDelegate
instance Walk ForeignDelegateMethod
instance Walk ForeignLength where
  walk _ value = value
instance Walk ForeignCallbackPassing where
  walk _ value = value
instance Walk ForeignCallback
instance Walk ForeignCallbackParameter
instance Walk ForeignParameter
{-| A field written by its name alone uses the local of that name, and moves
    it when ownership checking says so. -}
instance Walk FieldInit where
  walk facts field = case fieldInitValue field of
    Nothing
      | not (factOwnersOnly facts), Set.member at (factMoves facts) ->
          field{fieldInitValue = Just (moved at (NameExpression (locatedValue (fieldInitName field) :| [])))}
     where
      at = locatedSpan (fieldInitName field)
    _ -> to (gwalk facts (from field))
instance Walk MatchArm
instance Walk Expression
