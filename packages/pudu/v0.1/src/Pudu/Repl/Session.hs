{-| @Repl.Session.Module — owns interactive session state -}
module Pudu.Repl.Session
  ( EntryKind (..)
  , EntryResult (..)
  , LoadedModule (..)
  , Produced (..)
  , Session (..)
  , Watcher
  , classifyEntry
  , compileOver
  , contextSummary
  , emptySession
  , entryBuffer
  , insertStatement
  , inspectContext
  , inspectDocs
  , inspectWorld
  , inspectEntryType
  , inspectSession
  , invalidEntryStart
  , loadModule
  , sessionDeclaredNames
  , sessionExports
  , sessionFunction
  , sessionTemplates
  , sessionVisibleNames
  , submitEntry
  , submitEntryInContext
  , submitProduced
  , submitWatched
  , typeOfEntry
  ) where

import qualified Data.Map.Strict as Map
import Data.Maybe (fromMaybe, listToMaybe)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler (CompileContext (..), CompileResult (..), emptyCompileContext, runCompileWith)
import Pudu.Compiler.Program
  ( ProgramResult (..)
  , compileProgram
  , compileProgramSourceKeeping
  , sourceRootFor
  , programDependencies
  , programDocs
  , rootCompileResult
  )
import Pudu.Compiler.Program.Kept (KeptProgram)
import Pudu.Repl.Lookup (SessionWorld (..))
import Pudu.Repl.ModuleText (ModuleText, moduleTextsOf)
import Pudu.Repl.Place (EntryRegion (..), placeReports)
import System.Directory (getCurrentDirectory, makeAbsolute)
import System.FilePath (normalise)
import Pudu.Diagnostic
  ( Diagnostic
  , Severity (Error)
  , diagnostic
  , hasErrors
  , mkDiagnosticCode
  , withHelp
  )
import Pudu.Doc (DocIndex)
import Pudu.Eval (EvalOutcome (..))
import Pudu.Eval.Context (EvaluationContext)
import Pudu.Eval.Env (Watch)
import Pudu.Repl.Authored (authoredTemplateNames)
import Pudu.Repl.Evaluation
  ( bindEntry
  , declarationUpdateAllowed
  , evaluateEntry
  , retainedTypes
  , sessionFunction
  , specializes
  )
import Pudu.Eval.Program (evaluateProgramEntry)
import Pudu.Eval.Value (Value)
import Pudu.Frontend.Lexer (LexResult (..), lexSource)
import Pudu.Frontend.Parser.Expression.Recovery (prefixDiagnostic, reservedKeywordGuidance)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (moduleNameText)
import Pudu.Frontend.Syntax.Tree (Module (..))
import qualified Pudu.Frontend.Token as Token
import Pudu.Frontend.Token (Keyword (..), SymbolKind (..), Token (..), TokenKind (..), symbolText)
import Pudu.Semantic (Resolution (..), Symbol (..), boundSymbolNames, moduleSymbolNames)
import Pudu.Type (Type, TypeInfo, widestWithin)
import Pudu.Source (Source, SourceName (..), newSource, sourceName, sourceText, spanEnd, unOffset)

