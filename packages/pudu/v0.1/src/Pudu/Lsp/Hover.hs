{-| @Program.Lsp.Hover — answers what an editor cursor is on -}
module Pudu.Lsp.Hover (hoverAt) where

import Control.Applicative ((<|>))
import Data.Char (isAlphaNum)
import Data.Maybe (fromMaybe)
import qualified Data.Text as Text
import Pudu.Compiler (recoveredSyntax)
import Pudu.Doc (DocEntry (..), DocIndex (..), DocKind (..))
import qualified Data.Map.Strict as Map
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , FieldDeclaration (..)
  , Function (..)
  , Module (..)
  , Parameter (..)
  , Template (..)
  , TemplateParam (..)
  , TemplateTypeExpr (ExtendsBoundExpr)
  , TypeDeclarationValue (..)
  , TypeDefinition (..)
  , TypeParam (..)
  , TypeSyntax (TemplateType)
  , Variant (..)
  , VariantPayload (..)
  )
import Pudu.Lsp.Documents (Analysis (..))
import Pudu.Lsp.Shapes (renderTypeSyntax, renderTypeSyntaxUnfolding, syntheticRecords, unfoldSyntheticInText)
import Pudu.Lsp.Feature
  ( entryForSymbol
  , hoverContents
  , rangeOfOffsets
  , symbolAt
  , wordSpanAt
  )
import Pudu.Lsp.ImportedName (importedEntry, importedNameAt)
import Pudu.Lsp.Json (Json (..))
import Pudu.Lsp.Protocol (rangeJson)
import Pudu.Semantic.Resolve (Resolution (..))
import Pudu.Semantic.Symbol (Reference (..), Symbol (..))
import Pudu.Source (spanEnd, spanStart, unOffset)
import Pudu.Type (Type, narrowestSpanAt, renderType, widestWithin)

{-| The answer for the name under the cursor, and nothing when the cursor is
    not on a name.

    A keyword, an operator, or the space between words is inside some larger
    expression, but that expression is not what the reader pointed at: naming
    it after the word under the cursor would call `for` a `()`. -}
hoverAt :: Analysis -> Int -> Json
hoverAt value offset = case wordSpanAt (analysisText value) offset of
  Nothing -> JsonNull
  Just (word, (start, end)) ->
    fromMaybe JsonNull $
      (hoverEntry Nothing value <$> foreignNameAt value word offset)
        <|> ((\entry -> hoverEntry (Just (docSpan entry)) value entry) <$> declaredAt value word offset)
        -- A name another module exports is described as that module wrote it.
        <|> (hoverEntry Nothing value <$> (importedNameAt value offset >>= importedEntry value))
        <|> (typedHover value word <$> wordType value offset start end)
        <|> expandedTypeHoverAt value word
        <|> (hoverEntry Nothing value <$> resolvedEntry value word offset)
        <|> templateHoverAt value word offset

{-| Show the expanded record fields, sum variants, or inferred alias target when
    hovering over a type declared in the current module (especially types
    produced by compile-time `template`, `extends`, or `infer` expansion). -}
expandedTypeHoverAt :: Analysis -> Text.Text -> Maybe Json
expandedTypeHoverAt value word =
  markdownHover . fenced <$> renderExpandedTypeFor value word

