{-| @Test.Compiler.Program.Eval.DataSpec — collection, memory buffer, flat map, and columnar vector evaluation -}
module Pudu.Compiler.Program.Eval.DataSpec
  ( testDataEvaluation
  ) where

import Pudu.Compiler.Program.Common (codes, runEntry)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

{-| Evaluates data structures, memory layout, flat hash table, and columnar vector programs. -}
testDataEvaluation :: IO Property
testDataEvaluation = do
  collections <- runEntry "test-fixtures/stdlib/UsesList.pudu"
  structures <- runEntry "test-fixtures/stdlib/UsesStructures.pudu"
  orderedMaps <- runEntry "test-fixtures/stdlib/UsesOrderedMaps.pudu"
  relationalMaps <- runEntry "test-fixtures/stdlib/UsesRelationalMaps.pudu"
  cacheAndTrie <- runEntry "test-fixtures/stdlib/UsesCacheAndTrie.pudu"
  graphEdges <- runEntry "test-fixtures/stdlib/UsesGraphEdges.pudu"
  hierarchies <- runEntry "test-fixtures/stdlib/UsesTree.pudu"
  keyed <- runEntry "test-fixtures/stdlib/UsesKeyed.pudu"
  keyedInvariants <- runEntry "test-fixtures/stdlib/KeyedInvariants.pudu"
  bitSetInvariants <- runEntry "test-fixtures/stdlib/UsesBitSet.pudu"
  buffers <- runEntry "test-fixtures/stdlib/UsesBuffer.pudu"
  mobileViews <- runEntry "test-fixtures/stdlib/UsesMobileView.pudu"
  mobileNative <- runEntry "test-fixtures/stdlib/UsesMobileNativeFull.pudu"
  mobileNavigation <- runEntry "test-fixtures/stdlib/UsesMobileNavigation.pudu"
  mobileRefresh <- runEntry "test-fixtures/stdlib/UsesMobileRefresh.pudu"
  mobileMemo <- runEntry "test-fixtures/stdlib/UsesMobileMemo.pudu"
  mobileControls <- runEntry "test-fixtures/stdlib/UsesMobileControls.pudu"
  mobileImage <- runEntry "test-fixtures/stdlib/UsesMobileImage.pudu"
  mobileSystem <- runEntry "test-fixtures/stdlib/UsesMobileSystem.pudu"
  mobileSecure <- runEntry "test-fixtures/stdlib/UsesMobileSecure.pudu"
  mobilePermission <- runEntry "test-fixtures/stdlib/UsesMobilePermission.pudu"
  mobileTabs <- runEntry "test-fixtures/stdlib/UsesMobileTabs.pudu"
  mobileStorage <- runEntry "test-fixtures/stdlib/UsesMobileStorage.pudu"
  mobileDevice <- runEntry "test-fixtures/stdlib/UsesMobileDevice.pudu"
  mobileLocation <- runEntry "test-fixtures/stdlib/UsesMobileLocation.pudu"
  mobileServices <- runEntry "test-fixtures/stdlib/UsesMobileServices.pudu"
  mobileWeb <- runEntry "test-fixtures/stdlib/UsesMobileWeb.pudu"
  mobilePick <- runEntry "test-fixtures/stdlib/UsesMobilePick.pudu"
  mobileCompose <- runEntry "test-fixtures/stdlib/UsesMobileCompose.pudu"
  numParse <- runEntry "test-fixtures/stdlib/UsesNumParse.pudu"
  mobileResources <- runEntry "test-fixtures/stdlib/UsesMobileResource.pudu"
  memoLambda <- codes "test-fixtures/stdlib/MemoRenderLambda.pudu"
  memoLocal <- codes "test-fixtures/stdlib/MemoRenderLocal.pudu"
  mobileThemes <- runEntry "test-fixtures/stdlib/UsesMobileTheme.pudu"
  oauthSessions <- runEntry "test-fixtures/stdlib/UsesOAuth.pudu"
  mobileInputs <- runEntry "test-fixtures/stdlib/UsesMobileInput.pudu"
  mobileTexts <- runEntry "test-fixtures/stdlib/UsesMobileText.pudu"
  mobileLists <- runEntry "test-fixtures/stdlib/UsesMobileList.pudu"
  mobileMaterials <- runEntry "test-fixtures/stdlib/UsesMobileMaterial.pudu"
  mobileCapabilities <- runEntry "test-fixtures/stdlib/UsesMobileCapabilities.pudu"
  androidArguments <- runEntry "test-fixtures/stdlib/UsesAndroidArguments.pudu"
  flatMaps <- runEntry "test-fixtures/stdlib/UsesFlatMap.pudu"
  columnVectors <- runEntry "test-fixtures/stdlib/UsesColumn.pudu"
  hashed <- runEntry "test-fixtures/stdlib/UsesHashMap.pudu"
  dbRows <- runEntry "test-fixtures/stdlib/UsesDbRow.pudu"
  itemReads <- runEntry "test-fixtures/stdlib/UsesItemReads.pudu"
  listAll <- runEntry "test-fixtures/stdlib/UsesListAll.pudu"
  mapAll <- runEntry "test-fixtures/stdlib/UsesMapAll.pudu"
  setAll <- runEntry "test-fixtures/stdlib/UsesSetAll.pudu"
  multiMapAll <- runEntry "test-fixtures/stdlib/UsesMultiMapAll.pudu"
  sortedMapAll <- runEntry "test-fixtures/stdlib/UsesSortedMapAll.pudu"
  linkedMapAll <- runEntry "test-fixtures/stdlib/UsesLinkedMapAll.pudu"
  pairedAndDomained <- runEntry "test-fixtures/stdlib/UsesBiMapEnumMapAll.pudu"
  nonEmptyAndTwoKeyed <- runEntry "test-fixtures/stdlib/UsesNonEmptyMultiKeyAll.pudu"
  cachedAndPrefixed <- runEntry "test-fixtures/stdlib/UsesLruCachePrefixTrieAll.pudu"
  pure $ conjoin
    [ counterexample
        ("the laws of reading an array's items and a tuple's parts: " <> show itemReads)
        (itemReads === Just "0")
    , {-| Every export of the list module against a stated answer, naming the
          whole result rather than its length, so a function that answers the
          right shape with the wrong contents fails here. -}
      counterexample
        "every list operation answers what it says it answers"
        (listAll === Just "94")
    {-| Every export of the map and set modules against a stated answer. The
        empty one is asked the same questions as a full one: that is where a
        fold has nothing to fold and an extreme has no answer, and where an
        empty set is a subset of everything and shares a member with nothing. -}
    , counterexample
        "every map operation answers what it says it answers"
        (mapAll === Just "66")
    , counterexample
        "every set operation answers what it says it answers"
        (setAll === Just "53")
    {-| Every export of the multi-map, where counting keys and counting values
        are different questions: a function confusing them would be right only
        when every key held exactly one value. -}
    , counterexample
        "a key holding several values is counted apart from the values"
        (multiMapAll === Just "35")
    {-| Every export of the sorted map. The neighbour lookups are checked at a
        key that is present and one that is not, which is the only case where
        `floor` differs from `lower` and `ceiling` from `higher`. -}
    , counterexample
        "a sorted map answers its neighbours on either side of a key"
        (sortedMapAll === Just "53")
    {-| Every export of the map that remembers the order its keys were first
        put in, checked as a sequence rather than as a set: a function keeping
        the right entries in the wrong order would pass every check that only
        asked what a key holds. The sample is built out of alphabetical order,
        so a map that sorted its keys could not pass by accident. Writing to a
        key already there leaves it where it is, and only `touch` moves it —
        the difference between an order of first appearance and one of
        recency. -}
    , counterexample
        "a map that keeps its insertion order keeps it through every operation"
        (linkedMapAll === Just "49")
    {-| Every export of the two-way map and the map over a settled domain. A
        pairing is asked in both directions everywhere, since a map whose two
        directions disagreed would answer correctly for whichever one a
        one-sided check happened to ask; the case that produces the
        disagreement is checked directly, where a pair displaces one that
        already held its right side. The domain map is checked for the domain
        not moving: writing a key outside it changes nothing. -}
    , counterexample
        "a pairing agrees in both directions and a settled domain stays settled"
        (pairedAndDomained === Just "63")
    {-| Every export of the sequence that always holds something and the map
        keyed by two things. The first is checked hardest at a sequence of one,
        where the first element and the last are the same and everything after
        the first is nothing — a reader taking the last out of the tail is
        wrong there and right everywhere else. The second is asked about half
        a key in both directions, and asked again after a removal, where an
        index left claiming a key would answer with entries that are gone. -}
    , counterexample
        "a sequence of one keeps its promises and half a key still answers"
        (nonEmptyAndTwoKeyed === Just "71")
    {-| Every export of the cache bounded by use and the trie keyed by prefix.
        Reading through the looking call and reading through the using call are
        done at the same key on the same cache and the key orders compared,
        which is the only thing that separates them — a cache that recorded
        writes and not reads answers every value correctly and discards the
        entry the program relies on. The trie is asked for a node that is on
        the way to keys and holds none itself, and asked again after a removal
        that emptied a whole path, where a trie keeping the emptied nodes still
        answers that something begins there. -}
    , counterexample
        "a read moves an entry and an emptied path stops being a prefix"
        (cachedAndPrefixed === Just "91")
    , {-| Reading a result set, checked hardest where a database hurts: a
          column that is not there, a row past the end, a null where a value
          was wanted, and a value of the wrong kind. Answering any of those
          with a default rather than an error is how a report goes quietly
          wrong. -}
      counterexample
        "reading columns, rows, nulls and mistyped values out of a result set"
        (dbRows === Just "25")
    , counterexample
        "a sequence that cannot be empty, a queue with two ends, a heap, and a graph"
        (structures === Just "87")
    {-| The three ordered maps, including the cases easiest to get wrong: a
        boundary landing exactly on an entry, a key that is absent, an empty
        structure, and a re-insertion that must not move anything. Each check
        answers 1, so a shortfall names how many failed. -}
    , counterexample
        "a map with neighbours, a map that remembers its order, and a total map"
        (orderedMaps === Just "38")
    {-| The relational maps, weighted toward the invariants that break quietly:
        a two-way map staying a bijection when a value collides, a multi-map
        never reporting a key whose values ran out, and a partial index staying
        in step with the entries it indexes. Each check answers 1. -}
    , counterexample
        "a map read from both sides, a map of many values, and a map keyed by parts"
        (relationalMaps === Just "42")
    {-| The bounded cache and the prefix trie, weighted toward what is easy to
        get wrong: that a read counts as use and a peek does not, that the
        capacity holds on every write, and that removing a key gives back the
        path it did not share. Each check answers 1. -}
    , counterexample
        "a cache that discards what is unused, and keys reachable by their prefix"
        (cacheAndTrie === Just "42")
    {-| The graph's edge behaviour, checked directly rather than inferred from
        the walks, because a multi-valued map is a reasonable place to
        deduplicate and this one deliberately does not. These held before the
        adjacency became a MultiMap and must hold after. -}
    , counterexample
        "graph edges keep their duplicates, their order, and their lone nodes"
        (graphEdges === Just "15")
    {-| A hierarchy's counting rules, its three orders, its transformations, and
        what search answers when there is nothing to find. Weighted toward what
        a hand-written hierarchy gets wrong: a leaf counted as height zero, a
        traversal that loses child order, a prune that promotes the children of
        a node it removed. Each check answers 1. -}
    , counterexample
        "a tree counts, walks, transforms, and reports where it looked"
        (hierarchies === Just "67")
    {-| The obligations [[ADR-0015]] places on a hash map: a key type whose
        hash tells nothing apart is still kept distinct by its equality, a
        replaced value keeps its position while a re-inserted key takes a new
        one, the two zeros name one key, and four hundred keys with removals
        answer exactly what the ordered map answers. -}
    , counterexample
        "a hash map settles identity by equality and order by insertion"
        (hashed === Just "53")
    , counterexample "the collection module sorts, maps, filters, and joins"
        (collections === Just "41")
    , counterexample "maps, sets, and bit work link together"
        (keyed === Just "30")
    {-| Every promise the keyed runtime makes about order, duplication, and
        absence, so a change to how entries are stored cannot quietly change
        what a map is. Each check answers 1, so a shortfall names how many
        failed. -}
    , counterexample "keyed collections keep their order, uniqueness, and overrides"
        (keyedInvariants === Just "18")
    , counterexample "sparse bitsets keep their cardinality, members, algebra, and bounds"
        (bitSetInvariants === Just "39")
    , counterexample "unboxed contiguous memory buffer operations evaluate"
        (buffers === Just "27")
    , counterexample "the native view stream builds, changes and reads events"
        (mobileViews === Just "30")
    , counterexample "every native mobile request and event keeps its words, refusals included"
        (mobileNative === Just "101")
    {-| Pushes, pops, sheets and their user reports: a pop the program applies
        must not resend the navigation, and one it refuses must. -}
    , counterexample "the native navigation stream pushes, pops and dismisses without echo"
        (mobileNavigation === Just "20")
    , counterexample "the native refresh stream follows the program's flag and reads pulls and insets"
        (mobileRefresh === Just "9")
    {-| Exact words per value control: the host never sees an inverted range,
        an index past the last label or a page past the last page. -}
    , counterexample "native value controls write normalized bounds, labels, moments and values"
        (mobileControls === Just "25")
    , counterexample "native images write their origin, scaling and location and read load reports"
        (mobileImage === Just "10")
    , counterexample "native system requests write their words and read their answers"
        (mobileSystem === Just "16")
    , counterexample "native permissions write kind codes and read typed reports"
        (mobilePermission === Just "10")
    , counterexample "native tab bars reconcile per tab and fold picks, pops and dismissals"
        (mobileTabs === Just "11")
    , counterexample "native storage writes its words and reads present and absent values"
        (mobileStorage === Just "6")
    , counterexample "native device requests write their words and read facts and links"
        (mobileDevice === Just "10")
    , counterexample "native location writes its words and reads present and absent positions"
        (mobileLocation === Just "9")
    , counterexample "native services write their words and read every answer"
        (mobileServices === Just "18")
    , counterexample "native pages, video and sounds write their words and read their answers"
        (mobileWeb === Just "10")
    , counterexample "native pickers write their words and read contacts and files"
        (mobilePick === Just "8")
    , counterexample "native system sheets write their words and read whether they completed"
        (mobileCompose === Just "7")
    , counterexample "integers parse exactly across the Int range in every radix"
        (numParse === Just "11")
    , counterexample "native secure storage, power telemetry, and media picker write their words and read their answers"
        (mobileSecure === Just "12")
    {-| Golden counts: an unchanged memo is one comparison and no render, so a
        regression that renders or compares more fails here, not on a device. -}
    , counterexample "memoized native rows skip unchanged subtrees with exact counts"
        (mobileMemo === Just "5")
    {-| A memo's render may read nothing but its key: a lambda or a local is
        refused, through an import alias too, before anything runs. Neither
        fixture accepts the "mobile" feature, so each qualified use of a
        Std.Mobile declaration also carries W3006. -}
    , counterexample "a memo render that is a lambda is refused"
        (memoLambda === ["W3006", "W3006", "E3103"])
    , counterexample "a memo render held by a local binding is refused through an alias"
        (memoLocal === ["W3006", "W3006", "W3006", "E3103"])
    {-| One request per key, none while fresh, cancellation when no longer
        described, jittered retries that honour Retry-After, and bounded keep. -}
    , counterexample "the resource table sends, shares, retries and cancels requests by key"
        (mobileResources === Just "12")
    , counterexample "the native theme stream sets roles, appearance, styles and colors"
        (mobileThemes === Just "12")
    , counterexample "OAuth sign-in proves PKCE, checks state, parses tokens and keeps sessions offline or signs out"
        (oauthSessions === Just "24")
    , counterexample "typed text input writes its mode, re-emits only on change, and decodes submit events"
        (mobileInputs === Just "11")
    , counterexample "a label's text flow and a covered list write one instruction, re-emitted only on change"
        (mobileTexts === Just "9")
    , counterexample "the native list stream windows rows, ranges, columns and reached events"
        (mobileLists === Just "8")
    , counterexample "the native material stream surfaces a child behind a system material"
        (mobileMaterials === Just "5")
    , counterexample "the native capability stream carries gestures, feedback, access, menus, motion and scene events"
        (mobileCapabilities === Just "19")
    , counterexample "Android call arguments encode as the JNI runtime reads them"
        (androidArguments === Just "5")
    , counterexample "flat hash table with control metadata evaluates"
        (flatMaps === Just "31")
    , counterexample "vectorized columnar engine with unboxed storage evaluates"
        (columnVectors === Just "22")
    ]
