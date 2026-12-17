{-| @Program.Lsp.InlayHints — inferred binding type hints and call-site parameter name hints -}
module Pudu.Lsp.InlayHints (inlayHintsAt) where

import Control.Applicative ((<|>))
import Data.List.NonEmpty (toList)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..)
  , ComptimeFor (..)
  , Declaration (..)
  , Expression (..)
  , FieldInit (..)
  , Function (..)
  , FunctionBody (..)
  , Impl (..)
  , MatchArm (..)
  , Module (..)
  , Statement (..)
  )
import Pudu.Lsp.Documents (Analysis (..))
import Pudu.Lsp.Feature (offsetAt, positionAt)
import Pudu.Lsp.Json (Json (..))
import Pudu.Lsp.Protocol (Range (..), positionJson)
import Pudu.Semantic.Resolve (Resolution (..))
import Pudu.Semantic.Symbol (Symbol (..), SymbolOrigin (..))
import Pudu.Source (spanEnd, spanStart, unOffset)
import Pudu.Type (narrowestAt, renderType)

inlayHintsAt :: Analysis -> Range -> Json
inlayHintsAt value requestRange =
  let content = analysisText value
      startOff = offsetAt content (rangeStart requestRange)
      endOff = offsetAt content (rangeEnd requestRange)
      typeHints = case analysisResolution value of
        Nothing -> []
        Just resolution ->
          [ h
          | symbol <- resolutionSymbols resolution
          , symbolOrigin symbol == LocalOrigin || symbolOrigin symbol == PatternOrigin
          , Just defSpan <- [symbolSpan symbol]
          , let sOff = unOffset (spanStart defSpan)
          , sOff >= startOff && sOff <= endOff
          , Just h <- [hintForSymbol value content symbol]
          ]
      paramHints = case analysisModule value of
        Nothing -> []
        Just modTree -> callParamHints value content startOff endOff modTree
   in JsonArray (typeHints <> paramHints)

hintForSymbol :: Analysis -> Text -> Symbol -> Maybe Json
hintForSymbol value content symbol = do
  defSpan <- symbolSpan symbol
  let endOff = unOffset (spanEnd defSpan)
      afterText = Text.stripStart (Text.take 20 (Text.drop endOff content))
  if Text.isPrefixOf ":" afterText
    then Nothing
    else do
      types <- analysisTypes value
      typeVal <- narrowestAt (unOffset (spanStart defSpan)) types
      let pos = positionAt content endOff
      pure $
        JsonObject
          [ ("position", positionJson pos)
          , ("label", JsonText (": " <> renderType typeVal))
          , ("kind", JsonNumber 1)
          , ("paddingLeft", JsonBool False)
          , ("paddingRight", JsonBool True)
          ]

{-| Collect parameter-name inlay hints (`kind = 2`) for call arguments inside
    `[startOff, endOff]`, suppressing hints when an argument is already an
    identifier (or `&identifier`) with the same name as the parameter. -}
