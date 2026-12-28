{-| @Type.Parser.Module — parses unresolved type syntax -}
module Pudu.Frontend.Parser.Type
  ( parseTypeList
  , parseTypeSyntax
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import Data.Maybe (mapMaybe)
import Data.Text (Text)
import Pudu.Frontend.Parser.Name (expectUpperIdentifier, expectValueIdentifier, parseModuleName)
import Pudu.Frontend.Parser.State
  ( Parser
  , advanceToken
  , budgetExhausted
  , emitParseError
  , expectIdentifier
  , expectKeyword
  , expectSymbol
  , isSymbol
  , matchKeyword
  , matchSymbol
  , peekKind
  , peekToken
  , withRecursionBudget
  )
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName (..), moduleNameText)
import Pudu.Frontend.Syntax.Tree
  ( FieldDeclaration (..)
  , TemplateFieldFilter (..)
  , TemplateKeyTarget (..)
  , TemplateTypeExpr (..)
  , TypeSyntax (..)
  )
import Pudu.Frontend.Token
  ( Keyword (KwDynamic, KwAsync, KwFn, KwFor, KwIn, KwMut, KwUnsafe)
  , Token (tokenKind, tokenSpan)
  , TokenKind (..)
  )
import Pudu.Frontend.Parser.Capability (parseCapabilities)
import Pudu.Source (Span, mergeSpans)

parseTypeSyntax :: Parser (Located TypeSyntax)
parseTypeSyntax = do
  bounded <- withRecursionBudget parseTypeSyntaxBody
  case bounded of
    Just syntax -> pure syntax
    Nothing -> invalidAtCurrent False False

parseTypeSyntaxBody :: Parser (Located TypeSyntax)
parseTypeSyntaxBody = do
  base <- parseTypeBase
  withSuffix <- parseTypeAlgebraSuffix base
  parseConditionalTail withSuffix

parseTypeBase :: Parser (Located TypeSyntax)
parseTypeBase = do
  unsafeKeyword <- matchKeyword KwUnsafe
  case unsafeKeyword of
    Just token -> parseUnsafeType token
    Nothing -> parseReferenceOrAtom

{-| Postfix record algebra: `T without { a, b }`, `T without K`, `T only { a, b }`,
    or `T only K`. Left-associative so `(User without { id }) only { name }` chains cleanly. -}
parseTypeAlgebraSuffix :: Located TypeSyntax -> Parser (Located TypeSyntax)
parseTypeAlgebraSuffix current = do
  kind <- peekKind
  case kind of
    Identifier "without" -> do
      _ <- advanceToken
      (keys, endSpan) <- parseKeyTarget
      let next = Located (mergedOrLeft (locatedSpan current) endSpan)
            (TemplateType (WithoutTypeExpr current keys))
      parseTypeAlgebraSuffix next
    Identifier "only" -> do
      _ <- advanceToken
      (keys, endSpan) <- parseKeyTarget
      let next = Located (mergedOrLeft (locatedSpan current) endSpan)
            (TemplateType (OnlyTypeExpr current keys))
      parseTypeAlgebraSuffix next
    _ | isSymbol "&" kind -> do
      _ <- advanceToken
      rhs <- parseTypeBase
      let next = Located (mergedOrLeft (locatedSpan current) (locatedSpan rhs))
            (TemplateType (MergeTypeExpr current rhs))
      parseTypeAlgebraSuffix next
    _ -> pure current

parseKeyTarget :: Parser (TemplateKeyTarget, Span)
parseKeyTarget = do
  opening <- matchSymbol "{"
  case opening of
    Just openTok -> do
      keys <- parseKeyList "}" []
      closeTok <- expectSymbol "}" "to close the field key list"
      pure (KeyListTarget keys, mergedOrLeft (tokenSpan openTok) (tokenSpan closeTok))
    Nothing -> do
      hash <- matchSymbol "#"
      case hash of
        Just hashTok -> do
          _ <- expectSymbol "{" "after # for key set"
          keys <- parseKeyList "}" []
          closeTok <- expectSymbol "}" "to close the key set"
          pure (KeyListTarget keys, mergedOrLeft (tokenSpan hashTok) (tokenSpan closeTok))
        Nothing -> do
          param <- expectUpperIdentifier "for the key set parameter"
          pure (KeyParamTarget param, locatedSpan param)

