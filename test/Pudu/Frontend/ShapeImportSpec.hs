{-| @Test.Frontend.ShapeImportSpec — a shape-bounded function keeps its meaning
    in the modules that import it -}
module Pudu.Frontend.ShapeImportSpec
  ( shapeImportProperties
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Program (ProgramResult (..), compileProgramSourceOver)
import Pudu.Compiler.Program.Common (runEntry)
import Pudu.Diagnostic (Diagnostic, diagnosticCode, diagnosticCodeText, diagnosticMessage)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, property, (===))

shapeImportProperties :: [(String, IO Property)]
shapeImportProperties =
  [ ("a copy of an imported shape-bounded function warns of nothing its author could not see", testImportedShadow)
  , ("an imported shape-bounded function is found by every import form", testImportForms)
  , ("an imported shape-bounded function reads the names of its own module", testImportedNames)
  , ("an exported shape-bounded function reaches only what importers may read", testExportedReach)
  , ("an imported shape-bounded type is the type it is where it is declared", testImportedTypes)
  , ("an imported shape-bounded function runs as it does where it is declared", testImportedRun)
  ]

root :: FilePath
root = "/tmp/pudu-shape-import-overlay"

library :: [Text]
library =
  [ "module Lib"
  , "import Std.List as List"
  , "export const LIMIT: Int = 3"
  , "export type Color = Red | Green(Int)"
  , "export type Point = { x: Int, shout: fn(Str) -> Str }"
  , "export trait Tag { fn tag(self: &Self) -> Str }"
  , "export fn shout(text: Str) -> Str { \"{text}!\" }"
  , "export fn nameOf[T extends { name: Str }](value: T) -> Str { shout(value.name) }"
  , "export fn twice[T extends { name: Str }](value: T) -> Str { nameOf[T](value) }"
  , "export fn rebound[T extends { name: Str }](value: T) -> Str { let shout = shout(value.name)"
  , "  shout }"
  , "export fn count[T extends { name: Str }](values: Array[T]) -> Int { List.length[T](&values) }"
  , "export fn colour[T extends { age: Int }](value: T) -> Color { if value.age > LIMIT { Green(value.age) } else { Color.Red } }"
  , "export fn made[T extends { age: Int }](value: T) -> Point { Point{x: value.age, shout} }"
  , "export fn read[T extends { held: Color }](value: T) -> Int { match value.held { case Red => 0 case Color.Green(n) => n } }"
  , "export fn tagged[T extends { name: Str }](value: T) -> Str where T: Tag { value.tag() }"
  , "export fn down[T extends { age: Int }](value: T, left: Int = LIMIT) -> Int { if left == 0 { value.age } else { down[T](value, left - 1) } }"
  , "export template Marked[T] { { item: T, tag: dynamic Tag } }"
  , "export type Named = { name: Str }"
  , "export type Box[T extends { name: Str }] = { item: T, color: Color, more: Array[Point] }"
  , "export type Kept[T extends Named] = { item: T }"
  , "export type Either[T extends { name: Str }] = One(T) | Many(Array[T], Color)"
  , "export type Row[T extends { name: Str }] extends Named = { item: T }"
  , "export type Inner[T extends { name: Str }] = T extends { name: infer K } ? { held: K } : { none: Int }"
  , "export fn boxed[T extends { name: Str }](box: Kept[T]) -> Str { shout(box.item.name) }"
  , "export fn said[T extends { name: Str }](value: T) { print(value.name) }"
  ]

user :: Text
user = "type User = { name: Str, age: Int }"

found :: [Text] -> [Text] -> IO [Diagnostic]
found lib written = do
  source <- newSource (SourceName "Root.pudu") (Text.unlines written)
  programDiagnostics <$> compileProgramSourceOver (Map.singleton (root <> "/Lib.pudu") (Text.unlines lib)) root source