{-| @Repl.Session.Loaded — a file compiled as the session context -}
data LoadedModule = LoadedModule
  { loadedPath :: !FilePath
  {-| Where the file's imports are found, whatever the working directory is. -}
  , loadedRoot :: !FilePath
  , loadedText :: !Text
  , loadedPrefix :: !Text
  , loadedRest :: !Text
  } deriving stock (Eq, Show)

{-| @Repl.Session.State — everything the session remembers between entries.
    Entries are kept as source text and recompiled together, which is what makes
    a later declaration able to change how an earlier one resolves. -}
data Session = Session
  { sessionImports :: ![Text]
  , sessionDeclarations :: ![Text]
  , sessionStatements :: ![Text]
  , sessionLoaded :: !(Maybe LoadedModule)
  , sessionContext :: !CompileContext
  , sessionDependencies :: ![(Text, Module)]
  , sessionDependencyTexts :: ![ModuleText]
  {-| The imported modules of the last accepted compile, reused while their
      files are unchanged. -}
  , sessionKept :: !(Maybe KeptProgram)
  , sessionRetainedTypes :: !(Maybe TypeInfo)
  } deriving stock (Eq, Show)

{-| @Repl.Session.EntryKind — how one submission is placed in the buffer -}
data EntryKind = ImportEntry | DeclarationEntry | StatementEntry | ExpressionEntry
  deriving stock (Eq, Show)

{-| @Repl.Session.Result — the compiled outcome of one submission -}
data EntryResult = EntryResult
  { resultSession :: !Session
  , resultKind :: !EntryKind
  , resultSource :: !Source
  , resultFirstLine :: !Int
  , resultDiagnostics :: ![Diagnostic]
  , resultResolution :: !(Maybe Resolution)
  , resultValue :: !(Maybe Value)
  , resultType :: !(Maybe Type)
  , resultAccepted :: !Bool
  }

emptySession :: Session
emptySession = Session [] [] [] Nothing emptyCompileContext [] [] Nothing Nothing

{-| Classify a submission by its leading token. `import` and the declaration
    keywords place text at module scope; `let`, `var`, and the jump and loop
    keywords are statements; everything else is an expression.

    A loop's label is not part of that decision. `@outer for ...` is the same
    statement as `for ...`, and classifying it as an expression would evaluate
    it somewhere its assignments could not reach the session's bindings. -}
classifyEntry :: [Token] -> EntryKind
classifyEntry tokens = case afterLabel (dropWhile isEndOfFile tokens) of
  token : rest -> case tokenKind token of
    Keyword KwImport -> ImportEntry
    Keyword KwUnsafe -> if declaresFunction rest then DeclarationEntry else ExpressionEntry
    {-| fn and async only declare when followed by an identifier; otherwise expression. -}
    Keyword KwFn | not (namesFunction rest) -> ExpressionEntry
    Keyword KwAsync | not (asyncDeclares rest) -> ExpressionEntry
    Identifier "template" | namesFunction rest -> DeclarationEntry
    Keyword keyword | isDeclarationKeyword keyword -> DeclarationEntry
    Keyword keyword | isStatementKeyword keyword -> StatementEntry
    _ -> if isTopLevelAssignment tokens then StatementEntry else ExpressionEntry
  [] -> ExpressionEntry
 where
  isEndOfFile token = tokenKind token == EndOfFile

{-| Check for an assignment operator at bracket depth 0 outside sub-expressions. -}
isTopLevelAssignment :: [Token] -> Bool
isTopLevelAssignment = go (0 :: Int)
 where
  go depth (token : rest) = case tokenKind token of
    Token.Symbol symbol
      | symbolText symbol `elem` ["(", "[", "{"] -> go (depth + 1) rest
      | symbolText symbol `elem` [")", "]", "}"] -> go (max 0 (depth - 1)) rest
      | symbolText symbol == "=" -> depth == 0 || go depth rest
    _ -> go depth rest
  go _ [] = False

{-| Skip a leading `@name` so what follows is classified on its own terms. -}
afterLabel :: [Token] -> [Token]
afterLabel tokens = case map tokenKind (take 2 tokens) of
  [labelSigil, Identifier _] | isSymbolKind "@" labelSigil -> drop 2 tokens
  _ -> tokens

{-| Whether what follows `fn` is a name, which is what makes it a declaration
    rather than a function written as a value. -}
namesFunction :: [Token] -> Bool
namesFunction tokens = case map tokenKind (take 1 tokens) of
  Identifier _ : _ -> True
  _ -> False

{-| Whether what follows `async` declares something. Only `async fn name`
    does; `async fn(` is a literal and `async with` opens a scope, and both are
    expressions. -}
asyncDeclares :: [Token] -> Bool
asyncDeclares tokens = case map tokenKind (take 2 tokens) of
  Keyword KwFn : rest -> case rest of
    Identifier _ : _ -> True
    _ -> False
  _ -> False

{-| `unsafe` opens a region in expression position and modifies a declaration in
    declaration position, so the entry is classified by what follows its
    optional capability list. -}
declaresFunction :: [Token] -> Bool
declaresFunction tokens = case map tokenKind (afterCapabilities tokens) of
  Keyword KwFn : _ -> True
  Keyword KwAsync : _ -> True
  _ -> False

afterCapabilities :: [Token] -> [Token]
afterCapabilities tokens = case tokens of
  token : rest
    | isSymbolKind "(" (tokenKind token) -> drop 1 (dropWhile (not . isSymbolKind ")" . tokenKind) rest)
  _ -> tokens

isSymbolKind :: Text -> TokenKind -> Bool
isSymbolKind expected kind = case kind of
  Token.Symbol symbol -> symbolText symbol == expected
  _ -> False

isDeclarationKeyword :: Keyword -> Bool
isDeclarationKeyword keyword =
  keyword `elem` [KwExport, KwConst, KwFn, KwAsync, KwType, KwTrait, KwImpl, KwUnsafe, KwComptime, KwMacro]

isStatementKeyword :: Keyword -> Bool
isStatementKeyword keyword =
  keyword `elem` [KwLet, KwVar, KwReturn, KwBreak, KwContinue, KwWhile, KwFor, KwLoop]

{-| Detect an entry whose leading token is not a valid start for any Pudu
    construct (e.g. an orphaned binary operator like `<< 100` or `.foo`),
    preventing it from gluing onto preceding statements in the session buffer. -}
invalidEntryStart :: [Token] -> Maybe Diagnostic
invalidEntryStart tokens = case dropWhile isEndOfFile tokens of
  token : _ -> case tokenKind token of
    Keyword kw
      | isDeclarationKeyword kw || isStatementKeyword kw -> Nothing
      | kw `elem` [KwImport, KwIf, KwMatch, KwTrue, KwFalse, KwNull] -> Nothing
      | Just guidance <- reservedKeywordGuidance kw ->
          mkDiag "E1041" (tokenSpan token) "reserved keyword in expression position" (Just guidance)
      | otherwise ->
          let (msg, help) = prefixDiagnostic token
           in mkDiag "E1040" (tokenSpan token) msg help
    Token.Symbol symbol
      | symbol `elem` validPrefixSymbols -> Nothing
      | otherwise ->
          let (msg, help) = prefixDiagnostic token
           in mkDiag "E1040" (tokenSpan token) msg help
    _ -> Nothing
  [] -> Nothing
 where
  isEndOfFile t = tokenKind t == EndOfFile
  validPrefixSymbols =
    [ SymLeftParen, SymLeftBracket, SymLeftBrace, SymHash, SymAt
    , SymBang, SymMinus, SymAmpersand, SymStar, SymTilde
    ]
  mkDiag codeText spanVal msg help = do
    code <- mkDiagnosticCode codeText
    diag <- diagnostic code Error spanVal msg
    pure (maybe diag (`withHelp` diag) help)

{-| The type of an expression, worked out without running it. -}
typeOfEntry :: Session -> Text -> IO (Maybe Type)
typeOfEntry session entry
  | Text.null (Text.strip entry) = pure Nothing
  | otherwise = do
      (_, _, diagnostics, found) <- inspectEntryType session entry
      pure (if hasErrors diagnostics then Nothing else found)

{-| Compile one entry for inspection without entering the evaluator. The
    returned source and first line are the exact assembled window used by an
    ordinary submission, so commands can render compiler diagnostics against
    what the reader typed without duplicating offset logic. -}
inspectEntryType :: Session -> Text -> IO (Source, Int, [Diagnostic], Maybe Type)
inspectEntryType session entry = do
  probe <- newSource interactiveName entry
  let LexResult{lexTokens} = lexSource probe
  case invalidEntryStart lexTokens of
    Just diag -> pure (probe, 1, [diag], Nothing)
    Nothing -> do
      let kind = classifyEntry lexTokens
      candidate <- extend session kind entry
      let (buffer, firstLine) = renderBuffer candidate kind entry
          entryStart = bufferOffsetOf candidate kind entry
      source <- newSource interactiveName buffer
      result <- bufferResult <$> compileBuffer session candidate source
      let diagnostics = placeReports source (EntryRegion entryStart entry (endsBuffer kind)) (compileDiagnostics result)
          found =
            if kind == ExpressionEntry && not (hasErrors diagnostics)
              then compileTypes result >>= entryType entryStart (Text.length entry)
              else Nothing
      pure (source, firstLine, diagnostics, found)

{-| The buffer an unfinished entry would compile in, and the offset the entry
    starts at. An entry no construct can start with has none: placed after the
    session's last statement it would read as a continuation of it.

    A statement is added after the session's others, as a submission at the
    prompt adds it. -}
entryBuffer :: Session -> Text -> IO (Maybe (Text, Int))
entryBuffer session entry = do
  probe <- newSource interactiveName entry
  let LexResult{lexTokens} = lexSource probe
      kind = classifyEntry lexTokens
  case invalidEntryStart lexTokens of
    Just _ -> pure Nothing
    Nothing -> do
      candidate <- extend session kind entry
      pure (Just (fst (renderBuffer candidate kind entry), bufferOffsetOf candidate kind entry))

{-| Compile one submission against the current session. The session advances
    only when the entry is accepted, so a failed entry can never corrupt the
    context that already worked. -}
submitEntry :: Session -> Text -> IO EntryResult
submitEntry = submitEntryUsing Nothing Nothing Nothing (const (pure ()))

{-| The publication callback must only store the supplied snapshot without
    throwing or blocking; the runtime invokes it inside its masked commit. -}
submitEntryInContext
  :: EvaluationContext -> (Session -> IO ()) -> Session -> Text -> IO EntryResult
submitEntryInContext context = submitEntryUsing Nothing Nothing (Just context)

{-| @Repl.Session.Watcher — makes the watch of one entry's run, given the
    session it is compiled in, the text compiled, and the modules it links -}
type Watcher = Session -> Source -> [ModuleText] -> IO Watch

{-| The same with the run watched. Every declaration is loaded again from the
    text compiled now, so that a place in it is a place in that text. -}
submitWatched
  :: Watcher -> EvaluationContext -> (Session -> IO ()) -> Session -> Text -> IO EntryResult
submitWatched watcher context = submitEntryUsing (Just watcher) Nothing (Just context)

{-| @Repl.Session.Produced — a value an earlier entry produced, the type it was
    produced at, and how many statements came before it -}
data Produced = Produced
  { producedType :: !Type
  , producedValue :: !Value
  , producedAfter :: !Int
  }

{-| Submit the statement binding `name` to an expression whose value is already
    known. The statement stands where the expression was evaluated, so its names
    mean what they meant then. It is checked as any other and the value is bound
    without evaluating the expression again. It is refused when the expression
    no longer has the type the value was produced at. -}
submitProduced
  :: EvaluationContext -> (Session -> IO ()) -> Session -> Text -> Produced -> Text -> IO EntryResult
submitProduced context publish session name produced entry =
  submitEntryUsing Nothing (Just (name, produced)) (Just context) publish session entry

{-| A session's statements up to a point with one added there, and the session
    with the statements after it as well. -}
insertStatement :: Int -> Text -> Session -> (Session, Session)
insertStatement position entry session =
  (session{sessionStatements = before <> [entry]}, session{sessionStatements = before <> (entry : later)})
 where
  (before, later) = splitAt position (sessionStatements session)

submitEntryUsing
  :: Maybe Watcher -> Maybe (Text, Produced) -> Maybe EvaluationContext -> (Session -> IO ()) -> Session -> Text -> IO EntryResult
submitEntryUsing watcher produced runtimeContext publish session entry = do
  probe <- newSource interactiveName entry
  let LexResult{lexTokens} = lexSource probe
      kind = classifyEntry lexTokens
  case invalidEntryStart lexTokens of
    Just diag -> pure EntryResult
      { resultSession = session, resultKind = kind, resultSource = probe, resultFirstLine = 1
      , resultDiagnostics = [diag], resultResolution = Nothing, resultValue = Nothing
      , resultType = Nothing, resultAccepted = False
      }
    Nothing -> do
      (placed, candidate) <- case produced of
        Just (_, known) -> pure (insertStatement (producedAfter known) entry session)
        Nothing -> (\extended -> (extended, extended)) <$> extend session kind entry
      let text = fst (renderBuffer candidate kind entry)
          firstLine = snd (renderBuffer placed kind entry)
          entryStart = bufferOffsetOf placed kind entry
      source <- newSource interactiveName text
      buffer <- compileBuffer session candidate source
      let result = bufferResult buffer
          dependencies = bufferDependencies buffer
          dependencyTexts = bufferTexts buffer
          compiled = placeReports source (EntryRegion entryStart entry (endsBuffer kind)) (compileDiagnostics result)
          staticallyValid = not (hasErrors compiled)
          acceptedSession = case runtimeContext of
            Nothing -> commit session candidate{sessionKept = bufferKept buffer} kind
            Just _ ->
              let retained = if kind == ExpressionEntry then sessionRetainedTypes session else retainedTypes result
               in candidate
                    { sessionRetainedTypes = retained
                    , sessionDependencies = dependencies
                    , sessionDependencyTexts = bufferTexts buffer
                    , sessionKept = bufferKept buffer
                    }
          publishOutcome outcome = publish $
            if hasErrors (outcomeDiagnostics outcome) then session else acceptedSession
          contextCompatible = null (sessionStatements session)
            || kind == ImportEntry
            || (kind == DeclarationEntry && declarationUpdateAllowed entryStart (Text.length entry) result)
            || sessionDependencyTexts session == bufferTexts buffer
          reuseDeclarations = maybe True (const False) watcher && kind /= ImportEntry && kind /= DeclarationEntry && not (null (sessionStatements session))
      evaluation <- if not staticallyValid then pure Nothing else case runtimeContext of
        Nothing -> evaluateFor dependencies result
        Just context | Just (name, known) <- produced ->
          case compileTypes result >>= entryType entryStart (Text.length entry) of
            Just found | specializes (producedType known) found ->
              bindEntry context result name (producedValue known) publishOutcome
            _ -> pure Nothing
        Just context -> do
          watch <- mapM (\make -> make placed source dependencyTexts) watcher
          evaluateEntry watch context (sessionRetainedTypes session) contextCompatible
            (kind == StatementEntry || kind == ExpressionEntry) reuseDeclarations entryStart (Text.length entry) dependencies result publishOutcome
      let runtime = maybe [] outcomeDiagnostics evaluation
          diagnostics = compiled <> runtime
          accepted = staticallyValid && not (hasErrors runtime) && case evaluation of
            Just _ -> True
            Nothing -> False
      pure EntryResult
        { resultSession = if accepted then acceptedSession else session
        , resultKind = kind, resultSource = source, resultFirstLine = firstLine
        , resultDiagnostics = diagnostics, resultResolution = compileResolution result
        , resultValue = if accepted && kind == ExpressionEntry then evaluation >>= outcomeValue else Nothing
        , resultType = if kind == ExpressionEntry
            then compileTypes result >>= entryType entryStart (Text.length entry)
            else Nothing
        , resultAccepted = accepted
        }

{-| The type of the submission itself: the widest expression the checker typed
    inside the entry's own region of the buffer. -}
entryType :: Int -> Int -> TypeInfo -> Maybe Type
entryType start width info = widestWithin start (start + width) info

{-| Where the submission starts in the assembled buffer, in scalars. -}
bufferOffsetOf :: Session -> EntryKind -> Text -> Int
bufferOffsetOf session kind entry =
  let (buffer, firstLine) = renderBuffer session kind entry
      before = take (firstLine - 1) (Text.lines buffer)
   in sum (map ((+ 1) . Text.length) before)

{-| Only an expression produces a value to show. Declarations and bindings are
    evaluated as part of the buffer so their runtime failures surface, but they
    print nothing when they succeed. -}
{-| Evaluate the session's buffer with the loaded program's dependencies
    linked, so a call into an imported module works at the prompt exactly as it
    would in the program that was loaded. -}
evaluateFor :: [(Text, Module)] -> CompileResult -> IO (Maybe EvalOutcome)
evaluateFor dependencies result = case compileModule result of
  Nothing -> pure Nothing
  {-| The entry's own literal kinds go with it, so `let count: Int8 = 127` means
      at the prompt what it means in a file. A session that answered differently
      from the program it loaded would be worse than no session. -}
  Just parsed ->
    Just
      <$> evaluateProgramEntry
        (compileIntegerKinds result)
        dependencies
        sessionFunction
        parsed

{-| Compile the assembled buffer, and say what it must be linked against.
    A session with no imports compiles against its own context; one with
    imports compiles as a program linked against resolved dependencies. -}
compileBuffer :: Session -> Session -> Source -> IO CompiledBuffer
compileBuffer session candidate source
  | null (sessionImports candidate) = alone
  | otherwise = do
      root <- maybe getCurrentDirectory (pure . loadedRoot) (sessionLoaded candidate)
      (program, kept) <- compileProgramSourceKeeping (Just sessionFunction) (sessionKept session) Map.empty root source
      case rootCompileResult program of
        Nothing -> alone
        Just result ->
          pure CompiledBuffer
            { bufferResult = result{compileDiagnostics = programDiagnostics program}
            , bufferDependencies = programDependencies program
            , bufferTexts = moduleTextsOf program
            , bufferKept = kept
            , bufferDocs = programDocs program
            }
 where
  alone = do
    result <- runCompileWith (sessionContext session){contextRebinds = Just sessionFunction} source
    pure CompiledBuffer
      { bufferResult = result
      , bufferDependencies = sessionDependencies session
      , bufferTexts = sessionDependencyTexts session
      , bufferKept = sessionKept session
      , bufferDocs = fromMaybe mempty (compileDocs result)
      }

{-| Compile the session with a text in place of its own, or in place of one
    imported module's, and answer the source and result of that text. -}
compileOver :: Session -> Maybe Text -> Source -> IO (Maybe (Source, CompileResult))
compileOver session imported replacement = case imported of
  Nothing -> (\compiled -> Just (replacement, bufferResult compiled)) <$> compileBuffer session session replacement
  Just name -> do
    root <- maybe getCurrentDirectory (pure . loadedRoot) (sessionLoaded session)
    source <- newSource interactiveName (fst (renderBuffer session StatementEntry Text.empty))
    let overlay = Map.singleton (normalise (Text.unpack (unSourceName (sourceName replacement)))) (sourceText replacement)
    (program, _) <- compileProgramSourceKeeping (Just sessionFunction) (sessionKept session) overlay root source
    pure $ listToMaybe
      [ (found, result)
      | (named, result) <- Map.toList (programModules program)
      , moduleNameText named == name
      , Just found <- [Map.lookup named (programNamedSources program)]
      ]

{-| A compiled buffer, with what it links against and what the next compile
    may reuse. -}
data CompiledBuffer = CompiledBuffer
  { bufferResult :: !CompileResult
  , bufferDependencies :: ![(Text, Module)]
  , bufferTexts :: ![ModuleText]
  , bufferKept :: !(Maybe KeptProgram)
  , bufferDocs :: DocIndex
  }

{-| The session's own documentation index. -}
inspectDocs :: Session -> IO (Maybe DocIndex)
inspectDocs session = do
  let (buffer, _) = renderBuffer session StatementEntry Text.empty
  source <- newSource interactiveName buffer
  compileDocs . bufferResult <$> compileBuffer session session source

{-| Everything the session has loaded: its own module, what it imports, and the
    documentation of both. -}
inspectWorld :: Session -> IO SessionWorld
inspectWorld session = do
  let (buffer, _) = renderBuffer session StatementEntry Text.empty
  source <- newSource interactiveName buffer
  compiled <- compileBuffer session session source
  let result = bufferResult compiled
  pure SessionWorld
    { worldSession = compileModule result *> compileSyntax result
    , worldModules = bufferDependencies compiled
    , worldDocs = bufferDocs compiled
    , worldSource = source
    , worldTexts = bufferTexts compiled
    }

inspectSession :: Session -> IO (Maybe Resolution, [Diagnostic])
inspectSession session = do
  (resolution, _, diagnostics) <- inspectContext session
  pure (resolution, diagnostics)

{-| Compile the session as it stands and return its resolution, module, and diagnostics. -}
inspectContext :: Session -> IO (Maybe Resolution, Maybe Module, [Diagnostic])
inspectContext session = do
  let (buffer, _) = renderBuffer session StatementEntry Text.empty
  source <- newSource interactiveName buffer
  result <- bufferResult <$> compileBuffer session session source
  pure (compileResolution result, compileModule result *> compileSyntax result, compileDiagnostics result)

interactiveName :: SourceName
interactiveName = SourceName "<interactive>"

{-| An expression is compiled but never remembered: it produces no binding, so
    replaying it on the next entry would repeat work without adding context. -}
commit :: Session -> Session -> EntryKind -> Session
commit previous candidate kind = case kind of
  ExpressionEntry -> previous
  _ -> candidate

extend :: Session -> EntryKind -> Text -> IO Session
extend session kind entry = case kind of
  ImportEntry
    | Text.strip entry `elem` map Text.strip (sessionImports session <> loadedLines) -> pure session
    | otherwise -> pure session{sessionImports = sessionImports session <> [entry]}
  DeclarationEntry -> do
    entries <- replaceOrAppend entry (sessionDeclarations session)
    pure session{sessionDeclarations = entries}
  StatementEntry -> pure session{sessionStatements = sessionStatements session <> [entry]}
  ExpressionEntry -> pure session
 where
  loadedLines = foldMap (Text.lines . loadedPrefix) (sessionLoaded session)

{-| Whether an entry of this kind stands last in the text that is compiled. -}
endsBuffer :: EntryKind -> Bool
endsBuffer kind = kind `elem` [StatementEntry, ExpressionEntry]

{-| A declaration entered again takes the place of the earlier one. A statement
    never does: it runs after the statements before it and may read what they
    bound.

    Select replacement using real tokens; comments and identifier spelling are
    owned by the lexer rather than a second textual approximation. -}
replaceOrAppend :: Text -> [Text] -> IO [Text]
replaceOrAppend newEntry existing = do
  wanted <- extractEntryName newEntry
  case wanted of
    Nothing -> pure (existing <> [newEntry])
    Just name -> do
      names <- mapM extractEntryName existing
      pure $ if Just name `elem` names
        then zipWith (\old found -> if found == Just name then newEntry else old) existing names
        else existing <> [newEntry]

extractEntryName :: Text -> IO (Maybe Text)
extractEntryName text = do
  source <- newSource interactiveName text
  let LexResult{lexTokens, lexDiagnostics} = lexSource source
      tokens = filter ((/= EndOfFile) . tokenKind) lexTokens
  pure $ if hasErrors lexDiagnostics then Nothing
    else if declarationCount tokens == 1 then declaration tokens else Nothing
 where
  declarationCount = countAt (0 :: Int) (0 :: Int)
  countAt _ total [] = total
  countAt depth total (token : rest) = case tokenKind token of
    Token.Symbol symbol
      | symbolText symbol `elem` ["(", "[", "{"] -> countAt (depth + 1) total rest
      | symbolText symbol `elem` [")", "]", "}"] -> countAt (max 0 (depth - 1)) total rest
    Keyword keyword | depth == 0 && keyword `elem` [KwFn, KwConst, KwType, KwTrait, KwMacro] ->
      countAt depth (total + 1) rest
    Identifier "template" | depth == 0 && namesFunction rest ->
      countAt depth (total + 1) rest
    _ -> countAt depth total rest
  declaration (token : rest) = case tokenKind token of
    Keyword keyword | keyword `elem` [KwExport, KwAsync, KwComptime] -> declaration rest
    Keyword KwUnsafe -> declaration (afterCapabilities rest)
    Keyword keyword | keyword `elem` [KwFn, KwConst, KwType, KwTrait, KwMacro] -> named rest
    Identifier "template" -> named rest
    _ -> Nothing
  declaration [] = Nothing
  named (token : _) = case tokenKind token of
    Identifier name -> Just name
    _ -> Nothing
  named [] = Nothing

{-| Assemble the buffer that is actually compiled, and report the line the
    submission starts on so diagnostics are reported against what the reader
    typed rather than against the generated preamble.

    The buffer is a complete module: the session's imports, then its
    declarations, then one synthetic function holding every statement entered so
    far. Statements and expressions are placed inside that function; imports and
    declarations are placed at module scope. -}
renderBuffer :: Session -> EntryKind -> Text -> (Text, Int)
renderBuffer session kind entry = (Text.unlines whole, countLines before + 1)
 where
  header = maybe defaultHeader loadedPrefix (sessionLoaded session)
  loadedBody = maybe [] (pure . Text.dropWhileEnd (== '\n') . loadedRest) (sessionLoaded session)
  imports = sessionImports session
  declarations = sessionDeclarations session
  statements = sessionStatements session <> [entry | kind == ExpressionEntry]
  opening = "fn " <> sessionFunction <> "() {"
  whole =
    [header] <> imports <> loadedBody <> declarations <> [opening] <> statements <> ["}"]
  before = case kind of
    ImportEntry -> [header] <> beforeEntry imports
    DeclarationEntry ->
      [header] <> imports <> loadedBody <> beforeEntry declarations
    StatementEntry ->
      [header] <> imports <> loadedBody <> declarations <> [opening] <> beforeEntry (sessionStatements session)
    ExpressionEntry ->
      [header] <> imports <> loadedBody <> declarations <> [opening] <> sessionStatements session

  beforeEntry entries = case reverse entries of
    final : rest | final == entry -> reverse rest
    _ -> takeWhile (/= entry) entries

countLines :: [Text] -> Int
countLines = sum . map ((+ 1) . Text.count "\n")

defaultHeader :: Text
defaultHeader = "module Repl.Session"

{-| Split a loaded file after its last import so session imports can be inserted
    where the grammar requires them, ahead of every declaration. -}
loadModule :: FilePath -> Text -> IO (Session -> Session, [Diagnostic], Maybe Resolution)
loadModule path text = do
  program <- compileProgram path
  let result = rootCompileResult program
      diagnostics = programDiagnostics program
      resolution = result >>= compileResolution
  case result >>= compileModule of
    Nothing -> pure (id, diagnostics, resolution)
    Just parsed -> do
      root <- makeAbsolute (fst (sourceRootFor path (locatedValue (moduleName parsed))))
      let cut = importCut parsed
          loaded = LoadedModule path root text (Text.take cut text) (Text.drop cut text)
      pure
        ( \session ->
            session
              { sessionLoaded = Just loaded
              , sessionContext = programContext program
              , sessionDependencies = programDependencies program
              , sessionDependencyTexts = moduleTextsOf program
              , sessionKept = Nothing
              }
        , diagnostics
        , resolution
        )

importCut :: Module -> Int
importCut parsed =
  case reverse (moduleImports parsed) of
    Located spanValue _ : _ -> unOffset (spanEnd spanValue)
    [] -> unOffset (spanEnd (locatedSpan (moduleName parsed)))

sessionExports :: Resolution -> [Text]
sessionExports = map symbolName . resolutionExports

{-| The templates the session declares. -}
sessionTemplates :: Session -> IO [Text]
sessionTemplates session = authoredTemplateNames <$> newSource interactiveName (fst (renderBuffer session StatementEntry Text.empty))

{-| Names the session context declares, with the synthetic entry function
    filtered out: it is an assembly detail, not something the reader wrote. -}
sessionDeclaredNames :: Resolution -> [Text]
sessionDeclaredNames = filter (/= sessionFunction) . moduleSymbolNames

{-| Every name the reader can type at the prompt, including the locals their
    `let` and `var` entries bound. -}
sessionVisibleNames :: Resolution -> [Text]
sessionVisibleNames = filter (/= sessionFunction) . boundSymbolNames

{-| Summarize the context one line per entry. A multi-line entry shows its
    first line with an ellipsis rather than replaying its whole body. -}
contextSummary :: Session -> [Text]
contextSummary session =
  concat
    [ map (("import  " <>) . summarize) (sessionImports session)
    , map (("declare " <>) . summarize) (sessionDeclarations session)
    , map (("bind    " <>) . summarize) (sessionStatements session)
    ]

summarize :: Text -> Text
summarize value = case Text.lines value of
  [single] -> single
  found : _ -> found <> " ..."
  [] -> value