parseKeyList :: Text -> [Located Text] -> Parser [Located Text]
parseKeyList closer reversed = do
  kind <- peekKind
  exhausted <- budgetExhausted
  if isSymbol closer kind || kind == EndOfFile || exhausted
    then pure (reverse reversed)
    else do
      before <- peekToken
      key <- case tokenKind before of
        Identifier name -> advanceToken >> pure (Located (tokenSpan before) name)
        _ -> expectValueIdentifier "for the field or variant name"
      after <- peekToken
      if before == after
        then pure (reverse reversed)
        else do
          comma <- matchSymbol ","
          case comma of
            Nothing -> pure (reverse (key : reversed))
            Just _ -> parseKeyList closer (key : reversed)

{-| Conditional type: `T extends Pattern ? ThenTy : ElseTy`.
    Parsed only when `extends` is followed by a `?` after the pattern, so
    `extends` in a generic parameter header (`[T extends Bound]`) is never
    stolen unless `?` is actually present. -}
parseConditionalTail :: Located TypeSyntax -> Parser (Located TypeSyntax)
parseConditionalTail subject = do
  kind <- peekKind
  case kind of
    Identifier "extends" -> do
      _ <- advanceToken
      pat <- parseTypeBase >>= parseTypeAlgebraSuffix
      question <- matchSymbol "?"
      case question of
        Nothing ->
          -- Not a conditional type (`?` absent); should only occur if miswritten.
          pure (Located (mergedOrLeft (locatedSpan subject) (locatedSpan pat)) InvalidType)
        Just _ -> do
          thenTy <- parseTypeSyntax
          _ <- expectSymbol ":" "between conditional type branches"
          elseTy <- parseTypeSyntax
          pure
            ( Located (mergedOrLeft (locatedSpan subject) (locatedSpan elseTy))
                (TemplateType (ConditionalTypeExpr subject pat thenTy elseTy))
            )
    _ -> pure subject

{-| `unsafe(raw) fn(Int) -> Int` — a function type that says what calling it
    needs.

    Without this a program could hold an unsafe function but never name the
    shape of one, so a parameter could not accept it and higher-order code over
    a binding would be unwritable. Closing a hole by making the feature useless
    is not closing it. -}
parseUnsafeType :: Token -> Parser (Located TypeSyntax)
parseUnsafeType token = do
  capabilities <- parseCapabilities
  target <- parseTypeSyntax
  pure
    Located
      { locatedSpan = mergedOrLeft (tokenSpan token) (locatedSpan target)
      , locatedValue = UnsafeType capabilities target
      }

parseReferenceOrAtom :: Parser (Located TypeSyntax)
parseReferenceOrAtom = do
  reference <- matchSymbol "&"
  case reference of
    Just token -> do
      mutable <- maybe False (const True) <$> matchKeyword KwMut
      target <- parseTypeSyntax
      pure
        Located
          { locatedSpan = mergedOrLeft (tokenSpan token) (locatedSpan target)
          , locatedValue = ReferenceType mutable target
          }
    Nothing -> parseTypeAtom

parseTypeList :: Text -> Parser [Located TypeSyntax]
parseTypeList closing = do
  kind <- peekKind
  if isSymbol closing kind
    then pure []
    else do
      first <- parseTypeSyntax
      parseRest [first]
 where
  parseRest reversed = do
    bounded <- withRecursionBudget $ do
      comma <- matchSymbol ","
      case comma of
        Nothing -> pure (reverse reversed)
        Just _ -> do
          kind <- peekKind
          if isSymbol closing kind
            then pure (reverse reversed)
            else parseTypeSyntax >>= \next -> parseRest (next : reversed)
    pure (maybe (reverse reversed) id bounded)

