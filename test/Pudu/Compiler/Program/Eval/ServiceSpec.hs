{-| @Test.Compiler.Program.Eval.ServiceSpec — database, app lifecycle, UI, and system services evaluation -}
module Pudu.Compiler.Program.Eval.ServiceSpec
  ( testServiceEvaluation
  ) where

import Pudu.Compiler.Program.Common (runEntry)
import Test.QuickCheck (Property, conjoin, counterexample, (===))

{-| Evaluates database queries, migrations, application frameworks, observability, auth, and virtual UI. -}
testServiceEvaluation :: IO Property
testServiceEvaluation = do
  database <- runEntry "test-fixtures/stdlib/UsesDb.pudu"
  addressed <- runEntry "test-fixtures/stdlib/UsesDbDriverAll.pudu"
  wired <- runEntry "test-fixtures/stdlib/UsesApp.pudu"
  markup <- runEntry "test-fixtures/stdlib/UsesHtml.pudu"
  checkedDestinations <- runEntry "test-fixtures/stdlib/UsesHtmlDestinationBuild.pudu"
  safeStreaming <- runEntry "test-fixtures/stdlib/UsesHtmlSafeStream.pudu"
  incrementalHtml <- runEntry "test-fixtures/stdlib/UsesHtmlIncremental.pudu"
  compactMarkup <- runEntry "test-fixtures/stdlib/UsesHtmlCompact.pudu"
  screens <- runEntry "test-fixtures/stdlib/UsesUi.pudu"
  deepRenderers <- runEntry "test-fixtures/stdlib/UsesDeepRenderers.pudu"
  canvas <- runEntry "test-fixtures/stdlib/UsesUiCanvas.pudu"
  layout <- runEntry "test-fixtures/stdlib/UsesUiLayout.pudu"
  interaction <- runEntry "test-fixtures/stdlib/UsesUiScreen.pudu"
  desktop <- runEntry "test-fixtures/stdlib/UsesUiDesktop.pudu"
  toolkit <- runEntry "test-fixtures/stdlib/UsesUiToolkitAll.pudu"
  controls <- runEntry "test-fixtures/stdlib/UsesUiControlsAll.pudu"
  shell <- runEntry "test-fixtures/stdlib/UsesUiAppShellAll.pudu"
  pointing <- runEntry "test-fixtures/stdlib/UsesUiGestureAll.pudu"
  exposing <- runEntry "test-fixtures/stdlib/UsesUiAccessible.pudu"
  menuBar <- runEntry "test-fixtures/stdlib/UsesUiMenuBar.pudu"
  selecting <- runEntry "test-fixtures/stdlib/UsesUiSelectionAll.pudu"
  gridded <- runEntry "test-fixtures/stdlib/UsesUiGridAll.pudu"
  stroked <- runEntry "test-fixtures/stdlib/UsesUiDrawAll.pudu"
  lettering <- runEntry "test-fixtures/stdlib/UsesUiText.pudu"
  sound <- runEntry "test-fixtures/stdlib/UsesAudio.pudu"
  rendering <- runEntry "test-fixtures/stdlib/UsesAudioGraph.pudu"
  deviceAudio <- runEntry "test-fixtures/stdlib/UsesAudioDevice.pudu"
  studioConfiguration <- runEntry "examples/media/ConfigChecks.pudu"
  timing <- runEntry "test-fixtures/stdlib/UsesVideo.pudu"
  refused <- runEntry "test-fixtures/stdlib/UsesGuard.pudu"
  schemas <- runEntry "test-fixtures/stdlib/UsesMigrate.pudu"
  migrated <- runEntry "test-fixtures/stdlib/UsesMigrateApply.pudu"
  connectionStrings <- runEntry "test-fixtures/stdlib/UsesConnectionString.pudu"
  probes <- runEntry "test-fixtures/stdlib/UsesHealth.pudu"
  measured <- runEntry "test-fixtures/stdlib/UsesMetrics.pudu"
  permitted <- runEntry "test-fixtures/stdlib/UsesAccess.pudu"
  checked <- runEntry "test-fixtures/stdlib/UsesValidate.pudu"
  driven <- runEntry "test-fixtures/stdlib/UsesLive.pudu"
  statements <- runEntry "test-fixtures/stdlib/UsesQuery.pudu"
  mapped <- runEntry "test-fixtures/stdlib/UsesRepository.pudu"
  submitted <- runEntry "test-fixtures/stdlib/UsesBind.pudu"
  columns <- runEntry "test-fixtures/stdlib/UsesSchema.pudu"
  kept <- runEntry "test-fixtures/stdlib/UsesStore.pudu"
  keptThrough <- runEntry "test-fixtures/stdlib/UsesStoreDriver.pudu"
  sqliteFull <- runEntry "test-fixtures/stdlib/UsesSqliteFull.pudu"
  engines <- runEntry "test-fixtures/stdlib/UsesDbEngines.pudu"
  shaped <- runEntry "test-fixtures/stdlib/UsesQueryShape.pudu"
  builtAndShaped <- runEntry "test-fixtures/stdlib/UsesDbQueryShapeAll.pudu"
  proved <- runEntry "test-fixtures/stdlib/UsesPassword.pudu"
  remembered <- runEntry "test-fixtures/stdlib/UsesSession.pudu"
  followed <- runEntry "test-fixtures/stdlib/UsesTrace.pudu"
  scheduled <- runEntry "test-fixtures/stdlib/UsesWork.pudu"
  spoken <- runEntry "test-fixtures/stdlib/UsesLocale.pudu"
  cached <- runEntry "test-fixtures/stdlib/UsesCache.pudu"
  contracts <- runEntry "test-fixtures/stdlib/UsesAppContractsAll.pudu"
  wiring <- runEntry "test-fixtures/stdlib/UsesAppWiringAll.pudu"
  sharedStores <- runEntry "test-fixtures/stdlib/UsesSharedStore.pudu"
  signedIn <- runEntry "test-fixtures/stdlib/UsesOidc.pudu"
  typedSettings <- runEntry "test-fixtures/stdlib/UsesTyped.pudu"
  queuedJobs <- runEntry "test-fixtures/stdlib/UsesJobs.pudu"
  testedApps <- runEntry "test-fixtures/stdlib/UsesTestClient.pudu"
  pure $ conjoin
    [ {-| Checked against a server written in the fixture that speaks the wire
          protocol, so what the client sends is observable: that a value is sent
          apart from the statement rather than pasted into it, that the challenge
          is answered without the password crossing, that a server which cannot
          prove it knows the password is refused, and that a failed transaction
          is undone rather than left open.

          The transaction surface is driven by hand as well as through the
          combinators, with the status read back at each step: a client that
          sent the statements without reading it cannot tell a transaction it is
          in from one the server closed under it. Returning to a savepoint is
          checked to keep the transaction open, which is the whole difference
          between it and a rollback, and the stub reports the status a real
          server would so a client treating the two alike cannot pass. Each of
          the four levels of protection is read off the wire, because a level
          written as text and misspelled is given the server's default silently
          — a server told an unknown level reports nothing until it matters.

          The message layer under all of that is read by hand too: the messages
          one query answers, in order, since a client reading them in the wrong
          order agrees with itself and with nothing else. All three transaction
          statuses are read from the letters a server sends, because a reader
          answering idle for whatever it did not recognise would pass a check
          that only asked about the status it was given. A lending ended by hand
          shows the copy naming the old one refusing to write while the new one
          writes, and a message larger than its budget is refused rather than
          read — which is what stops something claiming to be a server from
          naming a length this program then tries to hold. -}
      counterexample
        "a database client binds, authenticates, and rolls back"
        (database === Just "86")
    {-| The driver layer is an interface rather than an implementation — a
        driver is a record of functions, which is what lets a program choose
        which backends it admits — so it is checked against one written in the
        fixture that records what it was asked. What is checked is that each
        call arrived where it was addressed. That is the distinction the layer
        exists for: a client's `query` takes whatever connection is free, so a
        caller writing `BEGIN` through it puts the begin on one connection and
        the work on another, and nothing reports it — the transaction holds
        nothing, commits nothing, and what is left is rows that should have been
        undone. Every call through a transaction is therefore checked to have
        been recorded as the transaction's and not the client's, and an action
        that fails is checked to roll back rather than commit what it managed.
        Choosing a driver is checked at each way it can fail, and each failure
        is read for what it does *not* carry: a connection string holds the
        password, so an error naming the URI would put it wherever errors are
        logged. Two drivers accepting one scheme is refused rather than settled
        by order, which would make the backend a program talks to depend on how
        its driver list happened to be written. -}
    , counterexample
        "a call addressed to a transaction reaches the connection it holds"
        (addressed === Just "37")
    {-| The obligations [[ADR-0016]] places on an application: that a declared
        default is held like any other setting and can say where it came from,
        that a later layer wins over an earlier one, that a profile states its
        differences rather than replacing what it did not mention, that a read
        says what it expected when the text cannot be that, and — the property
        that only holds because an application is a value — that stages start
        in the order written, stop in the reverse of it, and unwind what came
        up when one of them refuses to. -}
    , counterexample
        "an application is a value that starts and stops in a written order"
        (wired === Just "69")
    {-| That placing text in a page cannot place markup in one: a script
        written into text renders as that text, a quote inside an attribute
        does not end the value and start another, and the ampersand is written
        before the rest so an entity arrives once rather than twice. -}
    , counterexample
        "text placed in a page stays text"
        (markup === Just "74")
    , counterexample
        "checked HTML builder destinations reject program-bearing values without compatibility drift"
        (checkedDestinations === Just "17")
    , counterexample
        "safe HTML streaming keeps text inert and boundary identifiers out of code contexts"
        (safeStreaming === Just "18")
    , counterexample
        "prepared HTML output flushes before delayed producers and remains bounded under backpressure"
        (incrementalHtml === Just "22")
    , counterexample
        "compact HTML plans join static runs without crossing typed slots"
        (compactMarkup === Just "39")
    {-| That a screen is a function from state to view, so the difference
        between two renders is exactly the difference the state made: an
        element that became a different element is replaced whole rather than
        reconciled, a list whose length changed replaces the node holding it,
        and applying the changes to the earlier screen gives the later one. -}
    , counterexample
        "two screens differ in what their state differs in"
        (screens === Just "37")
    , counterexample
        "deep HTML, JSON, and UI values render, differ, and patch exactly"
        (deepRenderers === Just "15")
    , counterexample
        "a native canvas clips and blends into exact bounded pixels"
        (canvas === Just "47")
    , counterexample
        "declarative layout places exact frames, names every control, and repaints only damage"
        (layout === Just "49")
    , counterexample
        "a screen routes input to tagged controls, rings focus, and repaints only what changed"
        (interaction === Just "31")
    , counterexample
        "a desktop window plan rejects unsafe extents before opening a device"
        (desktop === Just "8")
    , counterexample
        "bitmap text measures, wraps, and draws into exact pixels"
        (lettering === Just "22")
    , counterexample
        "PCM audio keeps exact samples, time, and WAV bytes and refuses malformed input"
        (sound === Just "43")
    , counterexample
        "an audio graph renders exact samples that do not depend on slice boundaries"
        (rendering === Just "24")
    , counterexample
        "device audio refuses invalid plans and PCM before hardware acquisition"
        (deviceAudio === Just "23")
    , counterexample
        "the Media Studio configuration admits bounded device playback"
        (studioConfiguration === Just "8")
    , counterexample
        "video timing stays exact across scales and tracks never overlap pictures"
        (timing === Just "20")
    {-| The refusals [[ADR-0017]] requires, each supplied with the attack it
        exists for and each paired with the legitimate version of the same
        thing: a message framed both by a length and by a chunked encoding, two
        lengths that disagree, a header value carrying a line break, a
        state-changing request from another site or from one that will not say,
        a redirect aimed off-site, a path climbing out of its root by an
        encoded ascent, and an address only the server can reach. -}
    , counterexample
        "the web layer refuses what it is supposed to refuse"
        (refused === Just "95")
    {-| That what a schema change should do is decided without a database: a
        migration edited after it was applied stops everything, because both
        databases report the same version from then on and nothing later can
        detect that their schemas differ; a version arriving below one already
        applied is refused rather than run out of order; a version below one is
        refused as not a version; and a rename is not an edit, because the
        digest is over what runs. -}
    , counterexample
        "a schema change is planned before a database is reached"
        (schemas === Just "23")
    {-| Applied against a real SQLite database, because what matters here is
        only visible in one: a migration and its record commit together, a
        failure part way through a migration leaves none of it behind while
        the ones before it stay, a refusal runs nothing at all, and a second
        run finds nothing to do. On PostgreSQL the lock is taken inside each
        migration's transaction, before the record is read again, so it ends
        with the transaction whichever way that goes. -}
    , counterexample
        "migrations apply once, whole or not at all, through any driver"
        (migrated === Just "26")
    {-| A connection URI is where text a person or an environment supplied
        becomes the address a program dials, so what the parser accepts is the
        whole of what it will connect to. Each refusal is one a URI could
        otherwise have talked its way past: another database's scheme, a
        missing `sslmode` where no TLS is available, an option nobody checks, a
        second at-sign hiding the real host, a path separator naming a
        different database, a port outside the range, an escape that is not
        one. The accepted forms sit beside them, because a parser that refuses
        everything is no safer and much less useful. -}
    , counterexample "a connection URI is read exactly, or refused"
        (connectionStrings === Just "41")
    {-| That the two questions asked from outside a process stay two
        questions: a liveness judgement is handed a reading rather than a
        connection and is declared comptime, so reaching a clock or a socket
        from one is refused by the compiler; a readiness judgement may consult
        what it needs; and an aggregate is as healthy as its unhealthiest
        part, because every other rule arranges for a failure not to count. -}
    , counterexample
        "restarting and receiving traffic are different questions"
        (probes === Just "29")
    {-| That a set of measurements is a value, so the one before a count is
        still there to compare against; that a metric states its unit where it
        is declared; and that how many label combinations one metric may have
        is bounded, with the combination that would exceed it refused and
        counted rather than evicting a series — an evicted counter restarts at
        zero, and a counter that falls is read as a restart. Declaring and
        recording are each reached through a bound naming that trait alone,
        which is what checks they are usable as methods: a registry is declared
        in one chain and a request is measured in another, which is how a
        program actually writes them. -}
    , counterexample
        "a metric cannot grow a series for every identifier it is handed"
        (measured === Just "49")
    {-| That a route which decided nothing cannot be written: the requirement
        is given in the same call as the handler, so a route needing nothing
        and a route somebody forgot stop being the same line; that not knowing
        who is asking and not being permitted are different answers with
        different statuses; and that a denial does not name what was missing,
        because doing that one route at a time maps the model. Every method a
        route can answer is written the same way, including one this module
        names no call for, so a protocol gaining a method does not gain a way
        to skip the check. The same pattern is decided under two methods, which
        is the case a router that keyed only on the path gets wrong. -}
    , counterexample
        "a route states what it requires or it is not a route"
        (permitted === Just "58")
    {-| That everything wrong is reported at once rather than the first thing,
        since a person correcting a form wants the whole list; that a failure
        says what was expected and never repeats what was submitted, so a
        message cannot become somewhere a script is rendered; and that nothing
        repairs its input, because a validator that trims is deciding what the
        sender meant. -}
    , counterexample
        "everything wrong is reported at once"
        (checked === Just "54")
    {-| That there is one renderer and it is the server's: the difference sent
        to a viewer is the difference the state made, applying it to what the
        viewer had gives what the server holds, an event the session never
        declared changes nothing and is counted, and rejoining after a drop
        sends a whole page rather than a difference against a screen nobody
        knows. -}
    , counterexample
        "a live screen sends the difference its state made"
        (driven === Just "35")
    {-| That a value cannot become part of a statement: a value spelling a
        whole statement stays one parameter, and the one place a parameter
        cannot help — a table or column name — is refused rather than quoted,
        since quoting correctly depends on the dialect and a quoted name that
        was wrong is an injection that looks handled. -}
    , counterexample
        "a value cannot become part of a statement"
        (statements === Just "53")
    {-| That a column which is not there and a column which held nothing are
        different answers, since the layer beneath cannot tell them apart and
        inheriting that turns a mistyped name into a data condition found
        later; and that a lookup expecting one row refuses both none and
        several, because answering the first of several is how a program acts
        on the wrong record with nothing appearing to go wrong. -}
    , counterexample
        "a missing column and an empty one are different answers"
        (mapped === Just "46")
    {-| That where a value came from is stated rather than searched for, since
        a binding that took the first hit across path, query, and body would
        let a caller move a value to reach a different path; that every field
        that was wrong is reported at once; and that a refusal names the fields
        and never the values, because a response is a place a submitted value
        would be rendered. -}
    , counterexample
        "a request binds from where it said, and refuses without echoing"
        (submitted === Just "38")
    {-| That a column is a value carrying its table and the type of what it
        holds, so naming one that does not exist is refused where it is
        written rather than when the statement runs, and comparing a column of
        text against a number does not compile. The established framework
        derives the query from a method name and finds a wrong property when
        the method is called. -}
    , counterexample
        "a column is a name the compiler knows"
        (columns === Just "30")
    {-| That a loaded value holds what was loaded and nothing else — no proxy,
        no attached session, nothing left to fetch — and that what belongs to
        many parents is read in one statement, because the interface takes a
        list of parents and answers a map. Reading for one parent is reading
        for a list of one, so the batched shape is the ordinary one. -}
    , counterexample
        "a loaded value is a value, and children load for many parents at once"
        (kept === Just "35")
    {-| The same store through any driver, against a real SQLite database: a
        write reports how many rows it changed although SQLite's driver states
        no count, a key naming nothing changes nothing and says so, a value
        spelling a statement is kept as that value, and children come back
        grouped from one statement. On PostgreSQL the count is read from the
        command tag and no transaction is opened for it. The SQLite connection
        underneath waits for another connection's lock rather than refusing at
        once, and files a violated constraint under its own category. -}
    , counterexample
        "a store reads and writes through any driver and counts what it changed"
        (keptThrough === Just "25")
    {-| Every capability of SQLite the driver binds, against a real database:
        a write's changed rows and inserted rowid, SQLite's own error
        messages, declared column types, text beyond ASCII and empty values
        kept exact, a cached statement reused, named parameters and expanded
        SQL, a savepoint undoing only its own work, blob reads and writes in
        place, the library version and change count, backup and restore, a
        read-only connection, a write-ahead log, file URIs only when asked
        for, and a closed connection refusing. -}
    , counterexample
        "SQLite answers with all of its capabilities"
        (sqliteFull === Just "26")
    {-| Engines are a kind: each bundled driver comes from the factory its
        engine names, states its capabilities, and is told apart by them
        rather than by its name; a write states its count last whichever
        engine answered it. -}
    , counterexample
        "each engine's driver comes from its factory and states its capabilities"
        (engines === Just "9")
    {-| That a statement of real shape holds together: every join, grouping, an
        aggregate, a condition on the group, ordering that says where nothing
        sorts, set operations, a named result, and row locking — composed into
        the shape a report takes, with the clauses in the order the language
        reads them and every value still a parameter however large it grew. -}
    , counterexample
        "a query written as one value keeps its values out of its text"
        (shaped === Just "60")
    {-| Every export of the statement builder and the shape written over it.
        The property both exist for is that nothing from outside reaches the
        text, so every check that could show a value leaking reads the text
        back and counts the values beside it: a builder that wrote a value into
        the text answers a statement carrying one value fewer, and the text
        alone would look right. Names are refused rather than quoted at each
        shape an injection arrives as — a quote, a space, a semicolon, a
        comment marker, a leading digit, a second dot — since a name quoted
        wrongly is an injection that looks handled. Two statements joined are
        the case placeholders make interesting: the second half must come out
        numbered after the first, and a builder that numbered each half when it
        was built answers a second half starting again at one, which the
        database reads as the first half's value. -}
    , counterexample
        "a value never reaches the text and a joined statement renumbers"
        (builtAndShaped === Just "135")
    {-| That a password is kept in a form which proves it later without
        holding it, and that the form carries the settings it was made with —
        so raising the work factor does not invalidate what is already stored,
        which is why a work factor kept elsewhere never gets raised. Every
        password gets its own salt, a form that cannot be read is a failure
        rather than one that matches nothing, and no refusal repeats the
        password it was given. -}
    , counterexample
        "a stored password proves itself without being held"
        (proved === Just "40")
    {-| That signing in always answers a session with a new name, which is the
        whole of the oldest attack against sessions — somebody arranges for a
        browser to hold a name they know, waits for a sign-in, then presents
        it. There is no call here that keeps a name across a change of
        privilege. Two bounds are kept because they answer different
        questions, the clock is given rather than read, and what travels is
        the name and nothing else. -}
    , counterexample
        "signing in always answers a session with a new name"
        (remembered === Just "48")
    {-| That one piece of work can be followed across every service that
        touched it, checked against the header the format itself publishes as
        an example. A header that cannot be read starts a new trace rather
        than refusing the request — the one place here where malformed input
        is not refused, because a service that fails over a malformed
        diagnostic has made the diagnosis into the outage. The recording
        decision travels rather than being retaken, and a span carries only
        what a program put on it. -}
    , counterexample
        "a piece of work can be followed across the services that touched it"
        (followed === Just "48")
    {-| That work a service does unasked is a value: which jobs are due is a
        pure function of the schedule and the moment, so an hourly job is
        checked in a millisecond. A job still running does not start a second
        and the skipped turn is counted; a job that fails is recorded and stays
        scheduled, because one bad night must not leave a nightly job silently
        dead; and it waits for its next turn rather than retrying at once,
        which would turn one failing dependency into a loop against it. The
        schedule is put together through a bound naming the scheduling trait
        alone, adding one job at a time rather than giving them all at once,
        which is how a service whose modules each schedule their own work writes
        it — and adding rather than setting is what keeps the last module from
        replacing the rest. A job is also asked whether it is due on its own,
        since that is what a scheduler handing jobs to workers asks of each. -}
    , counterexample
        "a job that fails is recorded and runs again"
        (scheduled === Just "45")
    {-| That a number chooses among the forms a language actually has rather
        than by comparing with one — French counting zero with one, three
        Slavic forms where the rule is not about being one, Arabic's forms for
        none and for two, and the languages with no distinction at all, each of
        which a singular-and-plural catalogue gets wrong. And that a missing
        translation is reportable rather than silent, which is the whole reason
        falling back to the original language is tolerable. The catalogue is
        written through a bound naming the saying trait alone, which is what
        checks a message and a counted message are both usable as methods — a
        catalogue is as many calls as a program has things to say, and written
        as wrapped calls the first message written read as the last one a
        reader reached. -}
    , counterexample
        "a number chooses the form the language has, and a gap can be found"
        (spoken === Just "68")
    {-| That a lookup answers fresh, stale, or nothing rather than a value or
        nothing. Two answers force a caller to treat an expired entry as an
        absent one, which is what makes every request for a much-read key
        recompute it at the same moment against whatever the cache was
        protecting. An absence is remembered too and for less time, the bound
        evicts what is least wanted rather than what is oldest, and reading a
        cache to report on it does not change what it reports. -}
    , counterexample
        "a lookup says whether what it found is still fresh"
        (cached === Just "50")
    {-| Six counts in two-digit slots: 10 desktop checks (every adapter record
        kind decoded, a screen restated from outside an input, a refused frame
        duration), 8 theme, 8 motion, 6 history, 7 list-windowing, and 9 keymap
        checks. Driving a real window runs only when a display is promised. -}
    , counterexample
        "a desktop app decodes input, themes, animates, undoes, windows lists, and binds shortcuts"
        (toolkit === Just "100808060709")
    {-| Controls read aloud with their state and updated only by their own
        events (12), and navigation: stacks, tabs, a split view, and modal
        presentation that blocks presses on the view beneath (15). -}
    , counterexample
        "desktop controls, navigation, and modals behave and are read aloud"
        (controls === Just "1215")
    {-| Settings saved and read back through nested directories (9), a menu
        bar validated against the keymap and read aloud with shortcuts (8),
        and focus held inside a presented dialog (4). -}
    , counterexample
        "an application saves settings, offers menus, and traps focus in dialogs"
        (shell === Just "90804")
    {-| Taps, drags, and long presses recognized from pointer phases (7),
        pointer records decoded (2), a slider set by taps and drags (6), and
        clipboard refusals explained (2). The shared clipboard itself is
        touched only when a run promises it may be. -}
    , counterexample
        "pointer gestures drive sliders and the clipboard reports what it holds"
        (pointing === Just "7020602")
    {-| Every role named (1); snapshots that keep reading order, parents,
        frames, focus, and names, and mark nothing for a non-control or
        missing focus (8); each refusal decode makes (7); and a forged
        session refused by expose and exposed (2). -}
    , counterexample
        "a layout's accessibility tree crosses to the window and back"
        (exposing === Just "1872")
    {-| Menu-bar records for a bar with a separator, a submenu, and bound and
        unbound commands (2); chosen commands decoded as signals (3); and a
        forged session refused by install and installed (2). -}
    , counterexample
        "a menu bar crosses to the platform and its choices come back"
        (menuBar === Just "232")
    , counterexample
        "list selection chooses single rows, ranges, toggles, and follows the keyboard"
        (selecting === Just "15")
    , counterexample
        "a grid places equal columns and lines up a short last row"
        (gridded === Just "5")
    , counterexample
        "strokes, gradients, and polygons paint exactly the pixels they describe"
        (stroked === Just "15")
    {-| Problem bodies, cursor pages, and idempotency keys, read as three
        counts packed into one number: 17 problem checks, 15 page checks, and
        18 idempotency checks, including a middleware run against a shared store
        that calls its handler once per key. -}
    , counterexample
        "failures, pages, and repeated requests answer by one contract"
        (contracts === Just "171518")
    {-| Events with an outbox (11), a router-checked API description (16), an
        application that refuses to build when its description and routes
        disagree (4), and calendar jobs on the work schedule (4), in two-digit
        slots. -}
    , counterexample
        "events, the API description, and calendar jobs connect through the application"
        (wiring === Just "11160404")
    , counterexample "sessions, caches and limits agree between instances of a service"
        (sharedStores === Just "148")
    , counterexample "a sign-in with a provider is checked end to end and keys are renewed"
        (signedIn === Just "70")
    , counterexample "settings and requests are read as types, with every problem named"
        (typedSettings === Just "33")
    , counterexample "jobs survive a restart, are tried again and are buried in the end"
        (queuedJobs === Just "54")
    , counterexample "an application answers its test client as it answers a connection"
        (testedApps === Just "44")
    ]
