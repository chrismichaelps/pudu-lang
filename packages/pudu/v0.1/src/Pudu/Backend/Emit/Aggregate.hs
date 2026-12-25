{-| @Pudu.Backend.Emit.Aggregate — owned cells, aggregate helper names, and
    the per-type tuple, record and sum helpers a program actually calls.

    Helper needs travel in the emitter's ordinary need set as `agg_make:X`,
    `agg_show:X`, `agg_equal:X`, `agg_compare:X` and `agg_name:X`, where X is
    the type's mangled name; a sum has one `agg_makeN:X` per variant.
    `aggregateSection` turns the ones it sees into C and reports which
    runtime parts those helpers lean on.

    A sum's box holds the variant's index in its first cell and the payload
    after it, so payload member i is cell i + 1. -}
module Pudu.Backend.Emit.Aggregate
  ( ownedType, ownedKinds, retained, released, cType, cellName, memberRender, memberComparable, isAggregate
  , aggregateHelper, aggregateNeed, aggregateTypes, aggregateSection
  ) where

import Control.Applicative ((<|>))
import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Backend.Emit.Cell
  ( aggregateHelper, aggregateNeed, cType, cellName, isAggregate, isDynamicBox, memberCompare, memberComparable
  , memberDisplay, memberEqual, memberRender, memberRuntimeKind, number, ownedType, released, retained )
import Pudu.Backend.Emit.Array (arrayHelpers)
import Pudu.Backend.Emit.CrossComparison (Comparison (..), crossHelpers, differentLayoutCall, payloadRank)
import Pudu.Backend.Emit.Keyed (mapHelpers, setHelpers, storeHelpers)
import Pudu.Backend.Emit.MultiMap (multiMapHelpers)
import Pudu.Backend.Emit.Range (rangeHelpers)
import Pudu.Backend.Emit.Bytes (bytesHelpers)
import Pudu.Backend.Emit.Handle (handleHelpers)
import Pudu.Backend.Emit.State (cString, cStringBytes)
import Pudu.Core (CoreClosureInfo (..), CoreLayout (..), CoreType (..), CoreVariant (..), coreTypeName, displayName)
import Pudu.Core.Closure (constructorIdentity, isTextMethod)
import Pudu.Core.Frame (FrameFunction (..), FrameModule (..), FrameSlot (..))
import Pudu.IntegerLiteral (IntegerKind (BigIntKind, ExactIntKind))

type Layouts = Map CoreType CoreLayout

{-| Every aggregate type a frame mentions, in first-seen order. Recursive
    types make "members first" impossible in general, so every helper is
    declared before any is defined. -}
