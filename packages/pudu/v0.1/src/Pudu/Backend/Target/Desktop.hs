{-| @Pudu.Backend.Target.Desktop — the closed set of desktop targets a native
    executable is built for, named by triple.

    Each platform is one prebuilt record holding everything the toolchain
    varies by, so a build reads fields and never asks which platform it has.
    Pure: no process, path or environment.
-}
module Pudu.Backend.Target.Desktop
  ( CompilerCandidate (..)
  , DesktopArch (..)
  , DesktopPlatform (..)
  , DesktopTarget (..)
  , compilerCandidates
  , desktopTargetNamed
  , desktopTargetNames
  , hostCompiler
  , hostPlatform
  , targetDescriber
  , targetProbe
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

{-| A unit only a compiler building for the target accepts. It includes a
    library header, since that is what names the C library. -}
targetProbe :: DesktopTarget -> Text
targetProbe target = Text.unlines
  [ "#include <stdlib.h>"
  , "#if !(" <> platformCondition (desktopPlatform target) <> " && " <> archCondition (desktopArch target) <> ")"
  , "#error \"this C compiler does not build for " <> desktopTriple target <> "\""
  , "#endif"
  ]

{-| @Backend.Target.Desktop.CompilerCandidate — a compiler to look for, the
    arguments that select the target, and the tool that describes the
    libraries it links. -}
data CompilerCandidate = CompilerCandidate
  { candidateName :: !String
  , candidateSelection :: ![String]
  , candidateDescriber :: !String
  }
  deriving stock (Eq, Show)

{-| The machine's own compiler, building for that machine. -}
hostCompiler :: CompilerCandidate
hostCompiler = CompilerCandidate{candidateName = "cc", candidateSelection = [], candidateDescriber = "pkg-config"}

{-| The tool describing the libraries installed for a target. -}
targetDescriber :: DesktopTarget -> String
targetDescriber target = Text.unpack (desktopTriple target) <> "-pkg-config"

{-| The compilers to look for, in order, on a host of this system and
    architecture. The last may still build for another C library; the probe
    decides. -}
compilerCandidates :: String -> String -> DesktopTarget -> [CompilerCandidate]
compilerCandidates system machine target =
  [CompilerCandidate (Text.unpack (desktopTriple target) <> "-" <> tool) [] (targetDescriber target) | tool <- ["gcc", "clang", "cc"]]
    <> [candidate | system == platformSystem (desktopPlatform target), Just candidate <- [native]]
 where
  architecture = archName (desktopArch target)
  native
    | machine == architecture = Just hostCompiler{candidateSelection = selection}
    | system == "darwin" = Just hostCompiler{candidateSelection = selection, candidateDescriber = targetDescriber target}
    | otherwise = Nothing
  selection = if system == "darwin" then ["-target", architecture <> "-apple-macos" <> macOSMinimum] else []

{-| The first macOS release both architectures run. -}
macOSMinimum :: String
macOSMinimum = "11.0"
