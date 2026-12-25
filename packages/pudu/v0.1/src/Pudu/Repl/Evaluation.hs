{-| @Repl.Evaluation — executes checked entry regions against retained values. -}
module Pudu.Repl.Evaluation
  ( bindEntry
  , declarationUpdateAllowed
  , evaluateEntry
  , sessionFunction
  , specializes
  , retainedTypes
  ) where

import Data.Maybe (fromMaybe, listToMaybe, maybeToList)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import Pudu.Compiler (CompileResult (..))
import Pudu.Eval (EvalOutcome (..))
import Pudu.Diagnostic (Severity (Error), diagnostic, mkDiagnosticCode)
import Pudu.Eval.Context (EvaluationContext, evaluateInContextAndCommit)
import Pudu.Eval.Env (Evaluator, Watch, abortAt, bind)
import Pudu.Eval.Program (evaluateInteractiveBlock)
import Pudu.Eval.Watch (watchedBy)
import Pudu.Eval.Value (Value (UnitValue))
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree
  ( Block (..), Declaration (..), Function (..), FunctionBody (..), Module (..) )
import Pudu.Source (Span, spanStart, spanEnd, unOffset)
import Pudu.Type (Type (..), TypeInfo (..))

{-| Exact prior types are required; a fresh inference must not reinterpret a
    value produced by an earlier evaluation under a different type. -}
evaluateEntry
  :: Maybe Watch -> EvaluationContext -> Maybe TypeInfo -> Bool -> Bool -> Bool -> Int -> Int
  -> [(Text, Module)] -> CompileResult -> (EvalOutcome -> IO ())
  -> IO (Maybe EvalOutcome)
evaluateEntry watch context previous contextCompatible executesLocals reuseDeclarations start width dependencies result publish =
  case compileModule result of
    Nothing -> pure Nothing
    Just parsed -> do
      let position = locatedSpan (moduleName parsed)
          failEntry message = abortAt (Just position) "E7001" message
            (Just "use :reset or :load before changing the retained session context")
          action
            | not contextCompatible = failEntry "declarations or dependencies changed while local values are retained"
            | not (compatible previous (retainedTypes result)) =
                failEntry "this entry changes an earlier retained expression's type"
            | otherwise = case sessionBlock parsed of
                Nothing -> failEntry "the checked interactive entry block is unavailable"
                Just (Located location block) ->
                  let regions = map locatedSpan (blockStatements block)
                        <> map locatedSpan (maybeToList (blockResult block))
                      overlaps region = unOffset (spanEnd region) > start
                        && unOffset (spanStart region) < start + width
                      crossing region = overlaps region && not (within start width region)
                      selected = Block
                        { blockStatements = filter (within start width . locatedSpan) (blockStatements block)
                        , blockResult = case blockResult block of
                            Just expression | within start width (locatedSpan expression) -> Just expression
                            _ -> Nothing
                        }
                   in if executesLocals && (any crossing regions || not (any (within start width) regions))
                        then failEntry "this submission is not an independent statement or expression"
                        else
                          let kinds = if reuseDeclarations
                                then Map.filterWithKey (\spanValue _ -> within start width spanValue)
                                  (compileIntegerKinds result)
                                else compileIntegerKinds result
                           in evaluateInteractiveBlock reuseDeclarations kinds dependencies parsed
                                (Located (fromMaybe location (listToMaybe (filter (within start width) regions))) selected)
      Just <$> settled position context (maybe id watchedBy watch action) publish

{-| Bind a name to a value already produced, as a statement that produced it
    would have. Nothing is evaluated. -}
bindEntry :: EvaluationContext -> CompileResult -> Text -> Value -> (EvalOutcome -> IO ()) -> IO (Maybe EvalOutcome)
bindEntry context result name value publish = case compileModule result of
  Nothing -> pure Nothing
  Just parsed -> Just <$> settled (locatedSpan (moduleName parsed)) context (UnitValue <$ bind name value) publish

