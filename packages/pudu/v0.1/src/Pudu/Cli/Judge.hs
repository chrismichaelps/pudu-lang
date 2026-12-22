{-| @Cli.Judge — works on the files whose clean verdict no longer stands, several at once. -}
module Pudu.Cli.Judge
  ( judgeFiles
  ) where

import Control.Exception (evaluate)
import Control.Monad ((>=>), when)
import Data.Text (Text)
import GHC.Conc (getNumCapabilities, getNumProcessors, setNumCapabilities)
import Pudu.Compiler.Verdict (Verdicts, cleanBefore)
import Pudu.Package.Concurrent (forConcurrently)

{-| Nothing for a file that is still clean and the work's answer for every
    other, in the order given. -}
judgeFiles :: Verdicts -> Text -> [FilePath] -> (FilePath -> IO answer) -> IO [(FilePath, Maybe answer)]
judgeFiles verdicts purpose paths work = do
  clean <- mapM (cleanBefore verdicts purpose) paths
  let unsettled = [path | (path, False) <- zip paths clean]
  workers <- if length unsettled > 1 then openWorkers else pure 1
  answers <- forConcurrently workers unsettled (work >=> evaluate)
  pure (inOrder (zip paths clean) answers)

inOrder :: [(FilePath, Bool)] -> [answer] -> [(FilePath, Maybe answer)]
inOrder paths answers = case (paths, answers) of
  ((path, False) : rest, answer : others) -> (path, Just answer) : inOrder rest others
  ((path, _) : rest, _) -> (path, Nothing) : inOrder rest answers
  ([], _) -> []

{-| Let the runtime use as many processors as there will be workers. A count
    chosen on the command line is kept. -}
openWorkers :: IO Int
openWorkers = do
  chosen <- getNumCapabilities
  if chosen > 1 then pure (min workerLimit chosen) else do
    workers <- min workerLimit <$> getNumProcessors
    when (workers > 1) (setNumCapabilities workers)
    pure workers

{-| Every worker holds a whole program, so this bounds memory. -}
workerLimit :: Int
workerLimit = 8
