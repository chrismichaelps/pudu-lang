{-| @Test.Compiler.Program.Eval.RuntimeSpec — language features, runtime, effects, and concurrency evaluation -}
module Pudu.Compiler.Program.Eval.RuntimeSpec
  ( testRuntimeEvaluation
  ) where

import Pudu.Compiler.Program.Common (runEntry)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

{-| Evaluates language semantics, generic traits, runtime concurrency, effects, and numeric widths. -}
testRuntimeEvaluation :: IO Property
testRuntimeEvaluation = do
  ran <- runEntry "test-fixtures/stdlib/RunsStd.pudu"
  everything <- runEntry "test-fixtures/stdlib/UsesAll.pudu"
  wide <- runEntry "test-fixtures/stdlib/UsesWide.pudu"
  effects <- runEntry "test-fixtures/stdlib/UsesIo.pudu"
  scheduling <- runEntry "test-fixtures/stdlib/UsesTime.pudu"
  numeric <- runEntry "test-fixtures/stdlib/UsesNumeric.pudu"
  hashing <- runEntry "test-fixtures/stdlib/UsesCrypto.pudu"
  parsing <- runEntry "test-fixtures/stdlib/UsesParse.pudu"
  labelled <- runEntry "test-fixtures/stdlib/UsesLabels.pudu"
  decimalDispatch <- runEntry "test-fixtures/stdlib/UsesDecimalDispatch.pudu"
  exact <- runEntry "test-fixtures/stdlib/UsesDecimal.pudu"
  generic <- runEntry "test-fixtures/stdlib/UsesGenericTraits.pudu"
  sequences <- runEntry "test-fixtures/stdlib/UsesIter.pudu"
  chained <- runEntry "test-fixtures/stdlib/UsesIterChain.pudu"
  spans <- runEntry "test-fixtures/stdlib/UsesSpan.pudu"
  grids <- runEntry "test-fixtures/stdlib/UsesMdSpan.pudu"
  textViews <- runEntry "test-fixtures/stdlib/UsesStringView.pudu"
  allocators <- runEntry "test-fixtures/stdlib/UsesMemory.pudu"
  dynamic <- runEntry "test-fixtures/stdlib/UsesDynamic.pudu"
  registry <- runEntry "test-fixtures/stdlib/UsesRegistry.pudu"
  effectSurface <- runEntry "test-fixtures/stdlib/UsesEffects.pudu"
  routing <- runEntry "test-fixtures/stdlib/UsesRouter.pudu"
  named <- runEntry "test-fixtures/stdlib/UsesNamedVariants.pudu"
  ownSequence <- runEntry "test-fixtures/stdlib/UsesUserSequence.pudu"
  acrossModules <- runEntry "test-fixtures/namedvariants/Main.pudu"
  aliasDispatch <- runEntry "test-fixtures/aliasdispatch/Main.pudu"
  sumTraits <- runEntry "test-fixtures/stdlib/UsesSumTraits.pudu"
  longLoops <- runEntry "test-fixtures/stdlib/UsesLongLoops.pudu"
  widthPatterns <- runEntry "test-fixtures/stdlib/UsesWidthPatterns.pudu"
  declaredWidths <- runEntry "test-fixtures/stdlib/UsesWidths.pudu"
  widths <- runEntry "test-fixtures/stdlib/UsesNumericWidths.pudu"
  higherKinds <- runEntry "test-fixtures/stdlib/UsesHigherKinds.pudu"
  streams <- runEntry "test-fixtures/stdlib/UsesStreams.pudu"
  paths <- runEntry "test-fixtures/stdlib/UsesPath.pudu"
  identifiers <- runEntry "test-fixtures/stdlib/UsesUuid.pudu"
  calendars <- runEntry "test-fixtures/stdlib/UsesTimeFormat.pudu"
  measurements <- runEntry "test-fixtures/stdlib/UsesBench.pudu"
  threads <- runEntry "test-fixtures/stdlib/UsesConcurrent.pudu"
  enterpriseSsr <- runEntry "test-fixtures/stdlib/UsesEnterpriseSsr.pudu"
  origins <- runEntry "test-fixtures/stdlib/UsesVerifyOrigin.pudu"
  jwtApp <- runEntry "test-fixtures/stdlib/UsesJwt.pudu"
  callbacks <- runEntry "test-fixtures/stdlib/UsesCallbacks.pudu"
  scoped2 <- runEntry "test-fixtures/stdlib/UsesVariantScope.pudu"
  numbers <- runEntry "test-fixtures/stdlib/UsesNumberText.pudu"
  characters <- runEntry "test-fixtures/stdlib/UsesCharAll.pudu"
  textual <- runEntry "test-fixtures/stdlib/UsesTextAll.pudu"
  optionResult <- runEntry "test-fixtures/stdlib/UsesOptionResultAll.pudu"
  ordered <- runEntry "test-fixtures/stdlib/UsesOrderAll.pudu"
  bitwise <- runEntry "test-fixtures/stdlib/UsesBitsAll.pudu"
  countedAndWalked <- runEntry "test-fixtures/stdlib/UsesNumIterAll.pudu"
  decidedAndPaired <- runEntry "test-fixtures/stdlib/UsesBoolTupleInternAll.pudu"
  builtAndIndexed <- runEntry "test-fixtures/stdlib/UsesTextBuilderSourceAll.pudu"
  readAndCounted <- runEntry "test-fixtures/stdlib/UsesJsonDecimalAll.pudu"
  digested <- runEntry "test-fixtures/stdlib/UsesCryptoAll.pudu"
  checkedAndDrawn <- runEntry "test-fixtures/stdlib/UsesTestOutRandomAll.pudu"
  nested <- runEntry "test-fixtures/stdlib/UsesNestedArrays.pudu"
  spawned <- runEntry "test-fixtures/stdlib/UsesProcessAll.pudu"
  datedAndSqueezed <- runEntry "test-fixtures/stdlib/UsesCivilGzipLogAll.pudu"
  files <- runEntry "test-fixtures/stdlib/UsesIoAll.pudu"
  filesystem <- runEntry "test-fixtures/stdlib/UsesFs.pudu"
  octets <- runEntry "test-fixtures/stdlib/UsesBytesAll.pudu"
  surroundings <- runEntry "test-fixtures/stdlib/UsesEnvAll.pudu"
  appliedAndShown <- runEntry "test-fixtures/stdlib/UsesFunctionShowAll.pudu"
  moments <- runEntry "test-fixtures/stdlib/UsesTimeAll.pudu"
  everyParser <- runEntry "test-fixtures/stdlib/UsesParseAll.pudu"
  altered <- runEntry "test-fixtures/stdlib/UsesRecordUpdate.pudu"
  reached <- runEntry "test-fixtures/stdlib/UsesForeign.pudu"
  scoped <- runEntry "test-fixtures/scoped/Main.pudu"
  aliased <- runEntry "test-fixtures/program29/B.pudu"
  places <- runEntry "test-fixtures/stdlib/UsesPlaces.pudu"
  schedules <- runEntry "test-fixtures/stdlib/UsesCronAll.pudu"
  statistics <- runEntry "test-fixtures/stdlib/UsesStatsAll.pudu"
  settings <- runEntry "test-fixtures/stdlib/UsesDotenvAll.pudu"
  styled <- runEntry "test-fixtures/stdlib/UsesTermAll.pudu"
  awaited <- runEntry "test-fixtures/stdlib/UsesConcurrentFutures.pudu"
  coordinated <- runEntry "test-fixtures/stdlib/UsesConcurrentCoordination.pudu"
  siblings <- runEntry "test-fixtures/stdlib/UsesConcurrentScope.pudu"
  armored <- runEntry "test-fixtures/stdlib/UsesBase32PemAll.pudu"
  numbersRead <- runEntry "test-fixtures/stdlib/UsesTextToNumber.pudu"
  built <- runEntry "test-fixtures/stdlib/UsesSiteAll.pudu"
  checked <- runEntry "test-fixtures/stdlib/UsesChecksumAll.pudu"
  written <- runEntry "test-fixtures/stdlib/UsesToText.pudu"
  quantities <- runEntry "test-fixtures/stdlib/UsesHumanAll.pudu"
  addressed <- runEntry "test-fixtures/stdlib/UsesIpAll.pudu"
  pure $ conjoin
    [ counterexample "Decimal methods dispatch through every checked call form" (decimalDispatch === Just "5")
    , {-| Eighteen writes: a var, fields, nested fields, elements, and places
          lent with &mut and handed back after a plain finish, `return`, and
          `?`, through methods, trait-qualified calls, and a place lent on. -}
      counterexample "a place is written, lent, and handed back on every exit"
        (places === Just "18")
    {-| Every schedule export: macros, names, steps, the day-field union, a
        date that never occurs, and each refusal's message. -}
    , counterexample "a schedule fires at the minutes its fields name"
        (schedules === Just "18")
    {-| Every statistic against a stated answer, and no answer invented for a
        sample too small to have one. -}
    , counterexample "statistics answer for enough data and refuse too little"
        (statistics === Just "27")
    , counterexample "an environment file reads, expands, renders back, and refuses by line"
        (settings === Just "19")
    , counterexample "terminal styles write the sequences they name and strip back to text"
        (styled === Just "13")
    {-| Futures, cancellation, races, and deadlines, including work that
        crashes, a race entrant that crashes first, and a wait on a token
        with no deadline for a future whose work crashed. -}
    , counterexample "a future settles once, even when its work crashes"
        (awaited === Just "30")
    {-| Pools, semaphores, latches, wait groups, run-once values, and retry
        policies, including crashing jobs and guarded actions, an extra
        release, a full queue holding a producer back, and backoff that
        saturates instead of overflowing. -}
    , counterexample "coordination survives crashes, over-release, and contention"
        (coordinated === Just "39")
    {-| Values in order, an empty scope, a typed failure and a crash each
        cancelling a sibling that would otherwise wait forever, a cancelled
        parent reaching every action, every action finished on return, and the
        causing failure kept over one that follows the cancellation. -}
    , counterexample
        "a scope cancels its siblings on the first failure and outlives none of them"
        (siblings === Just "7")
    {-| The RFC 4648 vectors in three alphabets, and PEM bundles, with every
        refusal including an encrypted legacy header. -}
    , counterexample "base32 and PEM read strictly and write what they read"
        (armored === Just "30")
    {-| Whole numbers at Int's bounds, floats with points and exponents, and
        decimals keeping their scale, each refusing text that is more than the
        number, and writing then reading answering the value written. -}
    , counterexample "text reads back as the number it spells, or as nothing"
        (numbersRead === Just "14")
    {-| Pages written where hosts serve them, unsafe paths and failed pages
        refused, unchanged files left alone, one worker and eight agreeing,
        and each host's layout and routing. -}
    , counterexample "a site builds for its host and rewrites only what changed"
        (built === Just "40")
    {-| Each checksum's published check value, chunked updates equal to the
        whole, and a one-bit change moving every one. -}
    , counterexample "checksums match their published values and chain over chunks"
        (checked === Just "15")
    {-| Every kind of value answers toText with the text interpolation writes,
        a declared toText wins even through a type parameter, the method binds
        its receiver as a value, an integer literal answers before it settles
        on a type, and bytes keep their refusing form. -}
    , counterexample "every value answers toText, and a declared one wins"
        (written === Just "13")
    {-| Byte sizes and durations read and written, with overflow at Int's
        limits refused rather than stopping the program. -}
    , counterexample "quantities read strictly and write back to what they read"
        (quantities === Just "44")
    {-| Addresses and networks in both families: canonical rendering, every
        refusal, and a mapped IPv4 peer still held by an IPv4 allowlist. -}
    , counterexample "addresses parse strictly, render canonically, and match networks"
        (addressed === Just "55")
    , {-| Every export of the character module, each predicate asked once of a
          character that holds it and once of one that does not, since a
          predicate that never refuses is not one. -}
      counterexample
        "every character class answers for what it holds and what it does not"
        (characters === Just "35")
    {-| Every export of the text module against a stated answer, measured in
        characters rather than bytes: the checks that could tell the two apart
        use text carrying a character that is more than one byte. The empty
        case is checked beside the present one, which is where `rest` was
        found to refuse rather than answer nothing. -}
    , counterexample
        "every text operation answers what it says it answers"
        (textual === Just "92")
    {-| Every export of the option and result modules, each asked of a value
        that is there and one that is not. These two exist for the absent
        case, so a check that only covered the present one would be the half
        nobody needed. -}
    , counterexample
        "an option and a result answer for the absent case as well as the present one"
        (optionResult === Just "73")
    {-| Every export of the ordering module, asked in all three directions.
        Two of the three would pass for a comparison that never answers equal,
        which is the one most easily written by mistake. -}
    , counterexample
        "every comparison answers less, equal and greater"
        (ordered === Just "42")
    {-| Every export of the bit module at a stated width. A function reading
        the width from the wrong place would answer for sixty-four bits and be
        wrong here by exactly that difference. -}
    , counterexample
        "every bit operation answers for the width it was given"
        (bitwise === Just "39")
    {-| Every export of the numeric traits and the sequences. The traits are
        asked at more than one width, since a function that answered through
        one integer type would agree at that type and be wrong everywhere
        else, and nothing asked at that type alone could tell. The sequences
        are checked where a bound sits after a transformation over a source a
        million long: a combinator that built its result before the bound
        applied answers the same items and takes a million steps to do it. -}
    , counterexample
        "the numeric traits keep the caller's width and a bound stops the walk"
        (countedAndWalked === Just "60")
    {-| Every export of the truth, pairing and spelling-table modules. Each
        connective is asked at every combination of its inputs rather than at
        one that happens to hold: `and` and `xor` agree on three rows of four,
        so a check that asked only those three would accept either for the
        other. The pairing functions are asked at a pair whose two sides have
        different types, which is what makes reading the wrong side visible.
        The table is asked for the same spelling twice, since one identifier
        per spelling is the whole of what it promises. -}
    , counterexample
        "every connective answers its whole table and a spelling keeps one name"
        (decidedAndPaired === Just "40")
    {-| Every export of the text builder and the byte index over text. The
        builder's fragment count is read beside its finished text, since an
        implementation that joined eagerly answers the right text and the
        wrong count. The index is asked about text carrying a character wider
        than one byte, where a column counted in bytes and one counted in
        characters differ at exactly one offset, and about a run holding both
        a bare and a paired line ending, where the paired one must come back
        with neither half of it. -}
    , counterexample
        "fragments stay apart until asked and a byte column is counted in bytes"
        (builtAndIndexed === Just "46")
    {-| Every export of the value reader and the exact numbers. The reader is
        asked about the case that separates a whole number from a fractional
        one, which a decoder reading every number as a float answers the same
        for, and its failures are asked for by kind rather than counted: a
        reader reporting one failure for every kind of bad text would pass a
        check that only asked whether it refused. Every rounding mode is asked
        about the same halfway case, since away from a half they all agree and
        a check taken there would accept any of them for any other. -}
    , counterexample
        "a whole number stays whole and every rounding mode decides a half its own way"
        (readAndCounted === Just "93")
    {-| Every export of the digest module, each digest checked against the
        published answer for its algorithm rather than against itself: one
        checked only for being stable, or for differing between two inputs,
        would pass with any function at all in its place. Sealing is asked for
        each separate way it can be wrong — a changed byte, the wrong key, the
        wrong nonce, associated data that does not match, a message cut short —
        and each answers nothing rather than saying which. -}
    , counterexample
        "every digest agrees with its published answer and nothing changed opens"
        (digested === Just "59")
    {-| Every export of the test, printing and generator modules. The test
        module is checked by making it fail: a suite where everything holds
        exercises none of the reporting that exists for the case a reader
        opened the output for, so a failing check, a pending one and a held one
        are run together and the failure text read back under the path that
        names it. The printer's settings are read back off the value and the
        text a write would produce is compared without writing it. The
        generator's rearranging calls are checked for keeping every element,
        which one that dropped one and repeated another would fail while still
        answering an array of the right length. -}
    , counterexample
        "a failing check says what it found and a shuffle keeps what it was given"
        (checkedAndDrawn === Just "114")
    {-| An array whose element is an array, at every depth a program reaches
        for: the literal, the annotation, chained indexing, nested iteration,
        passing by reference, a generic bound, and every collection call, to
        five levels. Every cell of a built grid holds the positions that reach
        it, so an index taken in the wrong order answers the wrong value rather
        than a plausible one, and the grids are deliberately not square, since
        a square grid is the one shape where swapping two indices or
        transposing wrongly cannot be told from doing it right. Ragged nesting
        is checked beside rectangular, because nothing in the type says the
        rows are the same length. -}
    , counterexample
        "arrays nest to any depth and every index reaches the cell it names"
        (nested === Just "68")
    {-| Every export of the process module. A program that ran and reported a
        non-zero status is not a failure of the call, and that is the one
        distinction here a caller can get wrong in both directions, so it is
        asked from both sides. Output and errors are read apart from each
        other, since a merged reader answers the same characters and puts a
        warning inside what a parser was reading. The streaming calls are asked
        for the case they exist for: text written to a program's input and read
        back from its output, and output larger than one read can carry. -}
    , counterexample
        "a program that fails still ran and its two streams stay apart"
        (spawned === Just "47")
    {-| Every export of the calendar, compression and logging modules. The
        calendar is asked in both directions from the same pair, since a reader
        and a writer that shifted a day the same way agree with each other
        everywhere, and every date is anchored to a day number worked out from
        the calendar rather than from the other call — including dates before
        the epoch, where the day number goes negative and the two ways of
        rounding a division part company. Compression is read back rather than
        compared against a stored stream, and separately asked for what a round
        trip cannot show: a stream that is not one, refused by kind, and output
        that runs past the bound a caller set. A logger's line is compared as a
        value, which is what the rendering call exists for. -}
    , counterexample
        "a date survives both directions and a stream that is not one is named"
        (datedAndSqueezed === Just "96")
    {-| Every export of the file module, checked by writing and reading back
        under the machine's own temporary directory, with everything made
        taken away again. -}
    , counterexample
        "every file operation writes what can be read back"
        (files === Just "45")
    {-| The file operations whose safety depends on being one step: a file
        replaced by renaming a staged copy over it, a temporary name claimed by
        creating it, containment decided on the real location a link resolves
        to, and a tree removed without following the links inside it. -}
    , counterexample
        "a filesystem operation that must be one step is one step"
        (filesystem === Just "19")
    {-| Every export of the byte module, with the two orders checked against
        each other as well as against their own answers: a pair of functions
        that agreed with each other but not with the wire would pass every
        check that only asked one of them. -}
    , counterexample
        "every byte operation answers the bytes it says it answers"
        (octets === Just "60")
    {-| Every export of the environment module that a running program may ask
        for. What the machine holds is not this fixture's to state, so each
        answer is checked against another answer that must agree with it: the
        reader of one variable against the list of all of them, the count of
        arguments against their positions. The three that end the process are
        not called, since a fixture that called one would report nothing. -}
    , counterexample
        "the readers of the environment agree with each other"
        (surroundings === Just "22")
    {-| Every export of the function and rendering modules. The two composers
        are given functions that do not commute and written in the same order,
        since a pair whose order does not matter would let either stand in for
        the other; the same holds for exchanging arguments and fixing one,
        checked against subtraction. The renderers are checked for the one
        difference between them: quotes around text, which a message built
        with the wrong one carries to a reader who never typed them. -}
    , counterexample
        "composition keeps its order and rendering keeps its quotes"
        (appliedAndShown === Just "37")
    {-| Every export of the time module against a stated moment rather than a
        reading of the clock, so every answer is fixed. The two that do read
        the clock are asked only what holds of any reading. -}
    , counterexample
        "every time operation answers for a stated moment"
        (moments === Just "41")
    {-| Every export of the parser module, on text it accepts and text it
        refuses. A parser is only worth its name if it also refuses, and
        `run` insists the whole text is consumed, so one that stopped early is
        caught here rather than by whoever fed it. -}
    , counterexample
        "every parser accepts what it names and refuses what it does not"
        (everyParser === Just "75")
    , counterexample "an aliased and a selected import both evaluate"
        (ran === Just "35")
    , counterexample "generic and text modules link together"
        (everything === Just "8")
    {-| One definition serving several containers, which is the whole reason a
        parameter may stand for a constructor. Every check goes through a
        definition that names no container, so a function copied per container
        would pass none of them. -}
    , counterexample
        "a parameter standing for a constructor serves every container"
        (higherKinds === Just "14")
    {-| A file is read a chunk at a time, so what the walk costs does not
        depend on how large the file is, and a line divided by a chunk
        boundary is still one line. -}
    , counterexample
        "a stream reads and writes without holding the whole file"
        (streams === Just "27")
    {-| A path is decided by reading it rather than by asking the file system,
        so it needs nothing to exist and does not follow a link. -}
    , counterexample
        "a path comes apart, normalizes, and says what it is inside"
        (paths === Just "35")
    {-| An identifier is sixteen bytes rather than the text it is quoted in,
        and a seeded generator makes the same one twice, so a failure over a
        particular identifier can be made to happen again. -}
    , counterexample
        "an identifier records its scheme and round trips through its text"
        (identifiers === Just "24")
    {-| The calendar is arithmetic rather than a table, so it answers for a
        moment before the count of milliseconds starts and for both of the
        centuries a naive leap-year rule gets wrong. -}
    , counterexample
        "a moment written as text reads back as the moment it named"
        (calendars === Just "55")
    {-| Readings are built rather than timed: a check against the clock would
        answer differently on a machine that was busy, and a failure for that
        reason says nothing about the code. -}
    , counterexample
        "a measurement reports its spread rather than one stopwatch reading"
        (measurements === Just "31")
    {-| Four threads each adding a thousand times total four thousand. Without
        the lock underneath, reading and writing a cell are two steps, and two
        threads read the same number and write the same number — losing
        additions only under the load that makes the loss hardest to find. -}
    , counterexample
        "threads share a channel, a lock, and a cell without losing a write"
        (threads === Just "32")
    , counterexample "an import alias spelled like a type does not take over its methods"
        (aliasDispatch === Just "224")
    , counterexample
        "enterprise SSR compiles unboxed buffers, streams suspense chunks, and enforces 1-RTT resilience"
        (enterpriseSsr === Just "110")
    , counterexample "an origin is accepted only when its authority is exactly the expected host"
        (origins === Just "\"1111000000\"")
    , counterexample
        "RFC 7519 JSON Web Tokens encode, decode, and validate signatures and claims"
        (jwtApp === Just "18")
    {-| A declaration carries no captured environment, so it runs in the frame
        of whoever called it. A named function handed to another module ran
        without its own imports and reported them undefined at run time, having
        type-checked; the root's declarations now carry the root's environment
        exactly as a dependency's do. -}
    , counterexample
        "a declared function works wherever it is called from"
        (callbacks === Just "8")
    {-| That a pattern matches the variant the module named. Two modules here
        each declare a `Text`; only one is in scope unqualified, and reading
        the name against a table holding every loaded module's variants made
        the answer depend on which module was loaded last. Wired-in variants
        reached without an import, and generic sums carrying their arguments
        through a pattern, are checked alongside so the narrower resolution
        did not lose them. -}
    , counterexample
        "a pattern matches the variant the module named"
        (scoped2 === Just "11")
    {-| That reading a number from text is two questions: a whole number may be
        below nothing, a count may not. Twelve modules each carried a copy of
        this and they did not agree, silently. -}
    , counterexample
        "a count and a whole number are read differently"
        (numbers === Just "28")
    {-| That a record may be written as another record with some fields
        different. Without it, changing one field of a ten-field record means
        writing the other nine out — nine chances to copy one wrong, with the
        field the expression is actually about invisible among them. The base
        is untouched, the declared field order survives either spelling, and a
        record written whole equals one written as a change. -}
    , counterexample
        "a record may be written as a change to another"
        (altered === Just "22")
    {-| A library written elsewhere, actually called. Text crossing as bytes
        ending in a nought, a narrow integer and a wide one reaching different
        symbols, doubles arriving in their own registers, and a mixture of the
        classes — which is the case a boundary assembled by hand gets wrong
        first, because arguments of different classes are placed by different
        rules and one counted into the wrong place arrives as whatever was
        there. [[ADR-0018]] states what may cross. -}
    , counterexample
        "a library written elsewhere is reached through a declared boundary"
        (reached === Just "12")
    , counterexample "every standard module links into one program"
        (wide === Just "64")
    , counterexample "the effect modules reach the world and report failures"
        (effects === Just "19")
    , counterexample "the time and process modules reach the world"
        (scheduling === Just "84")
    , counterexample "the numeric surface is generic over the integer family"
        (numeric === Just "96")
    , counterexample "SHA-256 written in Pudu matches its published vectors"
        (hashing === Just "10")
    , counterexample "the parser combinators build a grammar and report positions"
        (parsing === Just "22")
    , counterexample "labelled loops break and continue across nesting"
        (labelled === Just "4")
    , counterexample "a named variant is built and matched by its names, and by the name it writes"
        (named === Just "119")
    , counterexample "a type that writes its own Sequence is iterated by it"
        (ownSequence === Just "45")
    , counterexample "an imported variant carries the names its declaration gave it"
        (acrossModules === Just "24")
    , counterexample "a trait implemented for a sum reaches every variant's value"
        (sumTraits === Just "88")
    , counterexample "a running program loops as long as its work takes"
        (longLoops === Just "127")
    , counterexample "matching and equality agree about a number's width"
        (widthPatterns === Just "63")
    , counterexample "a declared width is enforced wherever the value came from"
        (declaredWidths === Just "63")
    , counterexample "decimal arithmetic is exact and rounds only when told"
        (exact === Just "13")
    , counterexample "a generic trait's parameters follow its implementation"
        (generic === Just "5")
    , counterexample "a user type and lazy adapters use the open sequence protocol"
        (sequences === Just "14")
    , counterexample "every sequence chains its adapters and terminals as methods, each item produced once"
        (chained === Just "14")
    , counterexample "a span narrows, reads and walks an array in place"
        (spans === Just "6")
    , counterexample "a multidimensional view reads, slices and walks in each layout"
        (grids === Just "8")
    , counterexample "a text view slices by byte and refuses offsets inside a scalar"
        (textViews === Just "8")
    , counterexample "an arena moves forward and a pool takes back only its own blocks"
        (allocators === Just "7")
    , counterexample "drawing and parsing keep the caller's integer type"
        (widths === Just "8")
    {-| A name belongs to the module that declared it, and that holds inside an
        implementation as well as outside one. An implementation is reachable
        from every module — it is a fact about a type and a trait, which is what
        lets a library dispatch to a program's own type — and a method was
        therefore the one body still reading names from wherever it was called.
        Called from another module it found that module's `pick`; called from
        its own it found the right one by luck, which is why it went unseen
        until a helper of a different arity turned the wrong answer into an
        abort. Both paths are checked, so neither can regress alone. -}
    , counterexample "a module calls the function it declared, not a stranger's"
        (scoped === Just "4")
    , counterexample "a dynamic type holds any implementation of its trait"
        (dynamic === Just "9")
    , counterexample "traits, dynamic values, and bounded generics compose"
        (registry === Just "6")
    , counterexample "a program writes, reads, and removes a file and reports failure"
        (effectSurface === Just "6")
    , counterexample "the protocol, keyed, and url modules serve one program"
        (routing === Just "7")
    , counterexample "a program with no entry point evaluates to unit"
        (aliased === Just "()")
    ]