renderExpandedTypeFor :: Analysis -> Text.Text -> Maybe Text.Text
renderExpandedTypeFor value word = case analysisModule value of
  Nothing -> Nothing
  Just parsed ->
    let synth = syntheticRecords parsed
        renderSyn = renderTypeSyntaxUnfolding synth Map.empty
     in case [td | Located _ (TypeDeclaration td) <- moduleDeclarations parsed, locatedValue (typeName td) == word] of
          td : _ -> Just (renderExpandedTypeDecl renderSyn td)
          [] -> Nothing
 where
  renderExpandedTypeDecl renderSyn td =
    "type " <> locatedValue (typeName td) <> " = " <> case locatedValue (typeDefinition td) of
      RecordDefinition fs ->
        "{ "
          <> Text.intercalate ", "
              [ (if fieldMutable f then "mut " else "")
                  <> locatedValue (fieldName f)
                  <> ": "
                  <> renderSyn (fieldType f)
              | Located _ f <- fs
              ]
          <> " }"
      AliasDefinition syn -> renderSyn syn
      SumDefinition vs -> Text.intercalate " | " (map (renderVar renderSyn) vs)
      ExtendedRecordDefinition base fs ->
        "extends " <> renderSyn base <> " { "
          <> Text.intercalate ", " [locatedValue (fieldName f) <> ": " <> renderSyn (fieldType f) | Located _ f <- fs]
          <> " }"
      RefinedDefinition base _ -> renderSyn base <> " where ..."
      InvalidDefinition -> "?"
  renderVar renderSyn (Located _ v) =
    locatedValue (variantName v) <> case variantPayload v of
      UnitPayload -> ""
      TuplePayload ts -> "(" <> Text.intercalate ", " (map renderSyn ts) <> ")"
      RecordPayload fs ->
        " { "
          <> Text.intercalate ", "
              [ locatedValue (fieldName f) <> ": " <> renderSyn (fieldType f)
              | Located _ f <- fs
              ]
          <> " }"

templateHoverAt :: Analysis -> Text.Text -> Int -> Maybe Json
templateHoverAt value word offset =
  importedOrLocalTemplateHover <|> authoredGenericOrTemplateHover <|> builtinTemplateHover
 where
  importedOrLocalTemplateHover =
    let qualKey = qualifiedWordAt (analysisText value) offset
        found =
          (qualKey >>= \k -> Map.lookup k (analysisTemplates value))
            <|> Map.lookup word (analysisTemplates value)
     in case found of
          Just (modText, t, mDoc) ->
            let params = Text.intercalate ", " (map (renderTParam . locatedValue) (templateParams t))
                sig = "template " <> locatedValue (templateName t) <> "[" <> params <> "]"
                docPart = maybe "" (\d -> "\n\n" <> d) mDoc
                originPart = "\n\n*template in `" <> modText <> "`*"
             in Just (markdownHover (fenced sig <> docPart <> originPart))
          Nothing -> Nothing
  rawDecls = maybe [] moduleDeclarations (snd (recoveredSyntax (analysisSource value)))
  authoredGenericOrTemplateHover =
    case [t | Located _ (TemplateDeclaration t) <- rawDecls, locatedValue (templateName t) == word] of
      t : _ ->
        let params = Text.intercalate ", " (map (renderTParam . locatedValue) (templateParams t))
            sig = "template " <> word <> "[" <> params <> "]"
         in Just (markdownHover (fenced sig <> "\n\nCompile-time type template."))
      [] ->
        case [fn | Located _ (FunctionDeclaration fn) <- rawDecls, locatedValue (functionName fn) == word, hasExt (functionTypeParams fn)] of
          fn : _ ->
            let tps = Text.intercalate ", " (map (renderGenParam . locatedValue) (functionTypeParams fn))
                ps = Text.intercalate ", "
                  [ locatedValue (parameterName p) <> maybe "" (\ty -> ": " <> renderTypeSyntax Map.empty ty) (parameterType p)
                  | Located _ p <- functionParameters fn
                  ]
                ret = maybe "" (\r -> " -> " <> renderTypeSyntax Map.empty r) (functionReturn fn)
                sig = "fn " <> word <> "[" <> tps <> "](" <> ps <> ")" <> ret
             in Just (markdownHover (fenced sig <> "\n\nStructurally constrained generic function."))
          [] ->
            case [td | Located _ (TypeDeclaration td) <- rawDecls, locatedValue (typeName td) == word, hasExt (typeTypeParams td)] of
              td : _ ->
                let tps = Text.intercalate ", " (map (renderGenParam . locatedValue) (typeTypeParams td))
                    sig = "type " <> word <> "[" <> tps <> "]"
                 in Just (markdownHover (fenced sig <> "\n\nStructurally constrained generic type."))
              [] -> Nothing
  hasExt = any (\(Located _ tp) -> any isExtBound (typeParamBounds tp))
  isExtBound (Located _ (TemplateType (ExtendsBoundExpr _))) = True
  isExtBound _ = False
  renderTParam p =
    locatedValue (templateParamName p)
      <> maybe "" (\b -> " extends " <> renderTypeSyntax Map.empty b) (templateParamExtends p)
      <> maybe "" (\d -> " = " <> renderTypeSyntax Map.empty d) (templateParamDefault p)
  renderGenParam tp =
    locatedValue (typeParamName tp)
      <> case typeParamBounds tp of
        [] -> ""
        bs -> " " <> Text.intercalate " + " (map (renderTypeSyntax Map.empty) bs)
  builtinTemplateHover = case lookup word builtinTemplateDocs of
    Just (sig, desc) -> Just (markdownHover (fenced sig <> "\n\n" <> desc))
    Nothing -> Nothing

