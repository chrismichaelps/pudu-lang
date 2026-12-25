{-| @Repl.Lookup.Module — finds a name in everything a session has loaded -}
module Pudu.Repl.Lookup
  ( SessionWorld (..)
  , documented
  , functionsNamed
  , informed
  , instancesOf
  , writtenModule
  ) where

import Data.List (find, nub, sort)
import Data.Maybe (maybeToList)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Doc (DocEntry (..), DocIndex (..), entriesFor, renderEntryLinesWith)
import Pudu.Eval.Operator (builtinMethodNamesFor)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (moduleNameText, moduleQualifier)
import Pudu.Frontend.Syntax.Tree (Function (..), Import (..), Module (..))
import Pudu.Frontend.Syntax.Walk (WalkNode (FunctionNode), declarationNodes)
import Pudu.Repl.Authored (authoredTemplate)
import Pudu.Repl.ModuleText (ModuleText (..))
import Pudu.Repl.Describe (describeInstances, describeName, wiredInArity)
import Pudu.Source (Source)
import Pudu.Type (Scheme (..), Type (..), renderType)
import Pudu.Type.Check.Prelude (declareBuiltinConstructors)
import Pudu.Type.Env (CheckerProducts (..), evalChecker, runChecker)
import Pudu.Type.Marker (markerNames, satisfiesMarker)
import Pudu.Type.Value (NominalId (..))

{-| The session's own module, the modules it imports by name, and the
    documentation of all of them. -}
data SessionWorld = SessionWorld
  { worldSession :: !(Maybe Module)
  , worldModules :: ![(Text, Module)]
  , worldDocs :: !DocIndex
  {-| The text the session stands for, and each imported module's, by name. -}
  , worldSource :: !Source
  , worldTexts :: ![ModuleText]
  }

{-| What a written name asks about: the module it names, when it names one, and
    the name inside it. -}
data Target = Target !(Maybe Text) !Text

{-| Read `alias.name` and `Module.Path.name` against the session's imports. -}
targetOf :: SessionWorld -> Text -> Target
targetOf world written = case Text.breakOnEnd "." written of
  ("", name) -> Target Nothing name
  (qualified, name) ->
    let qualifier = Text.dropEnd 1 qualified
     in Target (Just (maybe qualifier importedAs (find ((== qualifier) . aliasOf) (importsOf world)))) name
 where
  aliasOf value =
    maybe (moduleQualifier (locatedValue (importModule value))) locatedValue (importAlias value)

{-| The module a name is written inside, when the name writes one. -}
writtenModule :: SessionWorld -> Text -> Maybe Text
writtenModule world written = case targetOf world written of
  Target owner _ -> owner

importsOf :: SessionWorld -> [Import]
importsOf world = foldMap (map locatedValue . moduleImports) (worldSession world)

importedAs :: Import -> Text
importedAs = moduleNameText . locatedValue . importModule

{-| The modules whose names a target may mean. A plain name reaches the session
    and the imports that list it: another module's private imports would answer
    for names the session cannot write. -}
reachable :: SessionWorld -> Target -> [Text]
reachable world (Target owner name) = case owner of
  Just moduleName -> [moduleName]
  Nothing -> [importedAs value | value <- importsOf world, name `elem` map locatedValue (importItems value)]

{-| `:doc`: the documentation of a name, or the type of one the compiler
    provides. -}
documented :: SessionWorld -> Text -> [Text]
documented world written
  | null entries = provided target
  | otherwise = concatMap (renderEntryLinesWith False) entries
 where
  target@(Target owner name) = targetOf world written
  modules = reachable world target <> [sessionName | Nothing <- [owner], sessionName <- sessionNames]
  sessionNames = moduleNameText . locatedValue . moduleName <$> maybeToList (worldSession world)
  entries = filter ((`elem` modules) . docModule) (entriesFor name (worldDocs world))

{-| Every function a written name may mean: the module it is in, or none for
    the session's own, and its name there. -}
functionsNamed :: SessionWorld -> Text -> [(Maybe Text, Text)]
functionsNamed world written =
  [ (found, name)
  | (found, value) <-
      [(Nothing, own) | Nothing <- [owner], own <- maybeToList (worldSession world)]
        <> [(Just named, value) | (named, value) <- worldModules world, named `elem` reachable world target]
  , declares value
  ]
 where
  target@(Target owner name) = targetOf world written
  declares value = or
    [ locatedValue (functionName function) == name
    | declaration <- moduleDeclarations value
    , FunctionNode function <- declarationNodes declaration
    ]

{-| `:info`: a declaration and the implementations of it in every loaded
    module, or what the compiler provides under the name. -}
informed :: SessionWorld -> Text -> [Text]
informed world written = case concatMap (`describeName` name) searched <> templates of
  [] -> provided target
  found -> nub (found <> [line | Nothing <- [owner], line <- provided target])
 where
  target@(Target owner name) = targetOf world written
  own = [value | Nothing <- [owner], value <- maybeToList (worldSession world)]
  templates = concatMap (`authoredTemplate` name)
    ([worldSource world | Nothing <- [owner]]
      <> [source | ModuleText named source <- worldTexts world, named `elem` reachable world target])
  searched = own <> [value | (named, value) <- worldModules world, named `elem` reachable world target]

{-| `:instances`: every implementation in the loaded modules, and the markers
    the compiler grants a type it provides. -}
instancesOf :: SessionWorld -> Text -> [Text]
instancesOf world written = markers <> own <> imported
 where
  Target _ name = targetOf world written
  own = concat [describeInstances value name | value <- maybeToList (worldSession world)]
  imported = sort
    [ line <> " -- " <> named
    | (named, value) <- worldModules world
    , line <- describeInstances value name
    ]
  markers =
    [ "impl " <> marker <> " for " <> name <> providedMark
    | Just 0 <- [wiredInArity name]
    , marker <- markerNames
    , evalChecker (satisfiesMarker (NominalId Nothing marker) (NominalType (NominalId Nothing name) []))
    ]

{-| A name the compiler provides: a value with the type the checker gives it, or
    a type with its cases and methods. -}
provided :: Target -> [Text]
provided (Target (Just _) _) = []
provided (Target Nothing name) = value <> cases <> methods
 where
  value =
    [ name <> " :: " <> renderType (schemeType scheme) <> providedMark
    | Just scheme <- [lookup name providedValues]
    ]
  cases =
    [ "  " <> label <> " :: " <> renderType (schemeType scheme)
    | (label, scheme) <- providedValues
    , Text.any (`elem` ['A' .. 'Z']) (Text.take 1 label)
    , makes (schemeType scheme) == Just name
    ]
  methods = case wiredInArity name of
    Nothing -> []
    Just _ -> ["  methods: " <> Text.intercalate ", " (sort (builtinMethodNamesFor name))]
  makes made = case made of
    FunctionTypeValue _ _ result -> makes result
    NominalType owner _ | nominalModule owner == Nothing -> Just (nominalName owner)
    _ -> Nothing

{-| Every value the checker binds before a program declares anything. -}
providedValues :: [(Text, Scheme)]
providedValues = producedSchemes (runChecker declareBuiltinConstructors)

providedMark :: Text
providedMark = " -- provided by the compiler"
