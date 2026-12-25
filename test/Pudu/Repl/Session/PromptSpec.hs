{-| @Test.Repl.Session.PromptSpec — bindings made again, the last result, and
    the commands that read, list and save -}
module Pudu.Repl.Session.PromptSpec (promptProperties) where

import Data.IORef (newIORef, readIORef)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler (CompileResult (..), runCompile)
import Pudu.Eval.Context (EvaluationContext, withEvaluationContext)
import Pudu.Repl.Command (Command (..), Entry (..), parseEntry)
import Pudu.Repl.Held (heldFrom, mentionsHeld, nameHeld)
import Pudu.Repl.Listing (listSource)
import Pudu.Repl.Options (ReplSettings (..), defaultReplSettings)
import Pudu.Repl.Save (Saved (..), renderSavedModule, savedModuleName)
import Pudu.Repl.Script (deepestScript, enqueue, nextContinuation, nextLine)
import Pudu.Repl.Session (EntryResult (..), Session (..), emptySession, loadModule, submitEntryInContext)
import Pudu.Repl.Session.Common (codeOf, codesOf, feed, loadFixture, submit, valueOf)
import Pudu.Repl.Setting (changeSetting)
import Pudu.Repl.Shell (argumentWords, quotedText)
import Pudu.Source (SourceName (SourceName), newSource)
import System.Console.Haskeline (defaultSettings, runInputT)
import System.FilePath ((</>))
import System.IO.Temp (withSystemTempDirectory)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

promptProperties :: [(String, IO Property)]
promptProperties =
  [ ("a prompt binding may be made again and read what it replaces", testRebinding)
  , ("a name repeated inside one prompt statement is still refused", testRepeatedInside)
  , ("the last result answers to it without running again", testHeld)
  , ("the last result keeps its place and is refused when its type changed", testHeldPlace)
  , ("a word of its own reads the last result", testMentions)
  , ("a saved session that binds a name again compiles", testSaved)
  , ("a saved session keeps the main it declares", testSavedMain)
  , ("a loaded file's imports are found from any directory", testLoadedRoot)
  , ("prompt commands parse beside the ones before them", testCommands)
  , ("argument words keep quoted spaces and refuse an open quote", testWords)
  , ("settings with a value are set and restored", testSettings)
  , ("list shows a declaration with what introduces it", testListing)
  , ("waiting lines are read in order and end an open entry", testScript)
  ]

{-| Entries as the running prompt submits them: against retained values. -}
entered :: EvaluationContext -> Session -> [Text] -> IO (Session, [EntryResult])
entered context session entries = case entries of
  [] -> pure (session, [])
  entry : rest -> do
    result <- submitEntryInContext context (const (pure ())) session entry
    (final, later) <- entered context (resultSession result) rest
    pure (final, result : later)

testRebinding :: IO Property
testRebinding = do
  ((_, results), _) <- withEvaluationContext $ \context -> entered context emptySession
    [ "let n = 1", "let kept = fn() -> Int => n", "let n = n + 1", "n", "let n = \"text\"", "n"
    , "kept()", "let (n, m) = (3, 4)", "n + m", "var n = 7", "n = n + 1", "n" ]
  pure $ conjoin
    [ counterexample "no entry is refused" (concatMap codesOf results === [])
    , filter (/= "none") (map valueOf results) === ["2", "\"text\"", "1", "7", "8"]
    ]

testRepeatedInside :: IO Property
testRepeatedInside = do
  pair <- submit emptySession "let (a, a) = (1, 2)"
  body <- submit emptySession "fn f() -> Int { let a = 1\n let a = 2\n a }"
  pure $ conjoin
    [ codesOf pair === ["E2001"]
    , codesOf body === ["E2001"]
    ]

