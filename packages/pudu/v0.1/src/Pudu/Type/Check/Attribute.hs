{-| @Type.Check.Attribute — declared attributes and per-kind admission

    E3104 unknown attribute, E3105 argument kinds, E1064 placement. Types,
    fields and variants admit any declared attribute; every other kind and
    the module header admit only `Std.Lifecycle` attributes. -}
module Pudu.Type.Check.Attribute
  ( checkAttributes
  , checkAttributeRead
  ) where

import Control.Monad (when)
import Data.List (minimumBy)
import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, isJust)
import qualified Data.Set as Set
import Data.Ord (comparing)
import Data.Text (Text)
import qualified Data.Text as Text
import Data.List.NonEmpty (NonEmpty (..))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Frontend.Syntax.Tree
  ( Attribute (..)
  , AttributeParameter (..)
  , Declaration (..)
  , Expression (..)
  , FieldDeclaration (..)
  , Foreign (..)
  , Function (..)
  , Impl (..)
  , Macro (..)
  , Trait (..)
  , Literal (..)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , Variant (..)
  , VariantPayload (..)
  )
import Pudu.IntegerLiteral (fitsIntegerType, targetPointerWidth)
import Pudu.Lifecycle.Constants (attributeNotAdmitted, lifecycleModule)
import Pudu.Source (Span)
import Pudu.Type.Env (Checker, DeclaredTypes (..), inDeriveChecking, lookupRecordedExpression, report)
import Pudu.Type.FieldLiteral (Reading (..), readFieldLiteral)
import Pudu.Type.Formation (formBoundType)
import Pudu.Type.Unify (zonk)
import Pudu.Type.Value (NominalId (..), Type (..), canonicalNominal, renderType)

{-| Checks attributes on the module header, declarations, members, fields and
    variants. `derived` gives the modules whose traits each type derives. -}
checkAttributes :: DeclaredTypes -> Map.Map NominalId (Set.Set ModuleName) -> [Located Attribute] -> [Located Declaration] -> Checker ()
checkAttributes declared derived header declarations = do
  mapM_ (lifecycleOnly declared) header
  mapM_ declaration declarations
 where
  declaration (Located _ value) = case value of
    TypeDeclaration typeValue -> do
      let rigid = [(locatedValue (typeParamName parameter), 0) | Located _ parameter <- typeTypeParams typeValue]
          readers = readersOf (locatedValue (typeName typeValue))
      mapM_ (written declared readers Nothing) (typeAttributes typeValue)
      case locatedValue (typeDefinition typeValue) of
        RecordDefinition fields -> mapM_ (field readers rigid) fields
        SumDefinition variants -> mapM_ (variant readers rigid) variants
        _ -> pure ()
    FunctionDeclaration function -> functionAttributesOf function
    TraitDeclaration trait -> do
      mapM_ (lifecycleOnly declared) (traitAttributes trait)
      mapM_ (functionAttributesOf . locatedValue) (traitMembers trait)
    ImplDeclaration impl -> do
      mapM_ (lifecycleOnly declared) (implAttributes impl)
      mapM_ (functionAttributesOf . locatedValue) (implFunctions impl)
    MacroDeclaration macro -> mapM_ (lifecycleOnly declared) (macroAttributes macro)
    ForeignDeclaration library -> mapM_ (lifecycleOnly declared) (foreignAttributes library)
    BindingDeclaration _ _ _ _ _ attributes -> mapM_ (lifecycleOnly declared) attributes
    _ -> pure ()
  functionAttributesOf function = mapM_ (lifecycleOnly declared) (functionAttributes function)
  field readers rigid (Located _ value) =
    mapM_ (written declared readers (Just (formBoundType declared rigid (fieldType value)))) (fieldAttributes value)
  variant readers rigid (Located _ value) = do
    mapM_ (written declared readers Nothing) (variantAttributes value)
    case variantPayload value of
      RecordPayload fields -> mapM_ (field readers rigid) fields
      _ -> pure ()
  readersOf name = fromMaybe Set.empty (Map.lookup name (declaredNames declared) >>= (`Map.lookup` derived))

{-| Checks a derive's read of an attribute on a field or variant: the name must
    be a declared attribute, and a read of its argument must suit the kind it
    declares. The derive is refused here whether or not a type uses it. -}