parseTypeAtom :: Parser (Located TypeSyntax)
parseTypeAtom = do
  kind <- peekKind
  case kind of
    Keyword KwAsync -> parseFunctionType
    Keyword KwFn -> parseFunctionType
    Keyword KwDynamic -> parseDynamicType
    Identifier "infer" -> parseInferType
    Identifier "typeof" -> parseTypeOfType
    Identifier "_" -> do
      tok <- advanceToken
      pure (Located (tokenSpan tok) (NamedType (ModuleName ("_" :| [])) []))
    StringLiteral txt -> do
      tok <- advanceToken
      pure (Located (tokenSpan tok) (TemplateType (StringLiteralTypeExpr txt)))
    _ | isSymbol ".." kind -> do
      dotsTok <- advanceToken
      inner <- parseTypeBase >>= parseTypeAlgebraSuffix
      pure (Located (mergedOrLeft (tokenSpan dotsTok) (locatedSpan inner)) (TemplateType (SpreadTypeExpr inner)))
    _ -> do
      opening <- matchSymbol "("
      case opening of
        Just token -> parseParenthesized (tokenSpan token)
        Nothing -> do
          brace <- matchSymbol "{"
          case brace of
            Just token -> parseBraceType (tokenSpan token)
            Nothing -> do
              hash <- matchSymbol "#"
              case hash of
                Just token -> parseKeySetType (tokenSpan token)
                Nothing -> parseNamed

{-| Parse `infer U` or constrained `infer U extends Bound`. -}
parseInferType :: Parser (Located TypeSyntax)
parseInferType = do
  inferTok <- advanceToken
  name <- expectUpperIdentifier "after infer"
  bound <- do
    next <- peekKind
    case next of
      Identifier "extends" -> do
        _ <- advanceToken
        Just <$> (parseTypeBase >>= parseTypeAlgebraSuffix)
      _ -> pure Nothing
  let endSpan = maybe (locatedSpan name) locatedSpan bound
  pure
    ( Located (mergedOrLeft (tokenSpan inferTok) endSpan)
        (TemplateType (InferTypeExpr name bound))
    )

{-| Parse `#{a, b}` key-set literal in type position (for `PublicView[User, #{password}]`). -}
parseKeySetType :: Span -> Parser (Located TypeSyntax)
parseKeySetType hashSpan = do
  _ <- expectSymbol "{" "after # for key set type"
  keys <- parseKeyList "}" []
  closeTok <- expectSymbol "}" "to close the key set type"
  pure (Located (mergedOrLeft hashSpan (tokenSpan closeTok)) (TemplateType (KeySetTypeExpr keys)))

{-| Parse either `{ for K in keyof T => K: TypeExpr }` comprehension or inline
    structural record shape `{ mut? a: Int, b: Str }`. -}
parseBraceType :: Span -> Parser (Located TypeSyntax)
parseBraceType openSpan = do
  forKw <- matchKeyword KwFor
  case forKw of
    Just _ -> do
      keyVar <- expectUpperIdentifier "for the comprehension key variable"
      _ <- expectKeyword KwIn "after comprehension key variable"
      -- Consume contextual `keyof`
      next <- peekKind
      case next of
        Identifier "keyof" -> advanceToken >> pure ()
        _ -> pure ()
      target <- parseTypeBase >>= parseTypeAlgebraSuffix
      mFilter <- parseOptionalFieldFilter
      _ <- expectSymbol "=>" "before comprehension field mapping"
      _ <- expectUpperIdentifier "for the mapped field key"
      _ <- expectSymbol ":" "after mapped field key"
      valueTy <- parseTypeSyntax
      closeTok <- expectSymbol "}" "to close the field comprehension"
      pure
        ( Located (mergedOrLeft openSpan (tokenSpan closeTok))
            (TemplateType (MapFieldsTypeExpr keyVar target mFilter valueTy))
        )
    Nothing -> do
      fields <- parseShapeFields []
      closeTok <- expectSymbol "}" "to close the record shape"
      pure
        ( Located (mergedOrLeft openSpan (tokenSpan closeTok))
            (TemplateType (RecordShapeExpr fields))
        )

{-| Parse an optional `when` predicate inside a field comprehension:
    - `when mut K` / `when !mut K`
    - `when T[K] extends Bound` / `when !(T[K] extends Bound)` -}