judged :: [(String, [Text], [Text])] -> IO Property
judged cases = conjoin <$> mapM one cases
 where
  one (label, written, expected) = do
    diagnostics <- found library ("module Root" : written)
    pure (counterexample (label <> show (map diagnosticMessage diagnostics))
      (filter (/= shadowing) (codesOf diagnostics) === expected))
  shadowing = "W2001"

codesOf :: [Diagnostic] -> [Text]
codesOf = map (diagnosticCodeText . diagnosticCode)

testImportForms :: IO Property
testImportForms = judged
  [ ("a selected name", ["import Lib {nameOf}", user, "fn run(u: User) -> Str { nameOf[User](u) }"], [])
  , ("a module", ["import Lib", user, "fn run(u: User) -> Str { Lib.nameOf[User](u) }"], [])
  , ("an alias", ["import Lib as L", user, "fn run(u: User) -> Str { if true { L.nameOf[User](u) } else { \"\" } }"], [])
  , ("beside other names", ["import Lib {nameOf, shout}", user, "fn run(u: User) -> Str { shout(nameOf[User](u)) }"], [])
  , ("a value", ["import Lib as L", user, "fn run(u: User) -> Str { let f = L.nameOf[User]", "  f(u) }"], [])
  , ("a type of another module", ["import Lib as L", "fn run(p: L.Point) -> Int { idOf[L.Point](p) }", "fn idOf[T extends { x: Int }](p: T) -> Int { p.x }"], [])
  , ("a local shape-bounded function", ["import Lib {nameOf}", user
      , "fn both[T extends { name: Str }](value: T) -> Str { nameOf[T](value) }", "fn run(u: User) -> Str { both[User](u) }"], [])
  , ("without its type argument", ["import Lib as L", user, "fn run(u: User) -> Str { L.nameOf(u) }"], ["E1072"])
  , ("a type without the shape", ["import Lib as L", "type Age = { age: Int }", "fn run(a: Age) -> Str { L.nameOf[Age](a) }"], ["E1072"])
  , ("an import nothing uses", ["import Lib as L", "fn print(x: Str) -> Int { 1 }"], [])
  ]

testImportedNames :: IO Property
testImportedNames = judged
  [ ("names the importer also declares", ["import Lib as L", user, "fn shout(x: Int) -> Int { x }", "const LIMIT: Str = \"\""
      , "fn run(u: User) -> L.Color { let _ = shout(1)", "  let _ = LIMIT", "  let _ = L.twice[User](u)", "  L.colour[User](u) }"], [])
  , ("an import of the declaring module", ["import Lib as L", user, "fn run(us: Array[User]) -> Int { L.count[User](us) }"], [])
  , ("a record, its short field and a pattern", ["import Lib as L", user, "type Held = { held: L.Color }"
      , "fn run(u: User) -> Int { L.made[User](u).x + L.read[Held](Held{held: L.colour[User](u)}) }"], [])
  , ("a name bound again from itself", ["import Lib as L", user, "fn run(u: User) -> Str { L.rebound[User](u) }"], [])
  , ("a default and a recursive call", ["import Lib as L", user, "fn run(u: User) -> Int { L.down[User](u) }"], [])
  , ("a where clause", ["import Lib as L", user, "impl L.Tag for User { fn tag(self: &User) -> Str { self.name } }"
      , "fn run(u: User) -> Str { L.tagged[User](u) }"], [])
  , ("a trait an exported template names", ["import Lib {Marked}", "type M = Marked[Int]", "fn run(m: M) -> Str { m.tag.tag() }"], [])
  , ("a built-in name the importer hides", ["import Lib as L", user, "fn print(x: Str) -> Int { 1 }", "fn run(u: User) { L.said[User](u) }"], ["E1072"])
  ]