aggregateTypes :: FrameModule -> [CoreType]
aggregateTypes source = reverse (snd (foldl' collect (Set.empty, []) slotTypes))
 where
  layouts = frameModuleLayouts source
  slotTypes = concat
    [ frameFunctionResult function : map frameSlotType (frameFunctionParameters function <> frameFunctionSlots function)
    | function <- frameModuleFunctions source ]
  collect acc@(seen, found) kind
    | Set.member kind seen || not (isAggregate kind) = acc
    | otherwise = foldl' collect (Set.insert kind seen, kind : found) (aggregateMembers layouts kind)

{-| Everything a value of the type can hold, every variant's payload for a sum. -}
aggregateMembers :: Layouts -> CoreType -> [CoreType]
aggregateMembers layouts kind = case (kind, Map.lookup kind layouts) of
  (CoreTupleType members, _) -> members
  (CoreArrayType element, _) -> [element]
  -- entries() answers (key, value) tuples, so a map's helpers need theirs.
  (CoreMapType key value, _) -> [key, value, CoreTupleType [key, value]]
  (CoreSetType member, _) -> [member]
  (CoreStoreType held, _) -> [held]
  (_, Just (CoreRecordLayout fields)) -> map snd fields
  (_, Just (CoreSumLayout variants)) -> concatMap (map snd . coreVariantFields) variants
  (_, Just (CoreClosureLayout entries)) -> concatMap (closureCaptures . snd) entries
  _ -> []

{-| Ownership kinds the frame engine switches on: 1 is text, then each
    aggregate type in `aggregateTypes` order. -}
ownedKinds :: [CoreType] -> [(CoreType, Int)]
ownedKinds tuples = (CoreTextType, 1) : (CoreIntegerType BigIntKind, 2) : (CoreDecimalType, 3) : (CoreIntegerType ExactIntKind, 4) : zip tuples [5 ..]

{-| The helpers the needs name, their own needs included, in an order where
    each comes after what it calls; and the runtime parts they use. Drop
    helpers are always written, since the frame engine releases every owned
    slot through them. -}
aggregateSection :: Map Text Int -> Layouts -> [CoreType] -> Set Text -> ([Text], Set Text)
aggregateSection identities layouts tuples needs = (concat prototypes <> concat chosen, runtime)
 where
  wanted = close (Set.fromList ([aggregateNeed "drop" kind | kind <- tuples]
    <> filter ("agg_" `Text.isPrefixOf`) (Set.toList needs)))
  close found =
    let next = Set.union found (Set.fromList (concat [helperNeeds name | name <- Set.toList found]))
     in if next == found then found else close next
  catalogueMap = Map.fromList catalogue
  helperNeeds name = filter ("agg_" `Text.isPrefixOf`) (maybe [] fst (Map.lookup name catalogueMap))
  selected = [(name, body) | (name, (_, body)) <- catalogue, Set.member name wanted]
  -- Every column-zero `static ... {` line is a signature, and a body may hold
  -- several; declaring them all first lets any helper call any other.
  prototypes = [[Text.dropEnd 2 line <> ";" | line <- body, signature line] | (_, body) <- selected]
  signature line = "static " `Text.isPrefixOf` line && " {" `Text.isSuffixOf` line && not (" = {" `Text.isSuffixOf` line)
  chosen = map snd selected
  runtime = Set.fromList (concat [filter (not . ("agg_" `Text.isPrefixOf`)) (fst entry)
    | (name, entry) <- catalogue, Set.member name wanted])
  catalogue = concat [helpers identities layouts kind | kind <- tuples] <> crossHelpers identities layouts crossPairs
  crossPairs =
    [ (left, right)
    | kind <- tuples, isDynamicBox kind, Just (CoreSumLayout variants) <- [Map.lookup kind layouts]
    , leftVariant <- variants, [(_, left)] <- [coreVariantFields leftVariant]
    , rightVariant <- variants, [(_, right)] <- [coreVariantFields rightVariant]
    , left /= right ]
    <> [(left, right) | kind <- tuples, Just (CoreClosureLayout entries) <- [Map.lookup kind layouts]
                      , (_, left, _, right) <- differentMethodCaptures entries]

differentMethodCaptures :: [(key, CoreClosureInfo)] -> [(key, CoreType, key, CoreType)]
differentMethodCaptures entries =
  [ (a, left, b, right)
  | members <- Map.elems sites
  , (left, leftKeys) <- Map.toList members, (right, rightKeys) <- Map.toList members, left /= right
  , a <- leftKeys, b <- rightKeys ]
 where
  sites = Map.fromListWith (Map.unionWith (<>))
    [(closureSite info, Map.singleton capture [key])
    | (key, info) <- entries, Just _ <- [closureMethod info], capture : _ <- [closureCaptures info]]

helpers :: Map Text Int -> Layouts -> CoreType -> [(Text, ([Text], [Text]))]
helpers identities layouts kind = case (kind, Map.lookup kind layouts) of
  (CoreTupleType members, _) -> helpersOf kind (zip (map (Text.pack . show) [0 :: Int ..]) members) Nothing
  (CoreRecordType name _, Just (CoreRecordLayout fields)) -> helpersOf kind fields (Just (displayName name)) <> multiMapHelpers kind fields
  (CoreSumType _ _, Just (CoreSumLayout variants)) -> sumHelpers kind variants
  (CoreArrayType element, _) -> arrayHelpers kind element
  (CoreMapType key value, _) -> mapHelpers kind key value
  (CoreSetType member, _) -> setHelpers kind member
  (CoreStoreType held, _) -> storeHelpers kind held
  (CoreRangeType, _) -> rangeHelpers kind
  (CoreBytesType, _) -> bytesHelpers kind
  (CoreHandleType _ name, _) -> handleHelpers kind name
  (CoreFunctionType _ _, Just (CoreClosureLayout entries)) -> closureHelpers kind
    [(identity, info) | (key, info) <- entries, Just identity <- [Map.lookup key identities]]
  _ -> []

{-| Closures: cell 0 is the function the closure runs, the captures follow.
    Drop and show switch on it. Two closures are equal when they were written
    in the same place, so equality compares sites rather than functions, the
    way the evaluator leaves captures out of a closure's identity. -}
closureHelpers :: CoreType -> [(Int, CoreClosureInfo)] -> [(Text, ([Text], [Text]))]
closureHelpers kind entries =
  [ (aggregateNeed "drop" kind, ([aggregateNeed "drop" member | (_, info) <- entries, member <- closureCaptures info, isAggregate member],
      [ "static void " <> aggregateHelper "drop" kind <> "(pudu_box *box) {"
      , "  if (box == NULL || !pudu_unshare(box->count)) return;"
      , "  switch (box->fields[0].scalar) {" ]
      <> concat [ ["    case " <> number identity <> ":"]
                  <> [ "      " <> released member (capture "box" position member) | (position, member) <- captures info, ownedType member ]
                  <> ["      break;"]
                | (identity, info) <- entries ]
      <> [ "    default: break;", "  }", "  free(box);", "}" ]))
  , (aggregateNeed "show" kind, (["text_literal"],
      [ "static pudu_text " <> aggregateHelper "show" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number identity <> ": return pudu_text_literal(" <> cString shown <> ", " <> number (cStringBytes shown) <> ");"
         | (identity, info) <- entries, let shown = closureText info ]
      <> [ "    default: return pudu_text_literal(\"\", 0);", "  }", "}" ]))
  , (aggregateNeed "name" kind, (["text_literal"],
      [ "static pudu_text " <> aggregateHelper "name" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number identity <> ": return pudu_text_literal(" <> cString kindName <> ", " <> number (cStringBytes kindName) <> ");"
         | (identity, info) <- entries
         , let kindName = case closureMethod info of
                 _ | Just (_, tag) <- constructorIdentity info -> tag
                 _ | Just special <- crossingKind info -> special
                 _ | isTask info -> "task"
                 _ | closureIsBuiltin info -> "builtin"
                 _ | isTextMethod info -> "text method"
                 Just receiver | builtInReceiver receiver -> methodKind receiver <> " method"
                 _ -> "function" ]
      <> [ "    default: return pudu_text_literal(\"\", 0);", "  }", "}" ]))
  , (aggregateNeed "comparable" kind, ([],
      [ "static int " <> aggregateHelper "comparable" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number identity <> ": return 1;"
         | (identity, info) <- entries, Just _ <- [fmap snd (constructorIdentity info) <|> crossingKind info] ]
      <> [ "    default: return 0;", "  }", "}" ]))
  , (aggregateNeed "compare" kind, ([aggregateNeed "rank" kind] <> [aggregateNeed "constructor_order" kind | not (null constructors)],
      [ "static int " <> aggregateHelper "compare" kind <> "(pudu_box *a, pudu_box *b) {"
      , "  int left = " <> aggregateHelper "rank" kind <> "(a);"
      , "  int right = " <> aggregateHelper "rank" kind <> "(b);" ]
      <> (if null constructors then [] else
         [ "  if (left == 8 && right == 8) {"
         , "    left = " <> aggregateHelper "constructor_order" kind <> "(a);"
         , "    right = " <> aggregateHelper "constructor_order" kind <> "(b);"
         , "  }" ])
      <> [ "  return (left > right) - (left < right);", "}" ]))
  , (aggregateNeed "rank" kind, ([],
      [ "static int " <> aggregateHelper "rank" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number identity <> ": return " <> number (closureRank info) <> ";" | (identity, info) <- entries ]
      <> [ "    default: return 10;", "  }", "}" ]))
  , (aggregateNeed "equal" kind, (concatMap snd crossEquality
      <> concat [snd (memberEqual receiver "" "") | (_, receiver) <- methodReceivers],
      [ "static int " <> aggregateHelper "site" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number identity <> ": return " <> number (siteNumber info) <> ";" | (identity, info) <- entries ]
      <> [ "    default: return -1;", "  }", "}"
         , "static int " <> aggregateHelper "equal" kind <> "(pudu_box *a, pudu_box *b) {"
         , "  if (" <> aggregateHelper "site" kind <> "(a) != " <> aggregateHelper "site" kind <> "(b)) return 0;" ]
      -- A method value also carries its receiver, and equal receivers are
      -- what make two of them equal.
      <> map fst crossEquality
      <> [ "  if (a->fields[0].scalar == " <> number identity <> ") return "
             <> fst (memberEqual receiver (capture "a" 0 receiver) (capture "b" 0 receiver)) <> ";"
         | (identity, receiver) <- methodReceivers ]
      <> [ "  return 1;", "}" ]))
  ] <>
  [ (aggregateNeed "constructor_order" kind, ([],
      [ "static int " <> aggregateHelper "constructor_order" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number identity <> ": return " <> number order <> ";"
         | (identity, key) <- constructors, Just order <- [Map.lookup key constructorOrder] ]
      <> [ "    default: return -1;", "  }", "}" ]))
  | not (null constructors) ] <>
  [ (aggregateNeed ("closure" <> number identity) kind, (concat [snd (retained member "") | (_, member) <- captures info],
      [ "static pudu_box *" <> aggregateHelper ("closure" <> number identity) kind <> "("
          <> (if null (captures info) then "void" else Text.intercalate ", " [cType member <> " m" <> number position | (position, member) <- captures info]) <> ") {"
      , "  pudu_box *box = pudu_box_new(" <> number (1 + length (captures info)) <> ");"
      , "  box->fields[0].scalar = " <> number identity <> ";" ]
      <> [ "  " <> capture "box" position member <> " = " <> fst (retained member ("m" <> number position)) <> ";" | (position, member) <- captures info ]
      <> [ "  return box;", "}" ]))
  | (identity, info) <- entries ]
 where
  methodReceivers = [(identity, member) | (identity, info) <- entries
                    , Just _ <- [closureMethod info], member : _ <- [closureCaptures info]]
  crossEquality =
    [ ("  if (a->fields[0].scalar == " <> number a <> " && b->fields[0].scalar == " <> number b <> ") return "
        <> answer <> ";", needs)
    | (a, left, b, right) <- differentMethodCaptures entries
    , let (answer, needs) = differentLayoutCall Equality left right (capture "a" 0 left) (capture "b" 0 right) ]
  crossingKind info
    | "$foreign:" `Text.isPrefixOf` closureSite info = Just "foreign function"
    | "$callback:" `Text.isPrefixOf` closureSite info = Just ("callback registration " <> closureDisplayName info)
    | "$unregister:" `Text.isPrefixOf` closureSite info = Just "callback unregister method"
    | otherwise = Nothing
  closureText info
    | Just (_, tag) <- constructorIdentity info = tag
    | "$foreign:" `Text.isPrefixOf` closureSite info = "<foreign " <> closureDisplayName info <> ">"
    | Just crossing <- crossingKind info = "<" <> crossing <> ">"
    | isTask info = closureDisplayName info
    | otherwise = "<" <> label info <> " " <> closureDisplayName info <> ">"
  captures info = zip [0 :: Int ..] (closureCaptures info)
  constructors = [(identity, key) | (identity, info) <- entries, Just key <- [constructorIdentity info]]
  constructorOrder = Map.fromAscList (zip (Map.keys (Map.fromList [(key, ()) | (_, key) <- constructors])) [0 :: Int ..])
  label info
    | closureIsBuiltin info = "builtin"
    | isTextMethod info = "method"
    | Just receiver <- closureMethod info, builtInReceiver receiver = methodKind receiver <> " method"
    | otherwise = "fn"
  capture box position member = box <> "->fields[" <> number (position + 1) <> "]." <> cellName member
  sites = foldr (\site found -> if site `elem` found then found else site : found) [] [closureSite info | (_, info) <- entries]
  siteNumber info = length (takeWhile (/= closureSite info) sites)

closureRank :: CoreClosureInfo -> Int
closureRank info
  | Just _ <- constructorIdentity info = 8
  | isTask info = 11
  | "$foreign:" `Text.isPrefixOf` site = 25
  | "$callback:" `Text.isPrefixOf` site || "$unregister:" `Text.isPrefixOf` site = 33
  | "$trait-method:" `Text.isPrefixOf` site = 32
  | closureIsBuiltin info = 12
  | isTextMethod info = 29
  | otherwise = case closureMethod info of
      Just CoreArrayType{} -> 13
      Just CoreTextType -> 14
      Just CoreCharType -> 15
      Just CoreMapType{} -> 19
      Just CoreSetType{} -> 20
      Just CoreBytesType -> 22
      Just CoreStoreType{} -> 24
      Just CoreRangeType -> 28
      _ -> 10
 where
  site = closureSite info

{-| Tuples and records: one shape, members in cells 0.. -}
helpersOf :: CoreType -> [(Text, CoreType)] -> Maybe Text -> [(Text, ([Text], [Text]))]
helpersOf kind labelled recordName =
  [ (aggregateNeed "drop" kind, ([aggregateNeed "drop" member | member <- members, isAggregate member],
      [ "static void " <> aggregateHelper "drop" kind <> "(pudu_box *box) {"
      , "  if (box == NULL || !pudu_unshare(box->count)) return;" ]
      <> [ "  " <> released member (field index member) | (index, member) <- indexed, ownedType member ]
      <> [ "  free(box);", "}" ]))
  , (aggregateNeed "make" kind, (concat [snd (retained member "") | member <- members],
      [ "static pudu_box *" <> aggregateHelper "make" kind <> "("
          <> (if null members then "void" else Text.intercalate ", " [cType member <> " m" <> number index | (index, member) <- indexed]) <> ") {"
      , "  pudu_box *box = pudu_box_new(" <> number (length members) <> ");" ]
      <> [ "  " <> field index member <> " = " <> fst (retained member ("m" <> number index)) <> ";" | (index, member) <- indexed ]
      <> [ "  return box;", "}" ]))
  , (aggregateNeed "show" kind, ("text_join" : concat [snd (memberRender member "") | member <- members],
      if null members
        then [ "static pudu_text " <> aggregateHelper "show" kind <> "(pudu_box *box) {"
             , "  (void)box;"
             , "  return pudu_text_join(" <> opening <> ", NULL, NULL, 0, \"" <> closing <> "\");", "}" ]
        else [ "static pudu_text " <> aggregateHelper "show" kind <> "(pudu_box *box) {"
             , "  pudu_text parts[" <> number (length members) <> "];"
             -- A Unit member renders without reading its cell.
             , "  (void)box;" ]
          <> [ "  parts[" <> number index <> "] = " <> fst (memberRender member (field index member)) <> ";" | (index, member) <- indexed ]
          <> [ "  return pudu_text_join(" <> opening <> ", " <> labels <> ", parts, " <> number (length members) <> ", \"" <> closing <> "\");", "}" ]))
  , (aggregateNeed "equal" kind, (concat [snd (memberEqual member "" "") | member <- members],
      [ "static int " <> aggregateHelper "equal" kind <> "(pudu_box *a, pudu_box *b) {"
      , if null members then "  (void)a; (void)b; return 1;"
          else "  return " <> Text.intercalate "\n    && " [fst (memberEqual member (on "a" index member) (on "b" index member)) | (index, member) <- indexed] <> ";"
      , "}" ]))
  , (aggregateNeed "comparable" kind, (concat [snd (memberComparable member "") | member <- members],
      [ "static int " <> aggregateHelper "comparable" kind <> "(pudu_box *box) {"
      , if not (any isAggregate members) then "  (void)box; return 1;"
          else "  return " <> Text.intercalate "\n    && " [fst (memberComparable member (field index member)) | (index, member) <- indexed, isAggregate member] <> ";"
      , "}" ]))
  , (aggregateNeed "compare" kind, (concat [snd (memberCompare member "" "") | member <- members],
      [ "/* compareValues: the first member that differs decides. */"
      , "static int " <> aggregateHelper "compare" kind <> "(pudu_box *a, pudu_box *b) {"
      -- Function members never decide an order, so a and b may go unread.
      , if null members then "  (void)a; (void)b;" else "  int order;\n  (void)a; (void)b;" ]
      <> concat [ [ "  order = " <> fst (memberCompare member (on "a" index member) (on "b" index member)) <> ";"
                  , "  if (order != 0) return order;" ] | (index, member) <- indexed ]
      <> [ "  return 0;", "}" ]))
  ]
 where
  members = map snd labelled
  indexed = zip [0 :: Int ..] members
  -- renderValue: (a, b) for a tuple, Name{x: a, y: b} for a record.
  (opening, labels, closing) = case recordName of
    Just name ->
      ( cString (name <> "{")
      , "(const char *const[]){" <> Text.intercalate ", " [cString (label <> ": ") | (label, _) <- labelled] <> "}"
      , "}" )
    Nothing -> ("\"(\"", "NULL", ")")
  field index member = on "box" index member
  on box index member = box <> "->fields[" <> number index <> "]." <> cellName member

sumHelpers :: CoreType -> [CoreVariant] -> [(Text, ([Text], [Text]))]
sumHelpers kind variants =
  [ (aggregateNeed "drop" kind, ([aggregateNeed "drop" member | member <- allMembers, isAggregate member],
      [ "static void " <> aggregateHelper "drop" kind <> "(pudu_box *box) {"
      , "  if (box == NULL || !pudu_unshare(box->count)) return;"
      , "  switch (box->fields[0].scalar) {" ]
      <> concat [ ["    case " <> number tag <> ":"]
                  <> [ "      " <> released member (payload "box" position member) | (position, member) <- members variant, ownedType member ]
                  <> ["      break;"]
                | (tag, variant) <- tagged ]
      <> [ "    default: break;", "  }", "  free(box);", "}" ]))
  -- Only a variant rendering several parts joins them: a payloadless one is
  -- its name and a dynamic one is the value it holds, and a trait nothing
  -- implements has no variant at all.
  , (aggregateNeed "show" kind, (["text_join" | any joins variants] <> ("text_literal" : concat [snd (memberRender member "") | member <- allMembers]),
      [ "static pudu_text " <> aggregateHelper "show" kind <> "(pudu_box *box) {"
      , "  pudu_text parts[" <> number (maximum (1 : [length (coreVariantFields variant) | variant <- variants])) <> "];"
      , "  switch (box->fields[0].scalar) {" ]
      <> concat [ showVariant tag variant | (tag, variant) <- tagged ]
      <> [ "    default: break;", "  }", "  (void)parts;", "  return pudu_text_literal(\"\", 0);", "}" ]))
  , (aggregateNeed "equal" kind, (concat [snd (memberEqual member "" "") | member <- allMembers] <> concatMap fst crossEqualities,
      [ "static int " <> aggregateHelper "equal" kind <> "(pudu_box *a, pudu_box *b) {"
      ] <> concatMap snd crossEqualities <>
      [ "  if (a->fields[0].scalar != b->fields[0].scalar) return 0;"
      , "  switch (a->fields[0].scalar) {" ]
      <> concat [ [ "    case " <> number tag <> ": return " <> conjunction variant <> ";" ] | (tag, variant) <- tagged ]
      <> [ "    default: return 1;", "  }", "}" ]))
  , (aggregateNeed "rank" kind, (rankNeeds,
      [ "static int " <> aggregateHelper "rank" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number tag <> ": return " <> rankOfVariant variant <> ";" | (tag, variant) <- tagged ]
      <> [ "    default: return 0;", "  }", "}" ]))
  , (aggregateNeed "compare" kind, (concat [snd (memberCompare member "" "") | member <- allMembers]
      <> concatMap fst crossOrders,
      [ "/* Compare the active shapes before nominal identities and payloads. */"
      , "static int " <> aggregateHelper "compare" kind <> "(pudu_box *a, pudu_box *b) {"
      , "  static const int rank[] = {" <> Text.intercalate ", " (if null tagged then ["0"] else [number (nameRank variant) | (_, variant) <- tagged]) <> "};"
      , "  int order;" ]
      <> concatMap snd crossOrders
      <> [ "  if (a->fields[0].scalar != b->fields[0].scalar) {" ]
      <> [ "    return rank[a->fields[0].scalar] < rank[b->fields[0].scalar] ? -1 : 1;"
         , "  }"
         , "  switch (a->fields[0].scalar) {" ]
      <> concat [ ["    case " <> number tag <> ":"]
                  <> concat [ [ "      order = " <> fst (memberCompare member (payload "a" position member) (payload "b" position member)) <> ";"
                              , "      if (order != 0) return order;" ] | (position, member) <- members variant ]
                  <> ["      return 0;"]
                | (tag, variant) <- tagged ]
      <> [ "    default: (void)order; return 0;", "  }", "}" ]))
  , (aggregateNeed "comparable" kind, (concat [snd (memberComparable member "") | member <- allMembers],
      [ "static int " <> aggregateHelper "comparable" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number tag <> ": return " <> (case [held | held@(_, member) <- members variant, isAggregate member] of
             [] -> "1"
             present -> Text.intercalate " && " [fst (memberComparable member (payload "box" position member)) | (position, member) <- present]) <> ";"
         | (tag, variant) <- tagged ]
      <> [ "    default: return 1;", "  }", "}" ]))
  , (aggregateNeed "name" kind, ("text_literal" : concatMap (snd . variantName) variants,
      [ "static pudu_text " <> aggregateHelper "name" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number tag <> ": return " <> fst (variantName variant) <> ";" | (tag, variant) <- tagged ]
      <> [ "    default: return pudu_text_literal(\"\", 0);", "  }", "}" ]))
  ] <>
  [ (aggregateNeed "display" kind, (["text_literal"] <> concat [snd (memberDisplay member "") | member <- allMembers],
      [ "static pudu_text " <> aggregateHelper "display" kind <> "(pudu_box *box) {"
      , "  switch (box->fields[0].scalar) {" ]
      <> [ "    case " <> number tag <> ": return " <> fst (memberDisplay member (payload "box" position member)) <> ";"
         | (tag, variant) <- tagged, [(position, member)] <- [members variant] ]
      <> [ "    default: return pudu_text_literal(\"\", 0);", "  }", "}" ]))
  | dynamic ] <>
  [ (aggregateNeed ("make" <> number tag) kind, (concat [snd (retained member "") | (_, member) <- members variant],
      [ "static pudu_box *" <> aggregateHelper ("make" <> number tag) kind <> "("
          <> (if null (members variant) then "void" else Text.intercalate ", " [cType member <> " m" <> number position | (position, member) <- members variant]) <> ") {"
      , "  pudu_box *box = pudu_box_new(" <> number (1 + length (members variant)) <> ");"
      , "  box->fields[0].scalar = " <> number tag <> ";" ]
      <> [ "  " <> payload "box" position member <> " = " <> fst (retained member ("m" <> number position)) <> ";" | (position, member) <- members variant ]
      <> [ "  return box;", "}" ]))
  | (tag, variant) <- tagged ]
 where
  tagged = zip [0 :: Int ..] variants
  dynamic = isDynamicBox kind
  crossOrders = crossCases Ordering memberCompare
  crossEqualities = crossCases Equality memberEqual
  crossCases comparison sameLayout =
    [ (needs, ["  if (a->fields[0].scalar == " <> number aTag <> " && b->fields[0].scalar == " <> number bTag <> ") return " <> value <> ";"])
    | dynamic, (aTag, aVariant) <- tagged, (bTag, bVariant) <- tagged, aTag /= bTag
    , [(aPosition, aKind)] <- [members aVariant]
    , [(bPosition, bKind)] <- [members bVariant]
    , let left = payload "a" aPosition aKind
          right = payload "b" bPosition bKind
          (value, needs) = if aKind == bKind then sameLayout aKind left right
            else differentLayoutCall comparison aKind bKind left right ]
  nameRank variant = length [() | other <- variants, orderKey other < orderKey variant]
  orderKey variant = (not dynamic && coreVariantRecord variant, coreVariantName variant)
  rankOfVariant variant = case members variant of
    [(position, member)] | dynamic -> fst (payloadRank member (payload "box" position member))
    _ -> if coreVariantRecord variant then "31" else "8"
  rankNeeds
    | dynamic = concat [snd (payloadRank member "") | member <- allMembers]
    | otherwise = []
  members variant = zip [0 :: Int ..] (map snd (coreVariantFields variant))
  allMembers = concatMap (map snd . coreVariantFields) variants
  payload box position member = box <> "->fields[" <> number (position + 1) <> "]." <> cellName member
  variantName variant = case members variant of
    [(position, member)] | dynamic -> memberRuntimeKind member (payload "box" position member)
    _ -> let name = coreVariantName variant
          in ("pudu_text_literal(" <> cString name <> ", " <> number (cStringBytes name) <> ")", [])
  conjunction variant = case members variant of
    [] -> "1"
    present -> Text.intercalate " && " [fst (memberEqual member (payload "a" position member) (payload "b" position member)) | (position, member) <- present]
  joins variant = case members variant of
    [] -> False
    [_] -> not dynamic
    _ -> True
  showVariant tag variant = case members variant of
    -- A dynamic value renders as the value it holds.
    [(position, member)] | dynamic ->
      [ "    case " <> number tag <> ": return " <> fst (memberRender member (payload "box" position member)) <> ";" ]
    [] -> [ "    case " <> number tag <> ": return pudu_text_literal(" <> cString (coreVariantName variant) <> ", "
              <> number (cStringBytes (coreVariantName variant)) <> ");" ]
    present ->
      [ "    case " <> number tag <> ":" ]
      <> [ "      parts[" <> number position <> "] = " <> fst (memberRender member (payload "box" position member)) <> ";" | (position, member) <- present ]
      <> [ "      return pudu_text_join(" <> opening <> ", " <> labels <> ", parts, " <> number (length present) <> ", " <> closing <> ");" ]
     where
      -- renderValue: Name(a, b), or Name{x: a} for a record variant.
      (opening, labels, closing)
        | coreVariantRecord variant =
            ( cString (coreVariantName variant <> "{")
            , "(const char *const[]){" <> Text.intercalate ", " [cString (label <> ": ") | (label, _) <- coreVariantFields variant] <> "}"
            , "\"}\"" )
        | otherwise = (cString (coreVariantName variant <> "("), "NULL", "\")\"")

{-| A method of one of these renders by its receiver's kind; a declared
    type's method renders as the function it is. -}
builtInReceiver :: CoreType -> Bool
builtInReceiver receiver = case receiver of
  CoreRecordType _ _ -> False
  CoreSumType _ _ -> False
  _ -> True

{-| What the interpreter calls a receiver when it names a method value. -}
methodKind :: CoreType -> Text
methodKind receiver = case receiver of
  CoreTextType -> "text"
  CoreArrayType _ -> "array"
  CoreMapType _ _ -> "map"
  CoreSetType _ -> "set"
  CoreStoreType _ -> "store"
  CoreRangeType -> "range"
  CoreCharType -> "character"
  CoreBytesType -> "byte"
  other -> coreTypeName other

{-| A task is shown under its own name, not as the function that carries it. -}
isTask :: CoreClosureInfo -> Bool
isTask info = "<task " `Text.isPrefixOf` closureDisplayName info