parseOptionalFieldFilter :: Parser (Maybe TemplateFieldFilter)
parseOptionalFieldFilter = do
  next <- peekKind
  case next of
    Identifier "when" -> do
      _ <- advanceToken
      negated <- maybe False (const True) <$> matchSymbol "!"
      afterBang <- peekKind
      case afterBang of
        Keyword KwMut -> do
          _ <- advanceToken
          kLoc <- expectUpperIdentifier "after mut in comprehension filter"
          pure (Just (FilterMutable (not negated) kLoc))
        _
          | negated -> do
              _ <- expectSymbol "(" "after ! in comprehension filter"
              subj <- parseTypeBase >>= parseTypeAlgebraSuffix
              _ <- expectExtendsKeyword
              pat <- parseTypeBase >>= parseTypeAlgebraSuffix
              _ <- expectSymbol ")" "to close negated comprehension filter"
              pure (Just (FilterExtends False subj pat))
          | otherwise -> do
              subj <- parseTypeBase >>= parseTypeAlgebraSuffix
              _ <- expectExtendsKeyword
              pat <- parseTypeBase >>= parseTypeAlgebraSuffix
              pure (Just (FilterExtends True subj pat))
    _ -> pure Nothing
 where
  expectExtendsKeyword = do
    k <- peekKind
    case k of
      Identifier "extends" -> advanceToken >> pure ()
      _ -> do
        tok <- peekToken
        emitParseError "E1025" (tokenSpan tok) "expected `extends` in comprehension `when` predicate"
          (Just "write `when T[K] extends V` or `when mut K`")

parseShapeFields :: [Located FieldDeclaration] -> Parser [Located FieldDeclaration]
parseShapeFields reversed = do
  kind <- peekKind
  exhausted <- budgetExhausted
  if isSymbol "}" kind || kind == EndOfFile || exhausted
    then pure (reverse reversed)
    else do
      before <- peekToken
      mutableTok <- matchKeyword KwMut
      fname <- expectValueIdentifier "for the record shape field"
      _ <- expectSymbol ":" "after record shape field name"
      ftype <- parseTypeSyntax
      let startSpan = maybe (locatedSpan fname) tokenSpan mutableTok
          field = Located (mergedOrLeft startSpan (locatedSpan ftype))
            FieldDeclaration
              { fieldMutable = maybe False (const True) mutableTok
              , fieldAttributes = []
              , fieldName = fname
              , fieldType = ftype
              }
      after <- peekToken
      if before == after
        then pure (reverse reversed)
        else do
          comma <- matchSymbol ","
          case comma of
            Nothing -> pure (reverse (field : reversed))
            Just _ -> parseShapeFields (field : reversed)

{-| Parse `dynamic Trait`.

    The trait takes no arguments here. A dynamic type over a generic trait would
    have to say what its parameters are, and every value in a collection of them
    would have to agree — which is a bound, not a dynamic type. -}
parseDynamicType :: Parser (Located TypeSyntax)
parseDynamicType = do
  keyword <- advanceToken
  name <- parseModuleName
  pure
    Located
      { locatedSpan = mergedOrLeft (tokenSpan keyword) (locatedSpan name)
      , locatedValue = DynamicType (locatedValue name)
      }

{-| Parse `async? fn(A, B) -> T`. The async marker and the declared return type
    are preserved so a first-class function type keeps its capability and its
    recoverable-failure spelling. -}
parseFunctionType :: Parser (Located TypeSyntax)
parseFunctionType = do
  start <- peekToken
  asyncKeyword <- matchKeyword KwAsync
  _ <- expectKeyword KwFn "to start a function type"
  _ <- expectSymbol "(" "before the function type inputs"
  variadic <- matchSymbol ".."
  case variadic of
    Just _ -> do
      -- `fn(.._) -> R` or `fn(..infer P) -> R`
      paramBinder <- do
        k <- peekKind
        case k of
          Identifier "infer" -> do
            _ <- advanceToken
            Just <$> expectUpperIdentifier "after infer in function parameters"
          Identifier "_" -> advanceToken >> pure Nothing
          _ -> pure Nothing
      _ <- expectSymbol ")" "after variadic function inputs"
      _ <- expectSymbol "->" "before the function type result"
      result <- parseTypeSyntax
      pure
        Located
          { locatedSpan = mergedOrLeft (tokenSpan start) (locatedSpan result)
          , locatedValue =
              TemplateType (VariadicFnTypeExpr (maybe False (const True) asyncKeyword) paramBinder result)
          }
    Nothing -> do
      inputs <- parseTypeList ")"
      _ <- expectSymbol ")" "after the function type inputs"
      _ <- expectSymbol "->" "before the function type result"
      result <- parseTypeSyntax
      pure
        Located
          { locatedSpan = mergedOrLeft (tokenSpan start) (locatedSpan result)
          , locatedValue = FunctionType (maybe False (const True) asyncKeyword) inputs result
          }