checkAttributeRead :: DeclaredTypes -> Located Expression -> [Located Expression] -> Checker ()
checkAttributeRead declared (Located _ callee) arguments = do
  deriving' <- inDeriveChecking
  case (callee, arguments) of
    (MemberExpression target (Located _ member), Located at (LiteralExpression (StringValue name)) : _)
      | deriving', Just reads' <- lookup member readers -> do
          recorded <- lookupRecordedExpression (locatedSpan target)
          reflected <- maybe (pure False) (fmap isReflected . zonk) recorded
          when reflected $ case Map.lookup name (declaredAttributes declared) of
            Nothing -> unknown declared at name
            Just declaring -> anyOf =<< mapM (\kinds -> reads' at name kinds (drop 1 arguments))
              (inScope declared name declaring)
    _ -> pure ()
 where
  readers =
    [ ("has", \_ _ _ _ -> pure [])
    , ("attributeOr", argumentRead)
    , ("uniqueName", \at name kinds _ -> single at name kinds (const (pure [])))
    , ("literal", \at name kinds _ -> single at name kinds $ \kind ->
        pure [misread at name kind "a value of the field's type" | kind /= FieldParameter])
    ]
  argumentRead at name kinds rest = single at name kinds $ \kind -> case rest of
    [fallback] -> do
      recorded <- lookupRecordedExpression (locatedSpan fallback)
      held <- maybe (pure ErrorType) zonk recorded
      pure
        [ misread (locatedSpan fallback) name kind (spoken held)
        | not (suits kind held && maybe True (reading kind) (literalOf fallback))
        ]
    _ -> pure []
  -- A number's type may still be open, while its literal already tells.
  literalOf (Located _ value) = case value of
    LiteralExpression literal -> Just literal
    UnaryExpression "-" held -> literalOf held
    _ -> Nothing
  spoken held = case held of
    VariableType _ -> "a number"
    _ -> renderType held
  reading kind literal = case literal of
    StringValue _ -> True
    _ -> kind /= FieldParameter && fits kind literal
  single at name kinds next = case kinds of
    [kind] -> next kind
    _ -> pure
      [ report "E3105" at ("@" <> name <> " takes " <> counted (length kinds) <> ", and this reads one")
          (Just (if null kinds then "ask whether it is written with has(\"" <> name <> "\")"
            else "declare the attribute with one argument"))
      ]
  misread at name kind wanted =
    report "E3105" at ("@" <> name <> " is declared " <> kindName kind <> " and read here as " <> wanted)
      (Just "read it as the kind it is declared with, or as Str for its written form")
  isReflected found = case found of
    NominalType owner _ -> owner `elem` [meta "Field", meta "Variant"]
    _ -> False

{-| Judges one use against every declaration in reach. It is accepted when one
    of them accepts it; otherwise what the first found wrong is reported. -}
anyOf :: [[Checker ()]] -> Checker ()
anyOf judged = case judged of
  first : _ | not (any null judged) -> sequence_ first
  _ -> pure ()

{-| What an attribute name may stand for in this module: its own declaration,
    or any other in reach. -}
inScope :: DeclaredTypes -> Text -> Map.Map ModuleName [AttributeParameter] -> [[AttributeParameter]]
inScope declared name declaring =
  maybe (Map.elems declaring) pure (Map.lookup name (declaredOwnAttributes declared))

{-| One written attribute: declared, and its arguments of the declared kinds. A
    `Field` argument is read against the type of the field it annotates.

    A derive reads an attribute as the module of its trait declares it, so every
    such module must accept the use. When none of them declares the name, one
    declaration in scope accepting it is enough. -}
written :: DeclaredTypes -> Set.Set ModuleName -> Maybe Type -> Located Attribute -> Checker ()
written declared readers annotated located@(Located _ attribute) = do
  let Located nameAt name = attributeName attribute
      arguments = attributeArguments attribute
  case Map.lookup name (declaredAttributes declared) of
    Nothing -> unknown declared nameAt name
    Just declaring -> case Map.elems (Map.restrictKeys declaring readers) of
      [] -> anyOf (map (problems name arguments) (inScope declared name declaring))
      required -> mapM_ sequence_ (take 1 (filter (not . null) (map (problems name arguments) required)))
 where
  Located at _ = located
  problems name arguments kinds
    | length kinds /= length arguments =
        [ report "E3105" at ("@" <> name <> " takes " <> counted (length kinds))
            (Just ("write " <> usage name kinds))
        ]
    | otherwise = concat
        [ argument name kinds kind literalAt literal
        | (kind, Located literalAt literal) <- zip kinds arguments
        ]
  argument name kinds kind literalAt literal
    | kind == FieldParameter, Just held <- annotated =
        [ report "E3105" literalAt ("@" <> name <> " cannot give a field of type " <> renderType held <> " this value")
            (Just ("write a literal of type " <> renderType held))
        | readFieldLiteral held literal == Unfit
        ]
    | otherwise =
        [ report "E3105" literalAt ("@" <> name <> " expects " <> kindName kind <> " here")
            (Just ("write " <> usage name kinds))
        | not (fits kind literal)
        ]

-- E1064 unless the attribute is owned by `Std.Lifecycle`.
lifecycleOnly :: DeclaredTypes -> Located Attribute -> Checker ()
lifecycleOnly declared located@(Located at attribute) = do
  let name = locatedValue (attributeName attribute)
  written declared Set.empty Nothing located
  when (maybe False (Map.notMember lifecycleModule) (Map.lookup name (declaredAttributes declared))) $
    report attributeNotAdmitted at ("@" <> name <> " annotates types, fields and variants only")
      (Just "constants, functions, traits, implementations, macros, foreign libraries and modules take the lifecycle attributes since, unstable, stabilized, deprecated and use_instead")

unknown :: DeclaredTypes -> Span -> Text -> Checker ()
unknown declared at name =
  report "E3104" at ("unknown attribute @" <> name) (Just (suggestion (Map.keys (declaredAttributes declared))))
 where
  suggestion known = case known of
    [] -> "no attribute is declared; declare it with `attribute " <> name <> "`"
    _ -> "did you mean @" <> nearest known <> "? attributes are declared with `attribute name(...)`"
  nearest = minimumBy (comparing (distance name))

-- Whether an argument of a kind can stand where a fallback of a type does. Text
-- reads the written form of any kind; a type not settled yet is not judged, and a
-- fallback that never answers stands for any kind.
suits :: AttributeParameter -> Type -> Bool
suits kind held = case held of
  NominalType (NominalId Nothing name) []
    | name == "Str" -> True
    | otherwise -> case kind of
        IntegerParameter -> isJust (fitsIntegerType targetPointerWidth name 0) || name `elem` ["Float64", "Float32"]
        NumberParameter -> name `elem` ["Float64", "Float32"]
        DecimalParameter -> name == "Decimal"
        BoolParameter -> name == "Bool"
        CharParameter -> name == "Char"
        TextParameter -> False
        FieldParameter -> False
  VariableType _ -> True
  NeverType -> True
  ErrorType -> True
  _ -> False

-- Whether a literal is of an argument kind. A number takes an integer too.
fits :: AttributeParameter -> Literal -> Bool
fits kind literal = case (kind, literal) of
  (TextParameter, StringValue {}) -> True
  (IntegerParameter, IntegerValue {}) -> True
  (NumberParameter, FloatValue {}) -> True
  (NumberParameter, IntegerValue {}) -> True
  (DecimalParameter, DecimalValue {}) -> True
  (BoolParameter, BoolValue {}) -> True
  (CharParameter, CharValue {}) -> True
  (FieldParameter, _) -> True
  _ -> False

kindName :: AttributeParameter -> Text
kindName kind = case kind of
  TextParameter -> "Str"
  IntegerParameter -> "Int"
  NumberParameter -> "Float"
  DecimalParameter -> "Decimal"
  BoolParameter -> "Bool"
  CharParameter -> "Char"
  FieldParameter -> "Field"

usage :: Text -> [AttributeParameter] -> Text
usage name kinds = case kinds of
  [] -> "@" <> name
  _ -> "@" <> name <> "(" <> Text.intercalate ", " (map kindName kinds) <> ")"

counted :: Int -> Text
counted count = case count of
  0 -> "no arguments"
  1 -> "one argument"
  _ -> Text.pack (show count) <> " arguments"

-- The number of single-character edits between two names.
distance :: Text -> Text -> Int
distance left right = last (foldl step [0 .. Text.length left] (Text.unpack right))
 where
  step previous@(first : _) character =
    scanl compute (first + 1) (zip3 (Text.unpack left) previous (drop 1 previous))
   where
    compute leftward (letter, diagonal, above) =
      minimum [leftward + 1, above + 1, diagonal + if letter == character then 0 else 1]
  step [] _ = []

meta :: Text -> NominalId
meta = canonicalNominal (ModuleName ("Std" :| ["Meta"]))
