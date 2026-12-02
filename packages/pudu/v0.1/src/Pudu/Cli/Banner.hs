{-# LANGUAGE OverloadedStrings #-}

{-| @Pudu.Cli.Banner — pixelated Pudu "P" brand mark and styled CLI help -}
module Pudu.Cli.Banner
  ( renderLogo
  , renderHelp
  ) where

import Data.Text (Text)
import qualified Data.Text as Text

-- | Exact 14x14 pixel mask sampled from website/public/assets/pudu-lang-full-logo.png.
-- 'T' is the top rounded pill (#6786FC), 'B' is the sky-blue stem (#BADDFC), '.' is transparent.
puduGrid :: [String]
puduGrid =
  [ "..TTTTTTTTTT.."
  , ".TTTTTTTTTTTT."
  , "TTTTTTTTTTTTTT"
  , "TTTTTTTTTTTTTT"
  , "TTTTTTTTTTTTTT"
  , "TTTTTTTTTTTTT."
  , "BBBBBB........"
  , "BBBBBB........"
  , "BBBBBB........"
  , "BBBBBB........"
  , "BBBBBB........"
  , "BBBBBB........"
  , "BBBBB........."
  , "BBBB.........."
  ]

-- | ANSI 24-bit TrueColor escapes matching the official Pudu logo palette.
fgTop :: Text
fgTop = "\ESC[38;2;103;134;252m"

fgBot :: Text
fgBot = "\ESC[38;2;186;221;252m"

bgTop :: Text
bgTop = "\ESC[48;2;103;134;252m"

bgBot :: Text
bgBot = "\ESC[48;2;186;221;252m"

fgBoldWhite :: Text
fgBoldWhite = "\ESC[1;97m"

fgDim :: Text
fgDim = "\ESC[2;37m"

fgSection :: Text
fgSection = "\ESC[1;38;2;103;134;252m"

fgCmd :: Text
fgCmd = "\ESC[38;2;186;221;252m"

ansiReset :: Text
ansiReset = "\ESC[0m"

colorFg :: Char -> Text
colorFg 'T' = fgTop
colorFg 'B' = fgBot
colorFg _   = ""

colorBg :: Char -> Text
colorBg 'T' = bgTop
colorBg 'B' = bgBot
colorBg _   = ""

renderCell :: Bool -> Char -> Char -> Text
renderCell _ '.' '.' = " "
renderCell False _ '.' = "▀"
renderCell False '.' _ = "▄"
renderCell False _ _   = "█"
renderCell True top '.' = colorFg top <> "▀" <> ansiReset
renderCell True '.' bot = colorFg bot <> "▄" <> ansiReset
renderCell True top bot
  | top == bot = colorFg top <> "█" <> ansiReset
  | otherwise  = colorFg top <> colorBg bot <> "▀" <> ansiReset

pairRows :: [a] -> [(a, a)]
pairRows (a : b : rest) = (a, b) : pairRows rest
pairRows _ = []

-- | Render the 7-row half-block pixelated Pudu "P" mark.
renderLogo :: Bool -> [Text]
renderLogo useColor =
  [ Text.concat (zipWith (renderCell useColor) topRow botRow)
  | (topRow, botRow) <- pairRows puduGrid
  ]

paint :: Bool -> Text -> Text -> Text
paint False _ text = text
paint True code text = code <> text <> ansiReset

sectionHeader :: Bool -> Text -> Text
sectionHeader useColor title = paint useColor fgSection title

cmdRow :: Bool -> Text -> Text -> Text
cmdRow useColor cmd desc =
  "  " <> paint useColor fgCmd (Text.justifyLeft 30 ' ' cmd) <> " " <> desc

-- | Render the full Pudu CLI help screen with pixelated "P" logo and grouped commands.
renderHelp :: Bool -> Text -> [Text]
renderHelp useColor version =
  let logo = renderLogo useColor
      title =
        paint useColor fgBoldWhite "Pudu"
          <> " "
          <> paint useColor fgTop ("v" <> version)
      tagline = paint useColor fgDim "Fast, safe, native & desktop programming language"
      rule = paint useColor fgDim (Text.replicate 50 "─")
      quick1 = paint useColor fgCmd "pudu run <file>" <> paint useColor fgDim "          compile and run a program"
      quick2 = paint useColor fgCmd "pudu build <file> --native" <> paint useColor fgDim " compile to native C11 binary"
      quick3 = paint useColor fgCmd "pudu desktop <cmd>" <> paint useColor fgDim "       build & bundle WebView apps"
      quick4 = paint useColor fgCmd "pudu repl" <> paint useColor fgDim "                start interactive puduci"
      sideInfo =
        [ title
        , tagline
        , rule
        , quick1
        , quick2
        , quick3
        , quick4
        ]
      headerLines =
        zipWith (\l r -> "  " <> l <> "   " <> r) logo sideInfo
  in [""]
       <> headerLines
       <> [ ""
          , sectionHeader useColor "Run & Build"
          , cmdRow useColor "pudu [repl] [file]" "start the puduci interactive session"
          , cmdRow useColor "pudu check <file>..." "compile files and report diagnostics"
          , cmdRow useColor "pudu run [--confined|--watch] <file>" "compile and execute main"
          , cmdRow useColor "pudu build <file> [-o name]" "write a standalone bundled executable"
          , cmdRow useColor "pudu build <file> --native" "compile to a native C11 executable"
          , cmdRow useColor "pudu test [path]..." "discover and execute test fixtures"
          , cmdRow useColor "pudu explain <file>" "run a program and report execution cost"
          , ""
          , sectionHeader useColor "Desktop"
          , cmdRow useColor "pudu desktop init <dir>" "scaffold a new Pudu Desktop WebView app"
          , cmdRow useColor "pudu desktop dev" "run with hot reload, CSS swap & DevTools"
          , cmdRow useColor "pudu desktop types" "generate strict TypeScript IPC bindings"
          , cmdRow useColor "pudu desktop build | bundle" "package .app, .dmg, .deb, .rpm, AppImage, NSIS, MSI"
          , cmdRow useColor "pudu desktop keygen|sign|delta|manifest" "sign and publish Ed25519 delta updates"
          , ""
          , sectionHeader useColor "Packages & Release"
          , cmdRow useColor "pudu init [path] [--lib]" "initialize an application or library"
          , cmdRow useColor "pudu install | uninstall" "manage pudu.toml & pudu.lock dependencies"
          , cmdRow useColor "pudu update | upgrade" "refresh or raise locked dependencies"
          , cmdRow useColor "pudu deps | tree" "list dependencies or render dependency tree"
          , cmdRow useColor "pudu login | logout | whoami" "manage GitHub release identity"
          , cmdRow useColor "pudu release <version>" "tag and publish a package release"
          , ""
          , sectionHeader useColor "Tools & Docs"
          , cmdRow useColor "pudu fmt [--check|--stdout] <path>..." "format Pudu source files"
          , cmdRow useColor "pudu lint [--json|--fix] <path>..." "analyze Pudu files or directories"
          , cmdRow useColor "pudu doc [--json|--html] <file>..." "generate searchable API documentation"
          , cmdRow useColor "pudu search <query> [file]..." "search published packages or type shapes"
          , cmdRow useColor "pudu expand <file>" "print derive-generated implementations"
          , cmdRow useColor "pudu api --json <file>..." "emit public API identities"
          , cmdRow useColor "pudu lsp" "speak the Language Server Protocol over stdio"
          , cmdRow useColor "pudu version | help" "print version or this help screen"
          , ""
          ]