testHeld :: IO Property
testHeld = do
  (shown, _) <- withEvaluationContext $ \context -> do
    (session, results) <- entered context emptySession ["var runs = 0", "fn twice(n: Int) -> Int { n * 2 }", "{ runs = runs + 1\n twice(runs) }"]
    case heldFrom "{ runs = runs + 1\n twice(runs) }" (last results) of
      Nothing -> pure ["nothing was kept"]
      Just held -> do
        named <- nameHeld context (const (pure ())) session held
        (_, later) <- entered context (resultSession named) ["it + 1", "runs", "let it = it * 10", "it"]
        pure (map valueOf later)
  unit <- submit emptySession "()"
  refused <- submit emptySession "missing"
  alone <- submit emptySession "1"
  pure $ conjoin
    [ counterexample "the value is the kept one and the block ran once" (shown === ["3", "1", "none", "20"])
    , counterexample "a unit result keeps nothing" (keeps "()" unit === False)
    , counterexample "a refused entry keeps nothing" (keeps "missing" refused === False)
    , counterexample "the name alone keeps what was there" (keeps "it" alone === False)
    ]
 where
  keeps text result = maybe False (const True) (heldFrom text result)

testHeldPlace :: IO Property
testHeldPlace = do
  (shown, _) <- withEvaluationContext $ \context -> do
    (session, results) <- entered context emptySession
      ["let n = 1", "n", "let n = \"text\"", "let kept = n"]
    case heldFrom "n" (results !! 1) of
      Nothing -> pure ([], [])
      Just held -> do
        named <- nameHeld context (const (pure ())) session held
        (_, later) <- entered context (resultSession named) ["it", "n", "kept"]
        pure (sessionStatements (resultSession named), map valueOf later)
  (accepted, _) <- withEvaluationContext $ \context -> do
    (session, results) <- entered context emptySession
      ["fn made() -> Int { 1 }", "made()", "fn made() -> Str { \"text\" }"]
    case heldFrom "made()" (results !! 1) of
      Nothing -> pure True
      Just held -> resultAccepted <$> nameHeld context (const (pure ())) session held
  pure $ conjoin
    [ counterexample "the name stands where the result was computed"
        (fst shown === ["let n = 1", "let it = n", "let n = \"text\"", "let kept = n"])
    , snd shown === ["1", "\"text\"", "\"text\""]
    , counterexample "an Int is never read as a Str" (accepted === False)
    ]

testMentions :: IO Property
testMentions = do
  found <- mapM mentionsHeld ["it + 1", "f(it)", "\"{it}\"", "\"it\"", "item", "p.it", "1 // it"
    , "let it = 3", "fn f(it: Int) -> Int { 1 }", "P{it: 1}", "let it = it * 2"]
  pure (found === [True, True, True, False, False, False, False, False, False, False, True])

testSaved :: IO Property
testSaved = do
  session <- feed emptySession ["let n = 1", "let n = n + 1", "let m = n", "let n = \"text\""]
  Saved{savedText = text} <- renderSavedModule "Notes" session
  source <- newSource (SourceName "Notes.pudu") text
  result <- runCompile source
  pure $ conjoin
    [ counterexample (Text.unpack text) $
        filter (Text.isPrefixOf "E") (map codeOf (compileDiagnostics result)) === []
    , map savedModuleName ["work/Notes.pudu", "notes.pudu", "my-session.pudu", "2026.pudu", "2026day.pudu"]
        === [Right "Notes", Left "Notes", Left "Mysession", Left "Session", Left "Day"]
    ]

testSavedMain :: IO Property
testSavedMain = do
  session <- feed emptySession ["fn main() -> Int { 7 }", "let n = main()"]
  saved <- renderSavedModule "Notes" session
  source <- newSource (SourceName "Notes.pudu") (savedText saved)
  result <- runCompile source
  pure $ counterexample (Text.unpack (savedText saved)) $ conjoin
    [ map codeOf (compileDiagnostics result) === []
    , savedOmitted saved === 1
    , Text.count "fn main" (savedText saved) === 1
    ]

