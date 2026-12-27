{-| @Program.Expand.Module — expands macro calls before name resolution -}
module Pudu.Frontend.Expand
  ( expandModule
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Diagnostic
  ( Diagnostic
  , Severity (Error)
  , diagnostic
  , mkDiagnosticCode
  , sortDiagnostics
  , withHelp
  )
import Pudu.Frontend.Expand.Substitute (substituteExpression)
import Pudu.Frontend.Expand.Template (expandTemplates)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Rewrite (Rewriter (..), rewriteChildren, rewriteDeclaration, rewriteFunction)
import Pudu.Frontend.Syntax.Tree
  ( Declaration (..)
  , Expression (..)
  , Macro (..)
  , MacroKind (..)
  , MacroParam (..)
  , Module (..)
  )
import Pudu.Source (Span)

{-| Expand every macro call in a module.

    [[architecture/SEMANTICS]] puts expansion before name resolution, so the
    phases that follow never see a call. A call that cannot be expanded becomes
    an explicit invalid node, which keeps later phases from explaining the same
    defect a second time. -}
expandModule :: Module -> (Module, [Diagnostic])
expandModule moduleValue =
  let (templated, templateFindings) = expandTemplates moduleValue
      macros = collectMacros (moduleDeclarations templated)
      state = ExpandState{stateNext = 0, stateChanged = False, stateDiagnosticsRev = []}
      (declarations, finalState) =
        runExpand (mapM (expandDeclaration macros 0) (moduleDeclarations templated)) state
      findings = sortDiagnostics (templateFindings <> reverse (stateDiagnosticsRev finalState))
      expanded
        | not (stateChanged finalState) && null findings = templated
        | otherwise = templated{moduleDeclarations = declarations}
   in (expanded, findings)

collectMacros :: [Located Declaration] -> Map Text Macro
collectMacros declarations =
  Map.fromList
    [ (locatedValue (macroName value), value)
    | Located _ (MacroDeclaration value) <- declarations
    ]

data ExpandState = ExpandState
  { stateNext :: !Int
  , stateChanged :: !Bool
  , stateDiagnosticsRev :: ![Diagnostic]
  }

newtype Expand a = Expand (ExpandState -> (a, ExpandState))

runExpand :: Expand a -> ExpandState -> (a, ExpandState)
runExpand (Expand action) = action

instance Functor Expand where
  fmap transform (Expand action) =
    Expand $ \state -> let (value, next) = action state in (transform value, next)

instance Applicative Expand where
  pure value = Expand $ \state -> (value, state)
  Expand leftAction <*> Expand rightAction =
    Expand $ \state ->
      let (transform, afterLeft) = leftAction state
          (value, afterRight) = rightAction afterLeft
       in (transform value, afterRight)

instance Monad Expand where
  Expand action >>= continue =
    Expand $ \state ->
      let (value, next) = action state
          Expand continued = continue value
       in continued next

fresh :: Expand Int
fresh = Expand $ \state -> (stateNext state, state{stateNext = stateNext state + 1})

markChanged :: Expand ()
markChanged = Expand $ \state -> ((), state{stateChanged = True})

report :: Text -> Span -> Text -> Maybe Text -> Expand ()
report code spanValue message help =
  case build code spanValue message help of
    Nothing -> pure ()
    Just value ->
      Expand $ \state -> ((), state{stateDiagnosticsRev = value : stateDiagnosticsRev state})

build :: Text -> Span -> Text -> Maybe Text -> Maybe Diagnostic
build code spanValue message help = do
  validCode <- mkDiagnosticCode code
  value <- diagnostic validCode Error spanValue message
  pure (maybe value (`withHelp` value) help)

{-| A macro that expands into itself would never finish, so expansion is
    bounded and reports where it started. -}
expansionLimit :: Int
expansionLimit = 32

expandDeclaration :: Map Text Macro -> Int -> Located Declaration -> Expand (Located Declaration)
expandDeclaration macros depth = rewriteDeclaration (macroRewriter macros depth)

{-| A macro call is replaced by its expansion once its arguments are expanded.
    A compile-time loop keeps its surface: its element, type and bounds stay as
    written for the derivation phase. -}
expandExpression :: Map Text Macro -> Int -> Located Expression -> Expand (Located Expression)
expandExpression macros depth located@(Located at expression) = case expression of
  MacroCall name arguments -> do
    markChanged
    expanded <- mapM (expandExpression macros depth) arguments
    expandCall macros depth at name expanded
  _ -> rewriteChildren (macroRewriter macros depth) located

macroRewriter :: Map Text Macro -> Int -> Rewriter Expand
macroRewriter macros depth = rewriter
 where
  rewriter = Rewriter
    { onExpression = expandExpression macros depth
    , onType = pure
    , onPattern = pure
    , onFunction = rewriteFunction rewriter
    , under = const rewriter
    }

{-| Expand one call: check that the macro exists, that the argument count and
    kinds match what it declared, then substitute into a hygienic copy of the
    body. The result carries the call's span, so a later diagnostic points at
    what the reader wrote. -}
expandCall
  :: Map Text Macro
  -> Int
  -> Span
  -> Located Text
  -> [Located Expression]
  -> Expand (Located Expression)
expandCall macros depth callSpan name arguments
  | depth >= expansionLimit = do
      report "E1046" callSpan
        ("macro " <> locatedValue name <> " expanded past the depth limit")
        (Just "a macro that expands into itself has no fixed point; break the cycle")
      pure (Located callSpan InvalidExpression)
  | otherwise = case Map.lookup (locatedValue name) macros of
      Nothing -> do
        report "E1047" callSpan ("unknown macro " <> locatedValue name)
          (Just "declare the macro, or remove the ! if an ordinary call was meant")
        pure (Located callSpan InvalidExpression)
      Just macro -> do
        let parameters = macroParameters macro
        if length parameters /= length arguments
          then do
            report "E1048" callSpan
              ( "macro " <> locatedValue name <> " takes "
                  <> countText (length parameters)
                  <> " but the call passes " <> countText (length arguments)
              )
              (Just "pass one argument per declared parameter")
            pure (Located callSpan InvalidExpression)
          else do
            kindErrors <- mapM (checkKind name) (zip parameters arguments)
            if or kindErrors
              then pure (Located callSpan InvalidExpression)
              else do
                let bindings =
                      Map.fromList
                        [ (locatedValue (macroParamName (locatedValue parameter)), argument)
                        | (parameter, argument) <- zip parameters arguments
                        ]
                identifier <- fresh
                let substituted =
                      substituteExpression bindings identifier Map.empty callSpan (macroBody macro)
                expandExpression macros (depth + 1) substituted

countText :: Int -> Text
countText total = case total of
  1 -> "1 argument"
  _ -> Text.pack (show total) <> " arguments"

{-| An argument must be the kind of syntax its parameter declared. Reporting
    this against the call is the point of typed parameters: the message names
    the argument, not a matcher's state. -}
checkKind :: Located Text -> (Located MacroParam, Located Expression) -> Expand Bool
checkKind name (Located _ parameter, Located argumentSpan argument) =
  case (macroParamKind parameter, argument) of
    (ExpressionKind, _) -> pure False
    (IdentifierKind, NameExpression _) -> pure False
    (BlockKind, BlockExpression _) -> pure False
    {-| `E1054` rather than a code beside `E1048`, because `E1049` already
        belongs to the statement-separator rule [[grammar/pudu]] states. One
        code cannot mean two things: a reader who looked it up would be told
        about a macro argument or about a missing line break depending on which
        answer they found first. -}
    (kind, _) -> do
      report "E1054" argumentSpan
        ( "macro " <> locatedValue name <> " expects "
            <> kindName kind <> " for " <> locatedValue (macroParamName parameter)
        )
        (Just (kindHelp kind))
      pure True

kindName :: MacroKind -> Text
kindName kind = case kind of
  ExpressionKind -> "an expression"
  IdentifierKind -> "an identifier"
  BlockKind -> "a block"

kindHelp :: MacroKind -> Text
kindHelp kind = case kind of
  ExpressionKind -> "pass any expression"
  IdentifierKind -> "pass a bare name"
  BlockKind -> "pass a block in braces"
