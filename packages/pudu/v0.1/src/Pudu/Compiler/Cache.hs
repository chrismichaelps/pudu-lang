{-| @Compiler.Cache.Module — keeps unchanged modules' compiled products across runs -}
module Pudu.Compiler.Cache
  ( ProductCache
  , CheckedProduct (..)
  , StoredImage
  , StoredModule (..)
  , checkedName
  , disabledCache
  , graphFingerprint
  , hostedName
  , interfaceFingerprint
  , interfaceKey
  , libraryPack
  , lookupChecked
  , lookupFrontend
  , lookupImage
  , openProductCache
  , openProductCacheAt
  , openCollectingCache
  , collectedEntries
  , pruneProducts
  , recordWords
  , sourceFingerprint
  , sourceWords
  , storeChecked
  , storeFrontend
  , storeImage
  , lookupVerdict
  , storeVerdict
  ) where

import Control.Exception (IOException, mask, onException, try)
import Control.Monad (forM_, when)
import Crypto.Hash (Blake2b_256, Context, Digest, hash, hashFinalize, hashInit, hashUpdate)
import qualified Data.ByteArray as ByteArray
import qualified Data.ByteString as ByteString
import Data.ByteString (ByteString)
import Data.Char (isHexDigit)
import qualified Data.Map.Strict as Map
import Data.Map.Strict (Map)
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.Encoding as Encoding
import Pudu.Cache.Location (cacheRoot, compilerIdentity, hexDigest)
import Pudu.Cache.Pack (Pack, openPack, readPacked)
import GHC.Generics (Generic)
import Pudu.Cache.Persist (Persist, Sources (..), decodeAmong, decodeWith, encodeAmong, encodeFor)
import Pudu.Compiler.Library (libraryRoots)
import Pudu.Compiler.Vocabulary (Words)
import Data.Maybe (isJust, isNothing, listToMaybe)
import qualified Data.Set as Set
import Pudu.Eval.Frozen (Frozen)
import Pudu.Frontend.Syntax.Stored ()
import Pudu.Frontend.Syntax.Provenance (cacheableDeclarations, cacheableModule, cacheableSpan)
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Name (ModuleName)
import Pudu.Frontend.Syntax.Tree (Declaration (..), Function (..), Impl (..), Module (..), Trait (..))
import Pudu.Semantic.Interface (moduleExportKeys, moduleExports)
import Pudu.Type.Interface
  ( interfaceBindings
  , interfaceDeclarations
  , interfaceDefaults
  , interfaceImports
  , interfacePrivateDeclarations
  , interfaceSkeleton
  )
import Data.IORef (IORef, modifyIORef', newIORef, readIORef, writeIORef)
import Pudu.Source (Source, SourceName (..), Span, newSource, sourceDigest)
import Pudu.Version (identityText)
import System.Directory
  ( createDirectoryIfMissing
  , doesDirectoryExist
  , getModificationTime
  , listDirectory
  , removeDirectoryRecursive
  , removeFile
  , renameFile
  )
import Data.List (isPrefixOf, partition, sortOn)
import Data.Time.Clock (UTCTime)
import System.FilePath ((</>))
import System.IO (Handle, hClose, openBinaryTempFile)

{-| Where compiled products are kept between runs, or nowhere.

    Each run of the compiler used to lex, parse, and check every module it
    reached, the standard library included, although almost none of them had
    changed since the last run. A product is stored under the fingerprint of
    everything it was made from, so a lookup either finds the product of exactly
    this input or finds nothing: there is no entry that can be stale, only
    entries that are never asked for again.

    Products live in a directory named by the compiler that made them — its
    version and the size and time of its executable — so a rebuilt or upgraded
    compiler reads none of its predecessor's, and removes them. -}
data ProductCache = ProductCache
  { cacheDirectory :: !(Maybe FilePath)
  {-| Entries held in memory instead of a directory: what a build collects
      to carry in a bundle, and what a bundle starts from. -}
  , cacheMemory :: !(Maybe (IORef (Map String ByteString)))
  {-| A source no module is, which spans are written against when only what a
      declaration says matters and not where it was written. -}
  , cacheDetached :: !(Maybe Source)
  {-| Whether this compile stored anything, which is when pruning is due. -}
  , cacheStored :: !(Maybe (IORef Bool))
  {-| Each source's interface key, by the source's digest, as its frontend
      was produced this compile. -}
  , cacheKeys :: !(Maybe (IORef (Map ByteString ByteString)))
  {-| Each source's words, known whether or not its tree could be stored. -}
  , cacheWords :: !(Maybe (IORef (Map ByteString Words)))
  {-| Products that came with the library, which are read and never written. -}
  , cachePack :: !(Maybe Pack)
  }

disabledCache :: ProductCache
disabledCache = ProductCache Nothing Nothing Nothing Nothing Nothing Nothing Nothing

{-| What a module's check produced that running it needs: the tree after
    expansion and what each integer literal became. Only a module that
    compiled without a diagnostic is stored, so a diagnostic is always
    produced fresh, by the compiler that reports it. -}
data CheckedProduct = CheckedProduct
  { checkedModule :: ~Module
  , checkedIntegerKinds :: ~(Map Span Text)
  , checkedFolded :: ~(Map Text Frozen)
  }

{-| Open the cache the environment asks for.

    `PUDU_CACHE=off` turns it off, any other value names the directory, and
    otherwise it is the user's cache directory. The products that came with the
    library are read wherever that is, and when it cannot be opened at all. -}
openProductCache :: IO ProductCache
openProductCache = cacheRoot >>= maybe (pure disabledCache) (\root -> do
  libraries <- libraryRoots
  carried <- maybe (pure Nothing) (openPack identityText . libraryPack) (listToMaybe libraries)
  opened <- openProductCacheAt root
  base <- if isNothing (cacheDirectory opened) && isJust carried then openedCache Nothing Nothing else pure opened
  pure base{cachePack = carried})

{-| Where a library's products are kept: in the library, under a name no module
    can have. -}
libraryPack :: FilePath -> FilePath
libraryPack root = root </> ".products"

{-| Open a cache rooted at a directory, which is created if it is missing. A
    cache that cannot be opened is no cache: compiling never depends on one. -}
openProductCacheAt :: FilePath -> IO ProductCache
openProductCacheAt root = do
  opened <- try $ do
    identity <- compilerIdentity
    let directory = root </> identity
    already <- doesDirectoryExist directory
    when (not already) $ do
      createDirectoryIfMissing True directory
      pruneOthers root identity
    pure directory
  case opened :: Either IOException FilePath of
    Right directory -> openedCache (Just directory) Nothing
    Left _ -> pure disabledCache

{-| A cache held in memory, seeded with entries as a directory holds them,
    digest included. It has no root, so it reads and prunes no directory. -}
openCollectingCache :: Map String ByteString -> IO ProductCache
openCollectingCache seed = do
  memory <- newIORef seed
  openedCache Nothing (Just memory)

openedCache :: Maybe FilePath -> Maybe (IORef (Map String ByteString)) -> IO ProductCache
openedCache directory memory = do
  detached <- newSource (SourceName "\0interface") ""
  stored <- newIORef False
  keys <- newIORef Map.empty
  wordsHeld <- newIORef Map.empty
  pure (ProductCache directory memory (Just detached) (Just stored) (Just keys) (Just wordsHeld) Nothing)

{-| Every entry a cache in memory holds, as a directory would hold it. -}
collectedEntries :: ProductCache -> IO (Map String ByteString)
collectedEntries cache = maybe (pure Map.empty) readIORef (cacheMemory cache)


{-| Remove what other compilers left, which this one can never read. Only
    directories named the way this module names them are touched. -}
pruneOthers :: FilePath -> String -> IO ()
pruneOthers root identity = do
  entries <- listDirectory root
  forM_ entries $ \entry ->
    when (entry /= identity && length entry == 64 && all isHexDigit entry) $ do
      isDirectory <- doesDirectoryExist (root </> entry)
      when isDirectory $ do
        _ <- try (removeDirectoryRecursive (root </> entry)) :: IO (Either IOException ())
        pure ()

{-| A source's text, as the key its products are stored under. -}
sourceFingerprint :: Source -> ByteString
sourceFingerprint = sourceDigest

{-| The modules a check can observe, as one key. Which those are is decided
    by [[Compiler Reach]]; a checked product is valid for every program in
    which they are the same. -}
graphFingerprint :: [(Text, ByteString)] -> ByteString
graphFingerprint modules =
  ByteArray.convert $ hashFinalize $ foldl step (hashInit :: HashContext) modules
 where
  step context (name, fingerprint) =
    hashUpdate (hashUpdate context (Encoding.encodeUtf8 name <> "\0")) fingerprint

type HashContext = Context Blake2b_256

{-| A parsed module, the fingerprint of the interface it presents to the
    modules that import it, and its words. All are functions of the text alone, so they are
    stored together and read together, and the fingerprint is read without
    reading any declaration. -}
lookupFrontend :: ProductCache -> Source -> IO (Maybe Module)
lookupFrontend cache source = do
  found <- withEntry cache (entryName "frontend" [sourceFingerprint source]) (decodeWith source)
  case found of
    Just ((key, held), parsed) -> do
      recordKey cache source key
      recordWords cache source held
      pure (Just parsed)
    Nothing -> pure Nothing

{-| Store a parse that produced no diagnostic, with its interface key.

    The key is always recorded; the tree is written only when every span in
    it belongs to the source, the same rule as 'storeChecked'. Declarations
    the expander generates carry spans with an origin, and a stored function
    body holding one could not be read back when it is first called. -}
storeFrontend :: ProductCache -> Source -> Words -> Module -> IO ()
storeFrontend cache source held parsed = case interfaceFingerprint cache parsed of
  Nothing -> pure ()
  Just key -> do
    recordKey cache source key
    when (cacheableModule (Sources source []) parsed) $
      writeEntry cache (entryName "frontend" [sourceFingerprint source]) (encodeFor source ((key, held), parsed))

recordKey :: ProductCache -> Source -> ByteString -> IO ()
recordKey cache source key =
  mapM_ (\keys -> modifyIORef' keys (Map.insert (sourceFingerprint source) key)) (cacheKeys cache)

{-| Keep a source's words for the keys of this compile. A module whose tree
    cannot be stored still decides what the others can observe. -}
recordWords :: ProductCache -> Source -> Words -> IO ()
recordWords cache source held =
  mapM_ (\known -> modifyIORef' known (Map.insert (sourceFingerprint source) held)) (cacheWords cache)

sourceWords :: ProductCache -> Source -> IO (Maybe Words)
sourceWords cache source = case cacheWords cache of
  Nothing -> pure Nothing
  Just known -> Map.lookup (sourceFingerprint source) <$> readIORef known

{-| The key a module presents to the modules importing it, or its whole text
    when its interface was never formed — a module that did not parse cleanly
    is keyed by everything it says. -}
interfaceKey :: ProductCache -> Source -> IO ByteString
interfaceKey cache source = case cacheKeys cache of
  Nothing -> pure (sourceFingerprint source)
  Just keys -> Map.findWithDefault (sourceFingerprint source) (sourceFingerprint source) <$> readIORef keys

{-| What another module can observe of this one, as a key: its imports, its
    body-free exported declarations and private type shells, the constants it
    exports and their annotations, which trait members have defaults, and every
    name it exports, together with observable compile-time code and initializers.

    Positions are left out — every span is written against a source no module
    has — so moving a declaration, or editing an ordinary runtime body, leaves the
    key where it was, and the checked products of every other module stay
    reusable. A change another module could see changes the key. -}
interfaceFingerprint :: ProductCache -> Module -> Maybe ByteString
interfaceFingerprint cache parsed = against <$> cacheDetached cache
 where
  skeleton = interfaceSkeleton parsed
  against detached =
    let encoded = encodeFor detached
          ( ( interfaceImports skeleton
            , interfaceDeclarations skeleton
            )
          , ( ( interfacePrivateDeclarations skeleton
              , interfaceBindings skeleton
              )
            , compiletimeDeclarations parsed
            )
          )
        described = Encoding.encodeUtf8 $ Text.pack $ show
          ( Set.toList (interfaceDefaults skeleton)
          , moduleExportKeys (moduleExports parsed)
          )
     in ByteArray.convert (hash (encoded <> "\0" <> described) :: Digest Blake2b_256)

{-| Consumers can embed these results in generated syntax or frozen constants.
    Their ordinary runtime counterparts retain body-free interface keys. -}
compiletimeDeclarations :: Module -> [Located Declaration]
compiletimeDeclarations = foldr keep [] . moduleDeclarations
 where
  keep located@(Located at declaration) rest = case declaration of
    DeriveDeclaration _ -> located : rest
    MacroDeclaration _ -> located : rest
    BindingDeclaration {} -> located : rest
    FunctionDeclaration value | functionComptime value -> located : rest
    ImplDeclaration value
      | let members = filter (functionComptime . locatedValue) (implFunctions value)
      , not (null members) -> Located at (ImplDeclaration value{implFunctions = members}) : rest
    TraitDeclaration value
      | let members = filter (functionComptime . locatedValue) (traitMembers value)
      , not (null members) -> Located at (TraitDeclaration value{traitMembers = members}) : rest
    _ -> rest

{-| The name a module's checked product is kept under. -}
checkedName :: ByteString -> Source -> String
checkedName graph source = entryName "checked" [graph, sourceFingerprint source]

{-| The name for a module holding implementations other modules asked for, or
    nothing when one of them cannot be stored. It stands for the module's own
    text and what its check observes, for what each requester's check observes,
    and for the implementations themselves with their positions in the
    requesters' texts. -}
hostedName :: ByteString -> [(Text, ByteString)] -> Sources -> [Located Declaration] -> Maybe String
hostedName graph requesters sources given
  | cacheableDeclarations sources given = Just $ entryName "hosted"
      [ graphFingerprint (("", graph) : requesters <> [("\0given", encodeAmong sources given)])
      , sourceFingerprint (ownSource sources)
      ]
  | otherwise = Nothing

lookupChecked :: ProductCache -> String -> Sources -> IO (Maybe CheckedProduct)
lookupChecked cache name sources =
  withEntry cache name $ \bytes ->
    {-| Read only when used. The entry's digest was checked before this runs,
        so what is read is what was written by this compiler. A check never
        reads the tree it would run; a run reads it as it loads. -}
    let decoded :: ((Module, [(Span, Text)]), [(Text, Frozen)])
        decoded = case decodeAmong sources bytes of
          Just value -> value
          Nothing -> error "pudu: a stored module could not be read; run with PUDU_CACHE=off"
     in Just
          ( CheckedProduct
              (fst (fst decoded))
              (Map.fromList (snd (fst decoded)))
              (Map.fromList (snd decoded))
          )

{-| Store a checked product when every span in it can be read back, answering
    whether it could. -}
storeChecked :: ProductCache -> String -> Sources -> CheckedProduct -> IO Bool
storeChecked cache name sources stored = case (cacheMemory cache, cacheDirectory cache) of
  (Nothing, Nothing) -> pure False
  _ | cacheableModule sources (checkedModule stored)
      && all (cacheableSpan sources) (Map.keys (checkedIntegerKinds stored)) ->
        True <$ writeEntry cache name
          ( encodeAmong sources
            ( (checkedModule stored, Map.toList (checkedIntegerKinds stored))
            , Map.toList (checkedFolded stored)
            )
          )
    | otherwise -> pure False

{-| How a program starts again without being compiled: each module in link
    order, the root last, after a digest of what the search for them depended
    on. -}
type StoredImage = (ByteString, [StoredModule])

{-| One module of an image: the digest of its text, the name of the product it
    was settled as, and the modules that product's spans also point into. -}
data StoredModule = StoredModule
  { storedName :: !ModuleName
  , storedDigest :: !ByteString
  , storedProduct :: !Text
  , storedGuests :: ![ModuleName]
  }
  deriving stock (Generic)

instance Persist StoredModule

lookupImage :: ProductCache -> [ByteString] -> IO (Maybe StoredImage)
lookupImage cache key = case cacheDetached cache of
  Nothing -> pure Nothing
  Just detached -> withEntry cache (imageName key) (decodeWith detached)

storeImage :: ProductCache -> [ByteString] -> StoredImage -> IO ()
storeImage cache key image = case cacheDetached cache of
  Nothing -> pure ()
  Just detached -> writeEntry cache (imageName key) (encodeFor detached image)

{-| What a clean verdict was judged from and what its judge answered, under the key of what was judged. -}
lookupVerdict :: ProductCache -> [ByteString] -> IO (Maybe ((ByteString, Int), [(Text, ByteString)]))
lookupVerdict cache key = case cacheDetached cache of
  Nothing -> pure Nothing
  Just detached -> withEntry cache (verdictName key) (decodeWith detached)

storeVerdict :: ProductCache -> [ByteString] -> ((ByteString, Int), [(Text, ByteString)]) -> IO ()
storeVerdict cache key judged = case cacheDetached cache of
  Nothing -> pure ()
  Just detached -> writeEntry cache (verdictName key) (encodeFor detached judged)

{-| Verdicts are named apart from products, so each kind has its own bound. -}
verdictName :: [ByteString] -> String
verdictName key = verdictPrefix <> entryName "verdict" [ByteString.intercalate "\0" key]

{-| An image holds names and digests as a verdict does, and is bounded with
    them. -}
imageName :: [ByteString] -> String
imageName key = verdictPrefix <> entryName "image" [ByteString.intercalate "\0" key]

verdictPrefix :: String
verdictPrefix = "verdict-"

entryName :: Text -> [ByteString] -> String
entryName kind parts =
  hexDigest (hash (ByteString.concat (Encoding.encodeUtf8 kind : "\0" : parts)) :: Digest Blake2b_256)

{-| The stored payload followed by a digest of it and of its name: a file cut
    short, damaged on disk, or standing under another entry's name fails the
    comparison and is a miss. -}
withEntry :: ProductCache -> String -> (ByteString -> Maybe a) -> IO (Maybe a)
withEntry cache name decode = case (cacheMemory cache, cacheDirectory cache) of
  (Just memory, _) -> do
    held <- readIORef memory
    pure (Map.lookup name held >>= verified . Right >>= decode)
  (Nothing, directory) -> do
    carried <- maybe (pure Nothing) (`readPacked` name) (cachePack cache)
    case carried >>= verified . Right >>= decode of
      Just found -> pure (Just found)
      Nothing -> case directory of
        Nothing -> pure Nothing
        Just held -> do
          loaded <- try (ByteString.readFile (held </> name))
          pure (verified loaded >>= decode)
 where
  verified :: Either IOException ByteString -> Maybe ByteString
  verified loaded = case loaded of
    Right bytes | ByteString.length bytes >= digestSize ->
      let (payload, digest) = ByteString.splitAt (ByteString.length bytes - digestSize) bytes
       in if digest == checksum name payload then Just payload else Nothing
    _ -> Nothing

{-| Written beside its final name and renamed into place, so a reader sees a
    whole entry or none, however many compilers write at once. Work
    interrupted part way, as the language server interrupts an analysis no
    longer needed, removes the partial file before the interruption goes on. -}
writeEntry :: ProductCache -> String -> ByteString -> IO ()
writeEntry cache name payload = case (cacheMemory cache, cacheDirectory cache) of
  (Just memory, _) -> do
    modifyIORef' memory (Map.insert name (payload <> checksum name payload))
    mapM_ (`writeIORef` True) (cacheStored cache)
  (Nothing, Nothing) -> pure ()
  (Nothing, Just directory) -> mask $ \restore -> do
    opened <- try (openBinaryTempFile directory (name <> ".tmp"))
    case opened :: Either IOException (FilePath, Handle) of
      Left _ -> pure ()
      Right (temporary, handle) -> do
        let discard = do
              _ <- try (hClose handle) :: IO (Either IOException ())
              _ <- try (removeFile temporary) :: IO (Either IOException ())
              pure ()
        written <- try $ restore (do
          ByteString.hPut handle payload
          ByteString.hPut handle (checksum name payload)
          hClose handle
          renameFile temporary (directory </> name)) `onException` discard
        case written :: Either IOException () of
          Right () -> mapM_ (`writeIORef` True) (cacheStored cache)
          Left _ -> pure ()

{-| Keep the cache to a bounded number of entries, removing the least recently
    used first.

    Every edit to a module stores new products under new keys and the old ones
    are never asked for again, so without a bound the directory grows for as
    long as anyone edits. Run after a compile that stored something; a compile
    that only read never grows the cache. -}
pruneProducts :: ProductCache -> IO ()
pruneProducts cache = case (cacheDirectory cache, cacheStored cache) of
  (Just directory, Just stored) -> do
    wrote <- readIORef stored
    when wrote (pruneIn directory)
  _ -> pure ()
 where
  pruneIn directory = do
    listed <- try (listDirectory directory)
    case listed :: Either IOException [FilePath] of
      Left _ -> pure ()
      Right entries -> do
        let (verdicts, products) = partition (verdictPrefix `isPrefixOf`) entries
        pruneTo directory entryLimit products
        pruneTo directory verdictLimit verdicts
  pruneTo directory limit entries = when (length entries > limit) $ do
    dated <- mapM (dateOf directory) entries
    let known = sortOn snd [(entry, time) | (entry, Just time) <- dated]
    forM_ (take (length known - limit `div` 2) known) $ \(entry, _) -> do
      _ <- try (removeFile (directory </> entry)) :: IO (Either IOException ())
      pure ()
  dateOf directory entry = do
    dated <- try (getModificationTime (directory </> entry))
    pure (entry, either (const Nothing) Just (dated :: Either IOException UTCTime))

{-| About forty megabytes at the size a standard-library module's products
    take; halved when exceeded, so pruning is rare. -}
entryLimit :: Int
entryLimit = 4096

{-| A verdict holds only names and digests, so many more of them are kept than
    products: checking a large project writes several products for every file
    and must not remove the verdicts it has just reached. -}
verdictLimit :: Int
verdictLimit = 32768

{-| A name holds no zero byte, so the name and the payload cannot trade bytes. -}
checksum :: String -> ByteString -> ByteString
checksum name payload = ByteArray.convert (hash (Encoding.encodeUtf8 (Text.pack name) <> "\0" <> payload) :: Digest Blake2b_256)

digestSize :: Int
digestSize = 32