testLoadedRoot :: IO Property
testLoadedRoot = withSystemTempDirectory "pudu-loaded" $ \root -> do
  let path = root </> "App.pudu"
      text = "module App\nimport Side\nexport fn three() -> Int { Side.two() + 1 }\n"
  TextIO.writeFile (root </> "Side.pudu") "module Side\nexport fn two() -> Int { 2 }\n"
  TextIO.writeFile path text
  (apply, _, _) <- loadModule path text
  session <- feed (apply emptySession) ["import Side"]
  answer <- submit session "Side.two() + three()"
  pure (valueOf answer === "5")

testCommands :: IO Property
testCommands = pure $ conjoin
  [ parseEntry ":" === CommandEntry RepeatLast
  , parseEntry ":!ls -a" === CommandEntry (RunShell "ls -a")
  , parseEntry ":! ls" === CommandEntry (RunShell "ls")
  , parseEntry ":main a \"b c\"" === CommandEntry (RunMain "a \"b c\"")
  , parseEntry ":l x" === CommandEntry (Load "x")
  , parseEntry ":d x" === CommandEntry (ShowDoc "x")
  , parseEntry ":s x" === CommandEntry (Search "x")
  , parseEntry ":c" === CommandEntry ShowContext
  , parseEntry ":li x" === CommandEntry (ListSource "x")
  ]

testWords :: IO Property
testWords = pure $ conjoin
  [ argumentWords "a  'b c' d\"e f\" ''" === Right ["a", "b c", "de f", ""]
  , argumentWords "   " === Right []
  , argumentWords "a 'b" === Left "a quote is not closed: 'b"
  , quotedText "a{b}\"\\" === "\"a\\{b\\}\\\"\\\\\""
  ]

testSettings :: IO Property
testSettings = do
  held <- newIORef defaultReplSettings
  set <- mapM (\text -> changeSetting held text True) ["prompt \"> \"", "args a 'b c'", "+t"]
  changed <- readIORef held
  wrong <- mapM (\text -> changeSetting held text True) ["prompt", "colour red", "args 'open"]
  restored <- mapM (\text -> changeSetting held text False) ["prompt", "args", "+t"]
  final <- readIORef held
  pure $ conjoin
    [ concat (set <> restored) === []
    , settingPrompt changed === "> "
    , settingArguments changed === ["a", "b c"]
    , settingShowTypes changed === True
    , counterexample "each mistake is answered" (property (not (any null wrong)))
    , final === defaultReplSettings
    ]

testListing :: IO Property
testListing = do
  session <- feed emptySession ["/// Doubles.\nfn twice(n: Int) -> Int {\n  n * 2\n}"]
  own <- listSource session "twice"
  missing <- listSource session "absent"
  nothing <- listSource emptySession ""
  loaded <- loadFixture
  whole <- listSource loaded ""
  beyond <- listSource loaded "9999"
  first <- listSource loaded "1"
  pure $ conjoin
    [ own === ["1  /// Doubles.", "2  fn twice(n: Int) -> Int {", "3    n * 2", "4  }"]
    , missing === ["no source for 'absent'"]
    , nothing === ["no file is loaded; name a declaration to list it"]
    , counterexample "the file is numbered" (property (length whole > 1))
    , counterexample "a line past the end says so" (property (any (Text.isInfixOf "lines") beyond))
    , take 1 first === take 1 whole
    ]

testScript :: IO Property
testScript = do
  waiting <- newIORef []
  _ <- enqueue waiting ["c"]
  _ <- enqueue waiting ["a", "b"]
  read' <- runInputT defaultSettings $ do
    a <- nextLine waiting ""
    b <- nextContinuation waiting ""
    ended <- nextContinuation waiting ""
    c <- nextLine waiting ""
    pure [a, b, ended, c]
  -- A text that reads itself: each time, its line is read and it is put back.
  let again count = do
        taken <- enqueue waiting ["again"]
        if taken then runInputT defaultSettings (nextLine waiting "") >> again (count + 1) else pure (count :: Int)
  depth <- again 0
  after <- enqueue waiting ["d"]
  pure $ conjoin
    [ read' === [Just "a", Just "b", Nothing, Just "c"]
    , counterexample "a text that reads itself is stopped" (depth <= deepestScript)
    , counterexample "and the next is read" (after === True)
    ]