markdownHover :: Text.Text -> Json
markdownHover body =
  JsonObject
    [ ( "contents"
      , JsonObject
          [ ("kind", JsonText "markdown")
          , ("value", JsonText body)
          ]
      )
    ]

builtinTemplateDocs :: [(Text.Text, (Text.Text, Text.Text))]
builtinTemplateDocs =
  [ ("Partial", ("template Partial[T]", "Makes every field of a record or sum variant payload `Option[...]` (idempotent)."))
  , ("WrapOption", ("template WrapOption[T]", "Wraps `T` in `Option[T]` if it is not already an `Option`."))
  , ("DeepOptional", ("template DeepOptional[T]", "Recursively makes all nested record fields optional (cycle-safe)."))
  , ("DeepRequired", ("template DeepRequired[T]", "Recursively unwraps `Option[...]` on all nested record fields."))
  , ("MakeOptional", ("template MakeOptional[T, #{keys}]", "Makes only the listed fields of record `T` optional (`Option[...]`)."))
  , ("MakeRequired", ("template MakeRequired[T, #{keys}]", "Unwraps `Option[...]` on only the listed fields of record `T`."))
  , ("Readonly", ("template Readonly[T]", "Strips `mut` from all fields of record `T` (idempotent)."))
  , ("Mutable", ("template Mutable[T]", "Marks all fields of record `T` as `mut` (idempotent)."))
  , ("DeepReadonly", ("template DeepReadonly[T]", "Recursively strips `mut` across `T` and all nested records (idempotent)."))
  , ("DeepMutable", ("template DeepMutable[T]", "Recursively marks fields as `mut` across `T` and all nested records (idempotent)."))
  , ("SetReadonly", ("template SetReadonly[T, #{keys}]", "Strips `mut` from only the listed fields of record `T` (typo-checked)."))
  , ("SetMutable", ("template SetMutable[T, #{keys}]", "Marks only the listed fields of record `T` as `mut` (typo-checked)."))
  , ("FieldOf", ("template FieldOf[T, #{field}]", "Extracts the type of `field` from record `T` (typo-checked)."))
  , ("Merge", ("template Merge[A, B]", "Collision-free intersection / merge of records `A` and `B` (same as `A & B`)."))
  , ("OmitNever", ("template OmitNever[T]", "Removes all fields of record `T` whose type is `Never`."))
  , ("DeepOmit", ("template DeepOmit[T, #{keys}]", "Recursively removes all fields matching `#{keys}` from record `T` and nested records."))
  , ("DeepPick", ("template DeepPick[T, #{keys}]", "Recursively retains only fields matching `#{keys}` across record `T` and nested records."))
  , ("ReturnType", ("template ReturnType[F]", "Extracts the return type of a function type (`async fn` yields `Task[R]`)."))
  , ("Params", ("template Params[F]", "Extracts the parameter tuple type of a function type."))
  , ("SyncFn", ("template SyncFn[F]", "Converts an `async fn` type into its synchronous `fn` counterpart."))
  , ("AsyncFn", ("template AsyncFn[F]", "Converts a synchronous `fn` type into its `async fn` counterpart."))
  , ("PureFn", ("template PureFn[F]", "Strips `unsafe(...)` capabilities from a function type."))
  , ("RouteParams", ("template RouteParams[Pattern]", "Extracts `:param` segments from a compile-time URL pattern string literal into a flat `{ param: Str, ... }` record."))
  , ("PrefixKeys", ("template PrefixKeys[T, Prefix]", "Prepends string literal `Prefix` to every field name of record `T` (collision-checked)."))
  , ("SuffixKeys", ("template SuffixKeys[T, Suffix]", "Appends string literal `Suffix` to every field name of record `T` (collision-checked)."))
  , ("SnakeKeys", ("template SnakeKeys[T]", "Converts every camelCase field name of record `T` to snake_case (collision-checked)."))
  , ("CamelKeys", ("template CamelKeys[T]", "Converts every snake_case field name of record `T` to camelCase (collision-checked)."))
  , ("QueryParams", ("template QueryParams[Spec]", "Extracts comma-separated query parameter names into `{ param: Option[Str], ... }`."))
  , ("TupleConcat", ("template TupleConcat[A, B]", "Concatenates arbitrary-length tuples `A` and `B`."))
  , ("TuplePush", ("template TuplePush[T, X]", "Appends element `X` onto arbitrary-length tuple `T`."))
  , ("TupleUnshift", ("template TupleUnshift[X, T]", "Prepends element `X` onto arbitrary-length tuple `T`."))
  , ("TupleReverse", ("template TupleReverse[T]", "Reverses an arbitrary-length tuple `T`."))
  , ("TupleHead", ("template TupleHead[T]", "Extracts the first element type of arbitrary-length tuple `T`."))
  , ("TupleTail", ("template TupleTail[T]", "Drops the first element of arbitrary-length tuple `T`."))
  , ("TupleInit", ("template TupleInit[T]", "Drops the last element of arbitrary-length tuple `T`."))
  , ("TupleLast", ("template TupleLast[T]", "Extracts the last element type of arbitrary-length tuple `T`."))
  , ("TupleZip", ("template TupleZip[A, B]", "Zips two arbitrary-length tuples pairwise into `((A0, B0), ...)`."))
  , ("Packed", ("template Packed[T]", "Reorders record fields by descending natural C11 alignment to minimize struct padding."))
  , ("VariantPayload", ("template VariantPayload[S, #{Variant}]", "Extracts the payload type of `Variant` from sum type `S` (typo-checked)."))
  ]

