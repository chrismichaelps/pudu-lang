{-| @Program.Parser.Declaration.Template — parses compile-time `template` declarations -}
module Pudu.Frontend.Parser.Declaration.Template
  ( parseTemplate
  ) where

import Data.Text (Text)
import Pudu.Frontend.Parser.Name (expectUpperIdentifier)
import Pudu.Frontend.Parser.State
  ( Parser
  , advanceToken
  , budgetExhausted
  , expectKeyword
  , expectSymbol
  , isSymbol
  , matchKeyword
  , matchSymbol
  , peekKind
  , peekToken
  )
import Pudu.Frontend.Parser.Type (parseTypeSyntax)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Attribute
  , Declaration (TemplateDeclaration)
  , Template (..)
  , TemplateBody (..)
  , TemplateMatchArm (..)
  , TemplateParam (..)
  , TemplatePattern (..)
  , TypeSyntax
  , Visibility
  )
import Pudu.Frontend.Token (Keyword (KwCase, KwMatch), Token (..), TokenKind (..))
import Pudu.Source (Span, mergeSpans)

{-| Parse `template Name[T, U extends Bound] { body }`. -}
parseTemplate :: [Located Attribute] -> Visibility -> Parser (Located Declaration)
parseTemplate attributes visibility = do
  keyword <- advanceToken
  name <- expectUpperIdentifier "after template"
  params <- parseTemplateParams
  openBrace <- expectSymbol "{" "to open the template body"
  body <- parseTemplateBody
  closeBrace <- expectSymbol "}" "to close the template body"
  let startSpan = case attributes of
        [] -> tokenSpan keyword
        first : _ -> locatedSpan first
      bodySpan = mergedOrLeft (tokenSpan openBrace) (tokenSpan closeBrace)
  pure
    ( Located (mergedOrLeft startSpan (tokenSpan closeBrace))
        ( TemplateDeclaration
            Template
              { templateVisibility = visibility
              , templateName = name
              , templateParams = params
              , templateBody = Located bodySpan (locatedValue body)
              , templateAttributes = attributes
              }
        )
    )

parseTemplateParams :: Parser [Located TemplateParam]
parseTemplateParams = do
  opening <- matchSymbol "["
  case opening of
    Nothing -> pure []
    Just _ -> do
      params <- parseParamLoop []
      _ <- expectSymbol "]" "to close the template parameters"
      pure params

parseParamLoop :: [Located TemplateParam] -> Parser [Located TemplateParam]
parseParamLoop reversed = do
  kind <- peekKind
  exhausted <- budgetExhausted
  if isSymbol "]" kind || kind == EndOfFile || exhausted
    then pure (reverse reversed)
    else do
      before <- peekToken
      param <- parseTemplateParam
      after <- peekToken
      if before == after
        then pure (reverse reversed)
        else do
          comma <- matchSymbol ","
          case comma of
            Nothing -> pure (reverse (param : reversed))
            Just _ -> parseParamLoop (param : reversed)

parseTemplateParam :: Parser (Located TemplateParam)
parseTemplateParam = do
  name <- expectUpperIdentifier "for the template parameter"
  extendsBound <- parseOptionalExtends
  defaultTy <- parseOptionalDefault
  let midSpan = maybe (locatedSpan name) locatedSpan extendsBound
      endSpan = maybe midSpan locatedSpan defaultTy
  pure
    ( Located (mergedOrLeft (locatedSpan name) endSpan)
        TemplateParam
          { templateParamName = name
          , templateParamExtends = extendsBound
          , templateParamDefault = defaultTy
          }
    )

parseOptionalExtends :: Parser (Maybe (Located TypeSyntax))
parseOptionalExtends = do
  kind <- peekKind
  case kind of
    Identifier "extends" -> do
      _ <- advanceToken
      Just <$> parseTypeSyntax
    _ -> pure Nothing

