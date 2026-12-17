{-# LANGUAGE OverloadedStrings #-}

{-| @Pudu.Cli.Banner — pixelated Pudu "P" brand mark, startup reveal animation, and styled CLI help -}
module Pudu.Cli.Banner
  ( renderLogo
  , renderHelp
  , printHelp
  , printReplBanner
  ) where

import Control.Concurrent (threadDelay)
import Control.Exception (bracket_)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import System.IO (hFlush, hIsTerminalDevice, stdin, stdout)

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

type Rgb = (Int, Int, Int)

-- | Official Pudu "P" RGB values sampled from website/public/assets/pudu-lang-full-logo.png.
topRgb :: Rgb
topRgb = (103, 134, 252)

botRgb :: Rgb
botRgb = (186, 221, 252)

ansiRgb :: Text -> Rgb -> Text
ansiRgb prefix (r, g, b) =
  prefix <> Text.pack (show r) <> ";" <> Text.pack (show g) <> ";" <> Text.pack (show b) <> "m"

fgRgb :: Rgb -> Text
fgRgb = ansiRgb "\ESC[38;2;"

bgRgb :: Rgb -> Text
bgRgb = ansiRgb "\ESC[48;2;"

fgTop :: Text
fgTop = fgRgb topRgb

fgBoldWhite :: Text
fgBoldWhite = "\ESC[1;97m"

fgDim :: Text
fgDim = "\ESC[2;37m"

fgSection :: Text
fgSection = "\ESC[1;38;2;103;134;252m"

fgCmd :: Text
fgCmd = fgRgb botRgb

ansiReset :: Text
ansiReset = "\ESC[0m"

baseRgb :: Char -> Maybe Rgb
baseRgb 'T' = Just topRgb
baseRgb 'B' = Just botRgb
baseRgb _   = Nothing

clampByte :: Int -> Int
clampByte n = max 0 (min 255 n)

-- | Blend a pixel toward a bright specular shimmer along the reveal wave front.
shadeRgb :: Int -> Int -> Rgb -> Rgb
shadeRgb diag wave (r, g, b)
  | diag == wave || diag == wave - 1 =
      (clampByte (r + 52), clampByte (g + 42), clampByte (b + 16))
  | diag == wave - 2 =
      (clampByte (r + 22), clampByte (g + 18), clampByte (b + 8))
  | otherwise = (r, g, b)

pixelAt :: Int -> Int -> Int -> Char -> Maybe Rgb
pixelAt wave row col ch =
  let diag = col + (row `div` 2)
  in if diag > wave
       then Nothing
       else fmap (shadeRgb diag wave) (baseRgb ch)

renderPixelCell :: Bool -> Maybe Rgb -> Maybe Rgb -> Text
renderPixelCell _ Nothing Nothing = " "
renderPixelCell False (Just _) Nothing = "▀"
renderPixelCell False Nothing (Just _) = "▄"
renderPixelCell False (Just _) (Just _) = "█"
renderPixelCell True (Just t) Nothing = fgRgb t <> "▀" <> ansiReset
renderPixelCell True Nothing (Just b) = fgRgb b <> "▄" <> ansiReset
renderPixelCell True (Just t) (Just b)
  | t == b    = fgRgb t <> "█" <> ansiReset
  | otherwise = fgRgb t <> bgRgb b <> "▀" <> ansiReset

pairRows :: [a] -> [(a, a)]
pairRows (a : b : rest) = (a, b) : pairRows rest
pairRows _ = []

renderLogoFrame :: Bool -> Int -> [Text]
renderLogoFrame useColor wave =
  [ Text.concat
      [ renderPixelCell
          useColor
          (pixelAt wave (pairIdx * 2) col topCh)
          (pixelAt wave (pairIdx * 2 + 1) col botCh)
      | (col, (topCh, botCh)) <- zip [0 ..] (zip topRow botRow)
      ]
  | (pairIdx, (topRow, botRow)) <- zip [0 ..] (pairRows puduGrid)
  ]

-- | Render the resting 7-row half-block pixelated Pudu "P" mark.
renderLogo :: Bool -> [Text]
renderLogo useColor = renderLogoFrame useColor 99

paint :: Bool -> Text -> Text -> Text
paint False _ text = text
paint True code text = code <> text <> ansiReset

sectionHeader :: Bool -> Text -> Text
sectionHeader useColor title = paint useColor fgSection title

cmdRow :: Bool -> Text -> Text -> Text
cmdRow useColor cmd desc =
  "  " <> paint useColor fgCmd (Text.justifyLeft 30 ' ' cmd) <> " " <> desc

headerLinesFor :: Bool -> Int -> Text -> [Text]
headerLinesFor useColor wave version =
  let logo = renderLogoFrame useColor wave
      title =
        paint useColor fgBoldWhite "Pudu"
          <> " "
          <> paint useColor fgTop ("v" <> version)
      tagline = paint useColor fgDim "Fast, safe, expressive programming language"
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
  in zipWith (\l r -> "  " <> l <> "   " <> r) logo sideInfo

commandSections :: Bool -> [Text]
commandSections useColor =
  [ ""
  , sectionHeader useColor "Run & Build"
  , cmdRow useColor "pudu [repl] [file]" "start the puduci interactive session"
  , cmdRow useColor "pudu check <file>..." "compile files and report diagnostics"
  , cmdRow useColor "pudu run [--confined|--watch] <file>" "compile and execute main"
  , cmdRow useColor "pudu build <file> [-o name]" "write a standalone bundled executable"
  , cmdRow useColor "pudu build <file> --native" "compile to a native C11 executable"
  , cmdRow useColor "pudu build <file> --native --target <platform>" "static library for an iOS host application"
  , cmdRow useColor "pudu build <file> --runtime <path>" "attach to another runtime of the same version"
  , cmdRow useColor "pudu doctor --native" "report the native toolchain against the platform ledger"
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

-- | Render the static Pudu CLI help screen with pixelated "P" logo and grouped commands.
renderHelp :: Bool -> Text -> [Text]
renderHelp useColor version =
  [""] <> headerLinesFor useColor 99 version <> commandSections useColor

-- | Print the CLI help screen, playing a snappy ~210ms diagonal pixel-reveal animation
-- of the pixelated "P" logo when running interactively with color enabled.
printHelp :: Bool -> Bool -> Text -> IO ()
printHelp useColor animate version = do
  isTty <- hIsTerminalDevice stdout
  if not (useColor && animate && isTty)
    then mapM_ TextIO.putStrLn (renderHelp (useColor && isTty) version)
    else do
      let waves = [2, 6, 10, 14, 18, 22, 99]
          drawFrame isFirst w = do
            if isFirst
              then TextIO.putStrLn ""
              else TextIO.putStr "\ESC[7A\r"
            mapM_ TextIO.putStrLn (headerLinesFor True w version)
            hFlush stdout
      bracket_
        (TextIO.putStr "\ESC[?25l" >> hFlush stdout)
        (TextIO.putStr "\ESC[?25h" >> hFlush stdout)
        (sequence_
          [ do drawFrame (idx == (0 :: Int)) w
               if w < 99 then threadDelay 32000 else pure ()
          | (idx, w) <- zip [0 ..] waves
          ])
      mapM_ TextIO.putStrLn (commandSections True)
      hFlush stdout

-- | Print the interactive REPL welcome banner with the animated pixelated "P" mark.
printReplBanner :: Bool -> Bool -> Text -> IO ()
printReplBanner useColor animate version = do
  inTty <- hIsTerminalDevice stdin
  outTty <- hIsTerminalDevice stdout
  let isTty = inTty && outTty
      color = useColor && isTty
      sideInfo =
        [ paint color fgBoldWhite "puduci" <> " " <> paint color fgTop ("v" <> version)
        , paint color fgDim "Pudu interactive session"
        , paint color fgDim (Text.replicate 42 "─")
        , paint color fgCmd ":?          " <> paint color fgDim "show commands"
        , paint color fgCmd ":load <f>   " <> paint color fgDim "load a .pudu module"
        , paint color fgCmd ":type <e>   " <> paint color fgDim "inspect expression type"
        , paint color fgCmd ":quit       " <> paint color fgDim "exit puduci"
        ]
      frameLines w =
        zipWith (\l r -> "  " <> l <> "   " <> r) (renderLogoFrame color w) sideInfo
  if not (color && animate)
    then do
      TextIO.putStrLn ""
      mapM_ TextIO.putStrLn (frameLines 99)
      TextIO.putStrLn ""
    else do
      let waves = [2, 6, 10, 14, 18, 22, 99]
          drawFrame isFirst w = do
            if isFirst
              then TextIO.putStrLn ""
              else TextIO.putStr "\ESC[7A\r"
            mapM_ TextIO.putStrLn (frameLines w)
            hFlush stdout
      bracket_
        (TextIO.putStr "\ESC[?25l" >> hFlush stdout)
        (TextIO.putStr "\ESC[?25h" >> hFlush stdout)
        (sequence_
          [ do drawFrame (idx == (0 :: Int)) w
               if w < 99 then threadDelay 32000 else pure ()
          | (idx, w) <- zip [0 ..] waves
          ])
      TextIO.putStrLn ""
      hFlush stdout