foreignNameAt :: Analysis -> Text.Text -> Int -> Maybe DocEntry
foreignNameAt value word offset = do
  entry <- resolvedEntry value word offset
  case docKind entry of
    DocForeign _ -> Just entry
    _ -> Nothing

{-| The documented declaration the name under the cursor resolves to. A use
    whose span is wider than the name — a record literal around a field label —
    does not answer for the words inside it. -}
resolvedEntry :: Analysis -> Text.Text -> Int -> Maybe DocEntry
resolvedEntry value word offset = do
  resolution <- analysisResolution value
  symbol <- symbolAt resolution offset
  if symbolName symbol == word then Just () else Nothing
  entryForSymbol (analysisFileIndex value) symbol

{-| The documented declaration whose own name the cursor is on. -}
declaredAt :: Analysis -> Text.Text -> Int -> Maybe DocEntry
declaredAt value word offset =
  case [entry | entry <- indexEntries (analysisFileIndex value), docName entry == word, onName entry] of
    entry : _ -> Just entry
    [] -> Nothing
 where
  onName entry =
    let (start, end) = docSpan entry
        header = Text.takeWhile (/= '\n') (Text.drop start (Text.take end (analysisText value)))
        column = offset - start
     in case nameColumn word header of
          Just at -> at <= column && column <= at + Text.length word
          Nothing -> False