parseParenthesized :: Span -> Parser (Located TypeSyntax)
parseParenthesized openingSpan = do
  immediateClose <- matchSymbol ")"
  case immediateClose of
    Just closing ->
      pure Located{locatedSpan = mergedOrLeft openingSpan (tokenSpan closing), locatedValue = UnitType}
    Nothing -> do
      first <- parseTypeSyntax
      comma <- matchSymbol ","
      case comma of
        Nothing -> do
          closing <- expectSymbol ")" "to close the grouped type"
          pure first{locatedSpan = mergedOrLeft openingSpan (tokenSpan closing)}
        Just _ -> do
          rest <- parseTypeList ")"
          closing <- expectSymbol ")" "to close the tuple type"
          case drop 1 (mapMaybe inferredRest (first : rest)) of
            repeated : _ -> emitParseError "E1077" repeated "a tuple pattern may hold one `..infer`"
              (Just "name the other elements one by one, or match what the first rest took in a second condition")
            [] -> pure ()
          pure
            Located
              { locatedSpan = mergedOrLeft openingSpan (tokenSpan closing)
              , locatedValue = TupleType (first : rest)
              }

{-| Where a tuple element is `..infer R`. A second one would leave the boundary
    between them undecided. -}
inferredRest :: Located TypeSyntax -> Maybe Span
inferredRest element = case locatedValue element of
  TemplateType (SpreadTypeExpr (Located _ taken)) | bindsAny taken -> Just (locatedSpan element)
  _ -> Nothing
 where
  bindsAny taken = case taken of
    TemplateType (InferTypeExpr _ _) -> True
    NamedType path [] -> moduleNameText path == "_"
    _ -> False

parseTypeOfType :: Parser (Located TypeSyntax)
parseTypeOfType = do
  tok <- advanceToken
  name <- expectIdentifier "after typeof"
  pure
    ( Located (mergedOrLeft (tokenSpan tok) (locatedSpan name))
        (TemplateType (TypeOfExpr name))
    )

parseNamed :: Parser (Located TypeSyntax)
parseNamed = do
  kind <- peekKind
  case kind of
    Identifier _ -> do
      name <- parseModuleName
      opening <- matchSymbol "["
      case opening of
        Nothing -> pure Located{locatedSpan = locatedSpan name, locatedValue = NamedType (locatedValue name) []}
        Just _ -> parseArguments name
    _ -> invalidAtCurrent True True

parseArguments :: Located ModuleName -> Parser (Located TypeSyntax)
parseArguments name = do
  empty <- matchSymbol "]"
  case empty of
    Just closing -> do
      emitParseError "E1020" (tokenSpan closing) "type argument list cannot be empty"
        (Just "provide at least one type argument")
      pure (Located (mergedOrLeft (locatedSpan name) (tokenSpan closing)) InvalidType)
    Nothing -> do
      arguments <- parseTypeList "]"
      closing <- expectSymbol "]" "to close the type arguments"
      pure (Located (mergedOrLeft (locatedSpan name) (tokenSpan closing))
        (NamedType (locatedValue name) arguments))

invalidAtCurrent :: Bool -> Bool -> Parser (Located TypeSyntax)
invalidAtCurrent consume diagnose = do
  token <- peekToken
  if diagnose
    then emitParseError "E1020" (tokenSpan token) "expected type syntax"
      (Just "use a named, reference, tuple, or unit type")
    else pure ()
  if consume && tokenKind token /= EndOfFile then advanceToken >> pure () else pure ()
  pure (Located (tokenSpan token) InvalidType)

mergedOrLeft :: Span -> Span -> Span
mergedOrLeft left right = maybe left id (mergeSpans left right)