callParamHints :: Analysis -> Text -> Int -> Int -> Module -> [Json]
callParamHints value content startOff endOff modTree =
  concatMap (walkDecl . locatedValue) (moduleDeclarations modTree)
 where
  params = analysisCallableParams value
  walkDecl decl = case decl of
    FunctionDeclaration fn -> walkFn fn
    ImplDeclaration imp -> concatMap (walkFn . locatedValue) (implFunctions imp)
    BindingDeclaration _ _ _ _ val _ -> walkExpr val
    _ -> []
  walkFn fn = case functionBody fn of
    Just (Located _ (BlockBody (Located _ blk))) -> walkBlock blk
    Just (Located _ (ExpressionBody expr)) -> walkExpr expr
    Nothing -> []
  walkBlock blk =
    concatMap (walkStmt . locatedValue) (blockStatements blk)
      <> maybe [] walkExpr (blockResult blk)
  walkStmt stmt = case stmt of
    DeclarationStatement (Located _ d) -> walkDecl d
    ExpressionStatement e -> walkExpr e
    ReturnStatement m -> maybe [] walkExpr m
    BreakStatement _ m -> maybe [] walkExpr m
    ContinueStatement _ -> []
    LetElseStatement _ e (Located _ b) -> walkExpr e <> walkBlock b
    LetPatternStatement _ _ _ e -> walkExpr e
    InvalidStatement -> []
  walkExpr (Located _ expr) = case expr of
    CallExpression callee args ->
      let own = emitForCall callee args
       in own <> walkExpr callee <> concatMap walkExpr args
    UnaryExpression _ e -> walkExpr e
    BinaryExpression l _ r -> walkExpr l <> walkExpr r
    MemberExpression e _ -> walkExpr e
    IndexExpression a i -> walkExpr a <> walkExpr i
    MultiIndexExpression a is -> walkExpr a <> concatMap walkExpr is
    RangeExpression a _ b -> maybe [] walkExpr a <> maybe [] walkExpr b
    TryExpression e -> walkExpr e
    AwaitExpression e -> walkExpr e
    TupleExpression es -> concatMap walkExpr es
    ArrayExpression es -> concatMap walkExpr es
    SetExpression es -> concatMap walkExpr es
    UnsafeExpression _ (Located _ b) -> walkBlock b
    MacroCall _ es -> concatMap walkExpr es
    ScopeExpression (Located _ b) -> walkBlock b
    LambdaExpression fn -> walkFn fn
    TypeApplication e _ -> walkExpr e
    RecordExpression _ fields -> concatMap (maybe [] walkExpr . fieldInitValue . locatedValue) fields
    RecordUpdateExpression _ base fields ->
      walkExpr base <> concatMap (maybe [] walkExpr . fieldInitValue . locatedValue) fields
    BlockExpression (Located _ b) -> walkBlock b
    IfExpression c (Located _ t) e -> walkExpr c <> walkBlock t <> maybe [] walkExpr e
    IfLetExpression _ s (Located _ t) e -> walkExpr s <> walkBlock t <> maybe [] walkExpr e
    MatchExpression s arms ->
      walkExpr s <> concatMap (\a -> maybe [] walkExpr (armGuard (locatedValue a)) <> walkExpr (armBody (locatedValue a))) arms
    WhileExpression _ c (Located _ b) -> walkExpr c <> walkBlock b
    WhileLetExpression _ _ s (Located _ b) -> walkExpr s <> walkBlock b
    LoopExpression _ (Located _ b) -> walkBlock b
    ForExpression _ _ s (Located _ b) -> walkExpr s <> walkBlock b
    ComptimeForExpression cf -> walkExpr (comptimeForSource cf) <> walkBlock (locatedValue (comptimeForBody cf))
    LiteralExpression _ -> []
    NameExpression _ -> []
    InvalidExpression -> []
  emitForCall callee args =
    case lookupCallParams callee of
      Just pNames
        | length pNames == length args ->
            [ JsonObject
                [ ("position", positionJson (positionAt content argOff))
                , ("label", JsonText (pName <> ":"))
                , ("kind", JsonNumber 2)
                , ("paddingLeft", JsonBool False)
                , ("paddingRight", JsonBool True)
                ]
            | (pName, Located argSpan argExpr) <- zip pNames args
            , let argOff = unOffset (spanStart argSpan)
            , argOff >= startOff && argOff <= endOff
            , shouldShowParamHint pName argExpr
            ]
      _ -> []
  lookupCallParams (Located _ callee) = case callee of
    NameExpression parts ->
      let full = Text.intercalate "." (toList parts)
          short = last (toList parts)
       in Map.lookup full params <|> Map.lookup short params
    MemberExpression _ (Located _ mName) -> Map.lookup mName params
    TypeApplication inner _ -> lookupCallParams inner
    _ -> Nothing

{-| Suppress parameter hints when the parameter is wildcard `_` or the argument
    already names the same identifier (either `x` or `&x`). -}
shouldShowParamHint :: Text -> Expression -> Bool
shouldShowParamHint paramName argExpr
  | Text.null paramName || paramName == "_" = False
  | otherwise = case argExpr of
      NameExpression parts -> last (toList parts) /= paramName
      UnaryExpression "&" (Located _ (NameExpression parts)) -> last (toList parts) /= paramName
      _ -> True
