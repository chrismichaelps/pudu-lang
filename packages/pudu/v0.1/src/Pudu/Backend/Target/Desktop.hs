{-| @Pudu.Backend.Target.Desktop — the closed set of desktop targets a native
    executable is built for, named by triple.

    Each platform is one prebuilt record holding everything the toolchain
    varies by, so a build reads fields and never asks which platform it has.
    Pure: no process, path or environment.
-}
module Pudu.Backend.Target.Desktop
  ( DesktopArch (..)
  , DesktopPlatform (..)
  , DesktopTarget (..)
  , compilerCandidates
  , desktopGuard
  , desktopTargetNamed
  , desktopTargetNames
  , hostPlatform
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text

{-| @Backend.Target.Desktop.Arch — an architecture by the name the host
    reports for it and the condition a compiler building for it satisfies. -}
data DesktopArch = DesktopArch
  { archName :: !String
  , archCondition :: !Text
  }
  deriving stock (Eq, Show)

{-| @Backend.Target.Desktop.Platform — what a build varies by system: the
    name the host reports for it, the condition its compilers satisfy, the
    flags every link takes, the flags a program reaching the dynamic loader
    adds, the executable's suffix, and whether a large unit may split. -}
data DesktopPlatform = DesktopPlatform
  { platformSystem :: !String
  , platformCondition :: !Text
  , platformLinkFlags :: ![String]
  , platformLoaderFlags :: ![String]
  , platformSuffix :: !String
  , platformSplits :: !Bool
  }
  deriving stock (Eq, Show)

data DesktopTarget = DesktopTarget
  { desktopTriple :: !Text
  , desktopArch :: !DesktopArch
  , desktopPlatform :: !DesktopPlatform
  }
  deriving stock (Eq, Show)

arm64, x86_64 :: DesktopArch
arm64 = DesktopArch{archName = "aarch64", archCondition = "defined(__aarch64__)"}
x86_64 = DesktopArch{archName = "x86_64", archCondition = "defined(__x86_64__)"}

{-| Any system with the common C library layout; the base the others vary. -}
commonPlatform :: DesktopPlatform
commonPlatform = DesktopPlatform
  { platformSystem = ""
  , platformCondition = "1"
  , platformLinkFlags = ["-lm", "-pthread"]
  , platformLoaderFlags = []
  , platformSuffix = ""
  , platformSplits = True
  }

linuxGlibc, linuxMusl, macOS, windows :: DesktopPlatform
-- A foreign block naming the C library reaches the program's own symbols;
-- Linux exports them only when asked.
linuxGlibc = commonPlatform
  { platformSystem = "linux"
  , platformCondition = "defined(__linux__) && !defined(__ANDROID__) && defined(__GLIBC__)"
  , platformLoaderFlags = ["-ldl", "-rdynamic"]
  }
linuxMusl = linuxGlibc
  { platformCondition = "defined(__linux__) && !defined(__ANDROID__) && !defined(__GLIBC__)" }
macOS = commonPlatform
  { platformSystem = "darwin"
  , platformCondition = "defined(__APPLE__) && defined(__ENVIRONMENT_MAC_OS_X_VERSION_MIN_REQUIRED__)"
  }
windows = commonPlatform
  { platformSystem = "mingw32"
  , platformCondition = "defined(_WIN32)"
  , platformLinkFlags = []
  , platformSuffix = ".exe"
  , platformSplits = False
  }

desktopTargets :: Map Text DesktopTarget
desktopTargets = Map.fromList
  [ (triple, DesktopTarget triple arch platform)
  | (triple, arch, platform) <-
      [ ("aarch64-apple-darwin", arm64, macOS)
      , ("aarch64-linux-gnu", arm64, linuxGlibc)
      , ("aarch64-linux-musl", arm64, linuxMusl)
      , ("aarch64-w64-mingw32", arm64, windows)
      , ("x86_64-apple-darwin", x86_64, macOS)
      , ("x86_64-linux-gnu", x86_64, linuxGlibc)
      , ("x86_64-linux-musl", x86_64, linuxMusl)
      , ("x86_64-w64-mingw32", x86_64, windows)
      ]
  ]

{-| Other spellings of the same targets. -}
tripleAliases :: Map Text Text
tripleAliases = Map.fromList
  [ ("aarch64-pc-windows-gnu", "aarch64-w64-mingw32")
  , ("aarch64-unknown-linux-gnu", "aarch64-linux-gnu")
  , ("aarch64-unknown-linux-musl", "aarch64-linux-musl")
  , ("arm64-apple-darwin", "aarch64-apple-darwin")
  , ("arm64-apple-macos", "aarch64-apple-darwin")
  , ("x86_64-apple-macos", "x86_64-apple-darwin")
  , ("x86_64-pc-linux-gnu", "x86_64-linux-gnu")
  , ("x86_64-pc-windows-gnu", "x86_64-w64-mingw32")
  , ("x86_64-unknown-linux-gnu", "x86_64-linux-gnu")
  , ("x86_64-unknown-linux-musl", "x86_64-linux-musl")
  ]

desktopTargetNamed :: Text -> Maybe DesktopTarget
desktopTargetNamed name = Map.lookup (Map.findWithDefault name name tripleAliases) desktopTargets

desktopTargetNames :: [Text]
desktopTargetNames = Map.keys desktopTargets

{-| The platform of the machine named by `system`, for a build that names no
    target. -}
hostPlatform :: String -> DesktopPlatform
hostPlatform system = Map.findWithDefault commonPlatform system hosts
 where
  hosts = Map.fromList [(platformSystem platform, platform) | platform <- [linuxGlibc, macOS, windows]]

{-| Lines ending a unit that refuse a compiler building for something else.
    They follow the unit's own headers, which name the C library. -}
desktopGuard :: DesktopTarget -> Text
desktopGuard target = Text.unlines
  [ "#if !(" <> platformCondition (desktopPlatform target) <> " && " <> archCondition (desktopArch target) <> ")"
  , "#error \"this C compiler does not build for " <> desktopTriple target <> "\""
  , "#endif"
  ]

{-| The compilers to look for, in order, each with the arguments that select
    the target, on a host of this system and architecture. -}
compilerCandidates :: String -> String -> DesktopTarget -> [(String, [String])]
compilerCandidates system machine target =
  [(Text.unpack (desktopTriple target) <> "-" <> tool, []) | tool <- ["gcc", "clang", "cc"]]
    <> [("cc", selection) | system == platformSystem (desktopPlatform target), Just selection <- [native]]
 where
  arch = archName (desktopArch target)
  native
    | system == "darwin" = Just ["-target", arch <> "-apple-macos" <> macOSMinimum]
    | machine == arch = Just []
    | otherwise = Nothing

{-| The first macOS release both architectures run. -}
macOSMinimum :: String
macOSMinimum = "11.0"