settled :: Span -> EvaluationContext -> Evaluator Value -> (EvalOutcome -> IO ()) -> IO EvalOutcome
settled position context action publish = do
  outcome <- evaluateInContextAndCommit context action publish
  pure $ case outcome of
    Right value -> value
    Left _ -> EvalOutcome Nothing (maybeToList $ do
      code <- mkDiagnosticCode "E7001"
      diagnostic code Error position "the interactive evaluation context is closed")

compatible :: Maybe TypeInfo -> Maybe TypeInfo -> Bool
compatible Nothing _ = True
compatible (Just (TypeInfo previous _)) (Just (TypeInfo current _)) =
  Map.isSubmapOfBy specializes previous current
compatible _ Nothing = False

{-| Monotonic type specialization: an earlier unconstrained type variable
    (e.g. `let ch = Channel.channel(2)` inferred as `Channel[?a]`) may be
    refined to a concrete type (`Channel[Int]`) on a later line, while
    incompatible concrete types are still refused. -}
specializes :: Type -> Type -> Bool
specializes old new = case (old, new) of
  (VariableType _, _) -> True
  (NominalType a argsA, NominalType b argsB) ->
    a == b && length argsA == length argsB && and (zipWith specializes argsA argsB)
  (TupleTypeValue xs, TupleTypeValue ys) ->
    length xs == length ys && and (zipWith specializes xs ys)
  (FunctionTypeValue asyncA psA rA, FunctionTypeValue asyncB psB rB) ->
    asyncA == asyncB && length psA == length psB && and (zipWith specializes psA psB) && specializes rA rB
  (ReferenceTypeValue mA a, ReferenceTypeValue mB b) ->
    mA == mB && specializes a b
  (RestrictedType cA a, RestrictedType cB b) ->
    cA == cB && specializes a b
  _ -> old == new

{-| Keep only local expression spans, never the enclosing synthetic function
    whose result type and extent legitimately change on every submission. -}
retainedTypes :: CompileResult -> Maybe TypeInfo
retainedTypes result = do
  parsed <- compileModule result
  Located location block <- sessionBlock parsed
  TypeInfo entries _ <- compileTypes result
  let regions = map locatedSpan (blockStatements block)
        <> map locatedSpan (maybeToList (blockResult block))
      contained (from, to) = any
        (\region -> from >= unOffset (spanStart region) && to <= unOffset (spanEnd region)) regions
      origin = unOffset (spanStart location)
      relative (from, to) = (from - origin, to - origin)
  pure (TypeInfo (Map.mapKeysMonotonic relative
    (Map.filterWithKey (\key _ -> contained key) entries)) Map.empty)

declarationUpdateAllowed :: Int -> Int -> CompileResult -> Bool
declarationUpdateAllowed start width result = case compileModule result of
  Nothing -> False
  Just parsed ->
    let declarations = filter (within start width . locatedSpan) (moduleDeclarations parsed)
        allowed (Located _ declaration) = case declaration of
          FunctionDeclaration _ -> True
          BindingDeclaration {} -> True
          TypeDeclaration _ -> True
          TemplateDeclaration _ -> True
          TraitDeclaration _ -> True
          ImplDeclaration _ -> True
          _ -> False
     in not (null declarations) && all allowed declarations

within :: Int -> Int -> Span -> Bool
within start width location =
  unOffset (spanStart location) >= start && unOffset (spanEnd location) <= start + width

{-| The function of the prompt's buffer that holds every statement entered. -}
sessionFunction :: Text
sessionFunction = "__session"

sessionBlock :: Module -> Maybe (Located Block)
sessionBlock parsed = case
  [ block
  | Located _ (FunctionDeclaration function) <- moduleDeclarations parsed
  , locatedValue (functionName function) == sessionFunction
  , Just (Located _ (BlockBody block)) <- [functionBody function]
  ] of
    block : _ -> Just block
    [] -> Nothing