{-| Where a name first stands as a whole word in a line. -}
nameColumn :: Text.Text -> Text.Text -> Maybe Int
nameColumn word line =
  case [Text.length before | (before, after) <- Text.breakOnAll word line, standsAlone before (Text.drop (Text.length word) after)] of
    at : _ -> Just at
    [] -> Nothing
 where
  standsAlone before after =
    maybe True (not . nameScalar . snd) (Text.unsnoc before)
      && maybe True (not . nameScalar . fst) (Text.uncons after)
  nameScalar scalar = isAlphaNum scalar || scalar == '_'

{-| The type of the name under the cursor.

    The name itself may be an expression; otherwise the smallest expression
    ending with it — `Io.writeLine` for `writeLine` — is what it names. A
    binding that is never an expression where it is introduced has the type
    recorded where it is used. -}
wordType :: Analysis -> Int -> Int -> Int -> Maybe Type
wordType value offset start end = do
  info <- analysisTypes value
  widestWithin start end info
    <|> endingHere info
    <|> bindingType info
 where
  endingHere info = case narrowestSpanAt offset info of
    Just ((_, to), found) | to == end -> Just found
    _ -> Nothing
  bindingType info = do
    resolution <- analysisResolution value
    symbol <- symbolAt resolution offset
    definition <- symbolSpan symbol
    if unOffset (spanStart definition) <= offset && offset <= unOffset (spanEnd definition)
      then
        case [ found
             | reference <- resolutionReferences resolution
             , referenceSymbol reference == symbolId symbol
             , let spanValue = referenceSpan reference
             , Just found <- [widestWithin (unOffset (spanStart spanValue)) (unOffset (spanEnd spanValue)) info]
             ] of
          found : _ -> Just found
          [] -> Nothing
      else Nothing

typedHover :: Analysis -> Text.Text -> Type -> Json
typedHover value word typeValue =
  let synth = maybe Map.empty syntheticRecords (analysisModule value)
      rendered = unfoldSyntheticInText synth (renderType typeValue)
   in JsonObject
        [ ( "contents"
          , JsonObject
              [ ("kind", JsonText "markdown")
              , ("value", JsonText (fenced (word <> " : " <> rendered)))
              ]
          )
        ]

hoverEntry :: Maybe (Int, Int) -> Analysis -> DocEntry -> Json
hoverEntry selected value entry =
  let synth = maybe Map.empty syntheticRecords (analysisModule value)
      baseRendered = unfoldSyntheticInText synth (hoverContents entry)
      rendered = case docKind entry of
        DocType ->
          case renderExpandedTypeFor value (docName entry) of
            Just expandedSig ->
              let bareHeader = fenced (docName entry)
               in case Text.stripPrefix bareHeader baseRendered of
                    Just rest -> fenced expandedSig <> rest
                    Nothing -> baseRendered
            Nothing -> baseRendered
        _ -> baseRendered
   in JsonObject
        ( [ ( "contents"
            , JsonObject [("kind", JsonText "markdown"), ("value", JsonText rendered)]
            )
          ]
            <> case selected of
              Nothing -> []
              Just (start, end) ->
                [("range", rangeJson (rangeOfOffsets (analysisText value) start end))]
        )

fenced :: Text.Text -> Text.Text
fenced body = "```pudu\n" <> body <> "\n```"

{-| If the word at `offset` is immediately preceded by `Alias.`, return
    `Just "Alias.word"` so qualified template hovers like `WebTypes.RouteRequest`
    resolve to the right imported module even when two aliases share a name. -}
qualifiedWordAt :: Text.Text -> Int -> Maybe Text.Text
qualifiedWordAt content offset = do
  (word, (start, _)) <- wordSpanAt content offset
  if start >= 2 && Text.index content (start - 1) == '.'
    then do
      (qual, _) <- wordSpanAt content (start - 2)
      pure (qual <> "." <> word)
    else Nothing