testImportedTypes :: IO Property
testImportedTypes = judged
  [ ("a selected name", ["import Lib {Box}", user, "type Held = Box[User]", "fn run(h: Held) -> Str { h.item.name }"], [])
  , ("an alias, where a type is written", ["import Lib as L", user, "fn run(h: L.Box[User]) -> Str { h.item.name }"], [])
  , ("names the importer also declares", ["import Lib as L", user, "type Color = { depth: Int }", "type Point = Int"
      , "type Held = L.Box[User]", "fn run(u: User) -> Held { Held{item: u, color: L.colour[User](u), more: []} }"], [])
  , ("a bound the module names", ["import Lib as L", user, "type Named = { other: Int }", "type Held = L.Kept[User]", "fn run(h: Held) -> Int { h.item.age }"], [])
  , ("a function that takes one", ["import Lib as L", user, "type Held = L.Kept[User]", "fn run(h: Held) -> Str { L.boxed[User](h) }"], [])
  , ("a sum", ["import Lib as L", user, "type Held = L.Either[User]", "fn run(h: Held) -> Int { match h { case One(u) => u.age case Many(us, _) => us.length() } }"], [])
  , ("a base of the module", ["import Lib as L", user, "type Held = L.Row[User]", "fn run(h: Held) -> Str { h.name + h.item.name }"], [])
  , ("a name its own types bind", ["import Lib as L", user, "type K = Int", "type Held = L.Inner[User]", "fn run(h: Held) -> Str { h.held }"], [])
  , ("beside other names", ["import Lib {Box, Color}", user, "type Held = Box[User]", "fn run(h: Held) -> Color { h.color }"], [])
  , ("a type without the shape", ["import Lib {Box}", "type Age = { age: Int }", "type Held = Box[Age]"], ["E1072"])
  ]

testImportedShadow :: IO Property
testImportedShadow = do
  diagnostics <- found
    ["module Lib", "export fn f[T extends { name: Str }](v: T) -> Str { let total = v.name", "  total }"]
    ["module Root", "import Lib", user, "fn total() -> Int { 1 }", "fn run(u: User) -> Str { Lib.f[User](u) }"]
  pure (codesOf diagnostics === [])

testExportedReach :: IO Property
testExportedReach = conjoin <$> mapM one
  [ ("a private function", ["fn hid(x: Str) -> Str { x }", "export fn f[T extends { name: Str }](v: T) -> Str { hid(v.name) }"], ["E1071"])
  , ("a private type", ["type Hid = { name: Str }", "export fn f[T extends { name: Str }](v: T) -> Str { let h = Hid{name: v.name}", "  h.name }"], ["E1071"])
  , ("a macro", ["macro same(e: expr) = e", "export fn f[T extends { name: Str }](v: T) -> Str { same!(v.name) }"], ["E1071"])
  , ("a private function a parameter hides", ["fn hid(x: Str) -> Str { x }", "export fn f[T extends { name: Str }](v: T, hid: fn(Str) -> Str) -> Str { hid(v.name) }"], ["W2001"])
  , ("a private type of a type", ["type Hid = { name: Str }", "export type B[T extends { name: Str }] = { item: T, held: Hid }"], ["E1071"])
  , ("a private bound of a type", ["type Hid = { name: Str }", "export type B[T extends Hid] = { item: T }"], ["E1071"])
  , ("a private type of a private one", ["type Hid = { name: Str }", "type B[T extends { name: Str }] = { item: T, held: Hid }"], [])
  , ("a private function of a private one", ["fn hid(x: Str) -> Str { x }", "fn f[T extends { name: Str }](v: T) -> Str { hid(v.name) }"], [])
  ]
 where
  one (label, lib, expected) = do
    diagnostics <- found ("module Lib" : lib) ["module Root", "import Lib"]
    pure (counterexample (label <> show (map diagnosticMessage diagnostics)) (codesOf diagnostics === expected))

testImportedRun :: IO Property
testImportedRun = do
  answer <- runEntry "test-fixtures/shapeimport/Main.pudu"
  pure (counterexample (show answer) (property (answer == Just "\"Ana! Ana! 9 3 user Ana 9\"")))
