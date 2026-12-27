{-| @Doc.Kind.Module — the forms a documented declaration takes, and what each is to a tool -}
module Pudu.Doc.Kind
  ( DocKind (..)
  , DeriveDoc (..)
  , HeaderDoc (..)
  , KindForm (..)
  , KindFacts (..)
  , KindSpace (..)
  , kindForm
  , kindFacts
  , formFacts
  , kindLabel
  , kindOwner
  , kindHeader
  , headerOnly
  , deriveShapeLabel
  ) where

import Data.Text (Text)
import Pudu.Frontend.Syntax.Tree (DeriveShape (..))

{-| @Doc.Kind — what a documented name is.

    The kind is what a reader filters on and what an editor draws an icon for,
    so it names the declaration form rather than the internal representation. -}
data DocKind
  = DocFunction
  | DocTraitMethod !Text
  | DocMethod !Text
  | DocConstant
  | DocType
  | DocTrait
  | DocMacro
  | DocDerive !DeriveDoc
  {-| A function of a library written elsewhere, and the library it is in.

      Kept apart from an ordinary function because its type was asserted by
      whoever wrote the declaration and proved by nothing. -}
  | DocForeign !Text
  {-| An attribute a module declares, with its header as written. It names
      no value, so it is documented and outlined but never offered where a
      value or type is completed. -}
  | DocAttribute !HeaderDoc
  {-| A compile-time type template. Expansion removes it before checking, so it
      is described by its header and never by a scheme. -}
  | DocTemplate !HeaderDoc
  {-| A function or a type whose parameter is bounded by a shape. Each use
      becomes a copy for its types, so no scheme describes the declaration. -}
  | DocShapedFunction !HeaderDoc
  | DocShapedType !HeaderDoc
  deriving stock (Eq, Ord, Show)

{-| @Doc.Derive — declaration metadata, independent of callable schemes. -}
data DeriveDoc = DeriveDoc
  { docDeriveTrait :: !Text
  , docDeriveParameter :: !Text
  , docDeriveShape :: !DeriveShape
  , docDeriveExported :: !Bool
  }
  deriving stock (Eq, Ord, Show)

{-| @Doc.Header — a declaration no scheme describes: its header, and whether a
    module exports it. Such a name binds no symbol, so its export is read here. -}
data HeaderDoc = HeaderDoc
  { headerText :: !Text
  , headerExported :: !Bool
  }
  deriving stock (Eq, Ord, Show)

{-| @Doc.KindForm — a kind without what it carries, so every form can be
    listed. The order is the one a module listing presents its sections in. -}
data KindForm
  = ConstantForm
  | TypeForm
  | TemplateForm
  | TraitForm
  | DeriveForm
  | FunctionForm
  | TraitMethodForm
  | MethodForm
  | MacroForm
  | ForeignForm
  | AttributeForm
  deriving stock (Bounded, Enum, Eq, Ord, Show)

{-| @Doc.KindSpace — the namespace an importer finds the name in. -}
data KindSpace = InTypes | InValues
  deriving stock (Eq, Show)

{-| @Doc.KindFacts — everything a tool asks about a form.

    The numbers are the editor protocol's: `factSymbol` for outlines,
    `factCompletion` for completion lists, `factToken` and `factModifier` for
    semantic colours. -}
data KindFacts = KindFacts
  { factLabel :: !Text
  , factNoun :: !Text
  , factSection :: !Text
  , factSpace :: !KindSpace
  , factCallable :: !Bool
  {-| Belongs to another declaration, so its bare name reaches nothing. -}
  , factMember :: !Bool
  {-| Offered where a name is completed. -}
  , factOffered :: !Bool
  , factSymbol :: !Int
  , factCompletion :: !Int
  , factToken :: !Int
  , factModifier :: !Int
  }
  deriving stock (Eq, Show)

kindForm :: DocKind -> KindForm
kindForm kind = case kind of
  DocFunction -> FunctionForm
  DocTraitMethod _ -> TraitMethodForm
  DocMethod _ -> MethodForm
  DocConstant -> ConstantForm
  DocType -> TypeForm
  DocTrait -> TraitForm
  DocMacro -> MacroForm
  DocDerive _ -> DeriveForm
  DocForeign _ -> ForeignForm
  DocAttribute _ -> AttributeForm
  DocTemplate _ -> TemplateForm
  DocShapedFunction _ -> FunctionForm
  DocShapedType _ -> TypeForm

kindFacts :: DocKind -> KindFacts
kindFacts = formFacts . kindForm

{-| The one record of each form. -}
formFacts :: KindForm -> KindFacts
formFacts form = case form of
  FunctionForm -> KindFacts "fn" "function" "Functions" InValues True False True 12 3 2 0
  TraitMethodForm -> KindFacts "fn" "method" "Functions" InValues True True True 6 2 3 0
  MethodForm -> KindFacts "fn" "method" "Functions" InValues True True True 6 2 3 0
  ConstantForm -> KindFacts "const" "constant" "Constants" InValues False False True 14 21 4 4
  TypeForm -> KindFacts "type" "type" "Types" InTypes False False True 23 22 0 0
  TraitForm -> KindFacts "trait" "trait" "Traits" InTypes False False True 11 8 1 0
  MacroForm -> KindFacts "macro" "macro" "Macros" InValues True False True 12 3 2 0
  DeriveForm -> KindFacts "derive" "derive strategy" "Derives" InValues False True False 11 8 1 0
  ForeignForm -> KindFacts "foreign" "foreign function" "Foreign" InValues True False True 12 3 2 0
  AttributeForm -> KindFacts "attribute" "attribute" "Attributes" InValues False False False 7 10 4 0
  TemplateForm -> KindFacts "template" "template" "Templates" InTypes False False True 23 22 0 0

{-| The declaration a member belongs to. -}
kindOwner :: DocKind -> Maybe Text
kindOwner kind = case kind of
  DocTraitMethod holder -> Just ("trait " <> holder)
  DocMethod holder -> Just holder
  _ -> Nothing

kindLabel :: DocKind -> Text
kindLabel kind =
  factLabel (kindFacts kind) <> maybe "" (\holder -> " (" <> holder <> ")") (kindOwner kind)

{-| How a kind that no scheme describes is written: its declaration's header. -}
kindHeader :: DocKind -> Maybe Text
kindHeader kind = case kind of
  DocDerive metadata -> Just (deriveSignature metadata)
  _ -> headerText <$> headerOnly kind

{-| The description of a name that binds no symbol, for a kind that has one. -}
headerOnly :: DocKind -> Maybe HeaderDoc
headerOnly kind = case kind of
  DocAttribute held -> Just held
  DocTemplate held -> Just held
  DocShapedFunction held -> Just held
  DocShapedType held -> Just held
  _ -> Nothing

deriveShapeLabel :: DeriveShape -> Text
deriveShapeLabel shape = case shape of
  RecordShape -> "Record"
  SumShape -> "Sum"

deriveSignature :: DeriveDoc -> Text
deriveSignature metadata =
  "derive " <> docDeriveTrait metadata <> " for " <> docDeriveParameter metadata
    <> ": " <> deriveShapeLabel (docDeriveShape metadata)
