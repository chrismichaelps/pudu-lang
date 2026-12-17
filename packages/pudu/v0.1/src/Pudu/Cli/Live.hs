{-| @Program.Cli.Live — run a mobile program here and show it on a screen there

    The application on the simulator, emulator or device draws and reports
    events; the program runs in this process's evaluator, again on every save. -}
module Pudu.Cli.Live
  ( LiveAddress
  , followLive
  , liveAndroidCommands
  , liveApplicationPath
  , liveBinding
  , liveSimulatorBinding
  , openLiveAddress
  ) where

import Control.Exception (bracket)
import qualified Data.ByteString as ByteString
import qualified Network.Socket as Socket
import Pudu.Cli.Watch (WatchPlan (..), ordinaryWatch, watchProgram)
import System.Directory (createDirectoryIfMissing, doesDirectoryExist, getHomeDirectory, removeDirectoryRecursive)
import System.Entropy (getEntropy)
import System.Exit (ExitCode (ExitFailure))
import System.FilePath ((</>))
import Text.Printf (printf)

{-| A loopback port and the token a screen proves itself with. -}
data LiveAddress = LiveAddress !Int !String

renderAddress :: LiveAddress -> String
renderAddress (LiveAddress port token) = show port <> ":" <> token

{-| A port free now and a token no other process knows. -}
openLiveAddress :: IO LiveAddress
openLiveAddress = do
  port <- bracket (Socket.socket Socket.AF_INET Socket.Stream Socket.defaultProtocol) Socket.close $ \probe -> do
    Socket.bind probe (Socket.SockAddrInet 0 (Socket.tupleToHostAddress (127, 0, 0, 1)))
    fromIntegral <$> Socket.socketPort probe
  token <- concatMap (printf "%02x") . ByteString.unpack <$> getEntropy 16
  pure (LiveAddress port token)

{-| What the program's environment says. -}
liveBinding :: LiveAddress -> (String, String)
liveBinding address = ("PUDU_LIVE", renderAddress address)

{-| The same, as the simulator passes it to an application it launches. -}
liveSimulatorBinding :: LiveAddress -> (String, String)
liveSimulatorBinding address = ("SIMCTL_CHILD_PUDU_LIVE", renderAddress address)

{-| The device commands that lead a screen to this machine: its port here and
    the address it reads. -}
liveAndroidCommands :: LiveAddress -> [[String]]
liveAndroidCommands address@(LiveAddress port _) =
  [ ["reverse", "tcp:" <> show port, "tcp:" <> show port]
  , ["shell", "setprop", "debug.pudu.live", renderAddress address]
  ]

{-| Where the drawing application is built, with any earlier one removed. -}
liveApplicationPath :: FilePath -> IO FilePath
liveApplicationPath file = do
  home <- getHomeDirectory
  let directory = home </> ".pudu" </> "cache" </> "live"
      output = directory </> file
  createDirectoryIfMissing True directory
  stale <- doesDirectoryExist output
  if stale then removeDirectoryRecursive output else pure ()
  pure output

{-| The status of a program whose screen closed; its next start waits for the
    screen to open again. -}
screenClosed :: ExitCode
screenClosed = ExitFailure 75

{-| Runs the program for the screen at `address`, again after every save. A
    start takes about a tenth of a second, so the watcher looks often enough
    not to dominate it. -}
followLive :: LiveAddress -> FilePath -> IO ()
followLive address path = watchProgram (ordinaryWatch [] path [])
  { watchBindings = [liveBinding address]
  , watchLook = 50000
  , watchSettle = 25000
  , watchAgain = Just screenClosed
  }
