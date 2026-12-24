{-| @Cli.Judge — works on the files whose clean verdict no longer stands, several at once. -}
module Pudu.Cli.Judge
  ( judgeFiles
  ) where

import Control.Exception (evaluate)
import Control.Monad (when)
import Data.Text (Text)
import GHC.Conc (getNumCapabilities, getNumProcessors, setNumCapabilities)
import Pudu.Compiler.Verdict (Verdicts, cleanBefore, pruneVerdicts)
import Pudu.Package.Concurrent (inOrderConcurrently)

{-| Hand every file to `present` in the order given, as soon as it and all
    before it are settled: with nothing when it is still clean and with the
    work's answer otherwise. -}
judgeFiles :: Verdicts -> Text -> [FilePath] -> (FilePath -> IO answer) -> (FilePath -> Maybe answer -> IO shown) -> IO [shown]
judgeFiles verdicts purpose paths work present = do
  clean <- mapM (cleanBefore verdicts purpose) paths
  workers <- if length (filter not clean) > 1 then openWorkers else pure 1
  shown <- inOrderConcurrently workers (zip paths clean) settleOne (uncurry present)
  shown <$ pruneVerdicts verdicts
 where
  settleOne (path, clean)
    | clean = pure (path, Nothing)
    | otherwise = do
        answer <- work path >>= evaluate
        pure (path, Just answer)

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