parseOptionalDefault :: Parser (Maybe (Located TypeSyntax))
parseOptionalDefault = do
  eq <- matchSymbol "="
  case eq of
    Just _ -> Just <$> parseTypeSyntax
    Nothing -> pure Nothing

parseTemplateBody :: Parser (Located TemplateBody)
parseTemplateBody = do
  matched <- matchKeyword KwMatch
  case matched of
    Just matchTok -> do
      subject <- parseTypeSyntax
      _ <- expectSymbol "{" "to start the template match arms"
      arms <- parseArms []
      closing <- expectSymbol "}" "to close the template match"
      pure
        ( Located (mergedOrLeft (tokenSpan matchTok) (tokenSpan closing))
            (TemplateMatchBody subject arms)
        )
    Nothing -> do
      bodyType <- parseTypeSyntax
      pure (Located (locatedSpan bodyType) (TemplateTypeBody bodyType))

parseArms :: [Located TemplateMatchArm] -> Parser [Located TemplateMatchArm]
parseArms reversed = do
  kind <- peekKind
  exhausted <- budgetExhausted
  if isSymbol "}" kind || kind == EndOfFile || exhausted
    then pure (reverse reversed)
    else do
      before <- peekToken
      arm <- parseArm
      after <- peekToken
      if before == after
        then pure (reverse reversed)
        else parseArms (arm : reversed)

parseArm :: Parser (Located TemplateMatchArm)
parseArm = do
  caseTok <- expectKeyword KwCase "to start a template match arm"
  pat <- parseTemplatePattern
  _ <- expectSymbol "=>" "before the template arm result"
  body <- parseTypeSyntax
  pure
    ( Located (mergedOrLeft (tokenSpan caseTok) (locatedSpan body))
        TemplateMatchArm
          { templateArmPattern = pat
          , templateArmBody = body
          }
    )

parseTemplatePattern :: Parser (Located TemplatePattern)
parseTemplatePattern = do
  token <- peekToken
  case tokenKind token of
    Identifier "Record" -> parseUnaryPat TemplateRecordPat
    Identifier "Sum" -> parseUnaryPat TemplateSumPat
    Identifier "Option" -> parseUnaryPat TemplateOptionPat
    Identifier "Array" -> parseUnaryPat TemplateArrayPat
    Identifier "Fn" -> parseBinaryPat TemplateFnPat
    Identifier "AsyncFn" -> parseBinaryPat TemplateAsyncFnPat
    Identifier "_" -> do
      _ <- advanceToken
      pure (Located (tokenSpan token) (TemplateWildPat (Located (tokenSpan token) "_")))
    _ -> do
      binder <- expectUpperIdentifier "for the template match pattern"
      pure (Located (locatedSpan binder) (TemplateWildPat binder))

parseUnaryPat :: (Located Text -> TemplatePattern) -> Parser (Located TemplatePattern)
parseUnaryPat constructor = do
  headTok <- advanceToken
  _ <- expectSymbol "(" "before the template pattern binding"
  binder <- expectUpperIdentifier "for the template pattern binding"
  closeTok <- expectSymbol ")" "to close the template pattern"
  pure (Located (mergedOrLeft (tokenSpan headTok) (tokenSpan closeTok)) (constructor binder))

parseBinaryPat :: (Located Text -> Located Text -> TemplatePattern) -> Parser (Located TemplatePattern)
parseBinaryPat constructor = do
  headTok <- advanceToken
  _ <- expectSymbol "(" "before the template pattern bindings"
  first <- expectUpperIdentifier "for the first template pattern binding"
  _ <- expectSymbol "," "between template pattern bindings"
  second <- expectUpperIdentifier "for the second template pattern binding"
  closeTok <- expectSymbol ")" "to close the template pattern"
  pure (Located (mergedOrLeft (tokenSpan headTok) (tokenSpan closeTok)) (constructor first second))

mergedOrLeft :: Span -> Span -> Span
mergedOrLeft left right = maybe left id (mergeSpans left right)
