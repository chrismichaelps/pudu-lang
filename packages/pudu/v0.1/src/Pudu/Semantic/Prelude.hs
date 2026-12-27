{-| @Semantic.Prelude.Module — names wired-in types and the implicit prelude -}
module Pudu.Semantic.Prelude
  ( isPreludeModule
  , preludeTraitNames
  , preludeTypeNames
  , preludeValueNames
  , wiredInTypeNames
  ) where

import Data.List.NonEmpty (NonEmpty (..))
import qualified Data.List.NonEmpty as NonEmpty
import Data.Text (Text)
import Pudu.FloatKernel (floatKernelName, floatKernels)
import Pudu.LaneKernel (laneKernelName, laneKernels)
import Pudu.Frontend.Syntax.Name (ModuleName (..))

{-| Types the compiler knows without any library: the builtin set enumerated by
    @grammar/pudu@, plus the compiler-controlled @Copy@ marker. These are wired
    in rather than declared, so no module can remove them. -}
wiredInTypeNames :: [Text]
wiredInTypeNames =
  [ "Int8", "Int16", "Int32", "Int64", "Int128", "Int"
  , "UInt8", "UInt16", "UInt32", "UInt64", "UInt128", "UInt"
  , "Float32", "Float64", "Float"
  , "Bool", "Char", "Str", "Never", "BigInt", "Decimal"
  , "Option", "Result", "Array", "Task", "Map", "Set", "Bytes", "Buckets"
  , "Range"
  , "Copy"
  ]

{-| Type-namespace names the implicit prelude module supplies. These are library
    declarations, not wired-in types: a module may shadow them, and an explicit
    prelude import replaces the implicit one entirely. -}
preludeTypeNames :: [Text]
preludeTypeNames =
  [ "Drop", "Send", "Sync", "Iterator", "IntoIterator", "From"
  , "Overflow", "DivisionByZero"
  ]

{-| The traits among the names above and the wired-in ones. -}
preludeTraitNames :: [Text]
preludeTraitNames = ["Copy", "Drop", "Send", "Sync", "Iterator", "IntoIterator", "From"]

{-| Value-namespace names the implicit prelude module supplies, including the
    constructors of the wired-in `Option` and `Result` sums: their types exist
    without a declaration, so their variants must too. -}
preludeValueNames :: [Text]
preludeValueNames =
  [ "panic", "charFromCode", "mapOf", "setOf", "bytesOf", "bucketsOf", "mixHash", "show", "display", "convertInteger"
  , "multiMapAdd", "multiMapContains"
  , "wordMapUnion", "wordMapIntersection", "wordMapDifference", "wordMapSymmetricDifference"
  , "wordMapIsSubsetOf", "wordMapIsDisjointFrom"
  , "wordMapPopCount", "wordMapMembers", "sha256Of", "sha512Of", "sha3_256Of", "sha3_512Of", "blake2b256Of", "blake2b512Of", "checksumOf", "hmacSha512Of", "constantTimeEqual", "sealBytes", "openSealedBytes", "verifyRsaSha256", "verifyEcdsaSha256", "x25519PublicKeyRaw", "x25519SharedSecretRaw", "ed25519PublicKeyRaw", "ed25519SignRaw", "ed25519VerifyRaw", "hmacSha256Of", "deriveKey", "hashOf"
  , "audioToneBytes", "audioRampBytes"
  , "bufferAlloc", "bufferReadU64", "bufferWriteU64", "bufferScanU64", "bufferCopy", "bytesXor", "bytesJoin", "bufferSize"
  , "textByteAt", "textByteSize", "textByteSlice", "textByteFind", "textByteFindLast", "textScalarAt"
  , "bufferReadI64", "bufferWriteI64", "bufferReadF64", "bufferWriteF64", "bufferReadU32", "bufferWriteU32"
  , "bufferFill", "bufferCompare"
  , "columnSumU64", "columnMinU64", "columnMaxU64", "columnFilterGtU64", "columnProjectU64"
  , "columnSumF64", "columnMinF64", "columnMaxF64", "columnFilterGtF64", "columnFilterLtF64"
  , "columnProjectF64", "columnAddF64", "columnBitmapAnd", "columnBitmapOr", "columnBitmapNot", "columnBitmapCount"
  , "columnSortIndicesU64", "columnSortIndicesF64", "columnBinarySearchU64", "columnBinarySearchF64"
  , "columnGatherU64", "columnGatherF64"
  , "swissTableEmpty", "swissTableLookup", "swissTableInsert", "swissTableDelete", "swissTableEntries", "swissTableSize"
  , "csvRecords", "jsonDecode", "jsonEncode", "htmlRender", "httpHeaderPairs", "urlEncodeComponent", "regexIsMatch", "regexFindSlots", "regexFindAllSlots", "binaryEncode", "binaryDecode", "xmlDecode"

  , "decimalOf", "decimalFromInt", "decimalScale", "decimalToInt", "decimalToFloat"
  , "decimalDivide", "decimalRound"
  , "Some", "None", "Ok", "Err"
  ]
    <> map floatKernelName floatKernels
    <> map laneKernelName laneKernels
    <> effectValueNames

{-| The effects the runtime provides, which are prelude values like any other:
    a module may shadow one, and an explicit prelude import replaces them all. -}
effectValueNames :: [Text]
effectValueNames =
  [ "print", "printError", "printPart", "printErrorPart", "readLine"
  , "readFile", "writeFile", "appendFile", "fileExists", "removeFile"
  , "signalWatchStop", "signalStopRequested"
  , "spawnProgram", "childReadChunk", "childReadErrorChunk", "childWriteChunk"
  , "childCloseInput", "childWait", "childWaitWithin", "childStop"
  , "listDirectory", "createDirectory"
  , "renamePath", "writeFileAtomically", "createTemporaryFile", "createDirectoryExclusive", "removeEmptyDirectory"
  , "permissionsOf", "setPermissionsOf", "pathIsSymbolicLink", "createSymbolicLink"
  , "canonicalPath", "fileSize", "modifiedTime", "executablePath", "directoryExists"
  , "openReader", "openWriter", "openAppender"
  , "readChunk", "seekReader", "writeChunk", "flushWriter", "closeHandle"
  , "tcpListen", "tcpAccept", "tcpConnect", "tcpConnectWithin"
  , "socketSend", "socketSendWithin", "socketReceive", "socketReceiveWithin", "socketAwait"
  , "socketClose", "socketPeer", "socketPort", "socketFinish"
  , "udpBind", "udpSendTo", "udpRecvFromWithin", "unixListen", "unixConnect", "netResolve", "socketSetNoDelay", "socketSetKeepAlive"
  , "gzipCompress", "gzipDecompress", "deflateRaw", "inflateRaw", "tlsUpgradeWithin", "tlsConnect", "tlsConnectWithin", "tlsSend", "tlsSendWithin"
  , "tlsReceive", "tlsReceiveWithin", "tlsAwait", "tlsClose", "tlsCloseWithin", "tlsPeer"
  , "spawnThread", "attemptAction", "attemptTracedAction", "joinThread", "sleepMillis"
  , "channelOpen", "channelPush", "channelPull", "channelWaiting", "channelFinish"
  , "channelPullWithin"
  , "mutexOpen", "mutexAcquire", "mutexAcquireWithin", "mutexRelease"
  , "cellOpen", "cellGet", "cellSwap"
  , "cellDispose", "mutexDispose", "mutexClose", "forgetThread"
  , "atomicOpen", "atomicLoad", "atomicStore", "atomicSwap", "atomicFetchAdd", "atomicCompareExchange", "atomicDispose"
  , "rwLockOpen", "rwLockReadAcquire", "rwLockReadRelease", "rwLockWriteAcquire", "rwLockWriteRelease", "rwLockDispose"
  , "secureRandomBytes"
  , "desktopOpen", "desktopPresent", "desktopPump", "desktopInputs", "desktopConfigure", "desktopClipboardRead", "desktopClipboardWrite", "desktopAccessibility", "desktopAccessibilityReport", "desktopMenu", "desktopMenuReport", "desktopClose", "webviewSend", "webviewPump", "webviewEvents", "webviewBody", "webviewRespond", "vaultAvailable", "vaultStore", "vaultRead", "vaultDelete", "audioDevicePlay"
  , "audioStreamOpen", "audioStreamWrite", "audioStreamPause", "audioStreamResume"
  , "audioStreamVolume", "audioStreamSnapshot", "audioStreamClose"
  , "arguments", "environment", "temporaryPath", "userHome"
  , "pathSeparators", "searchSeparator", "exit", "clock", "clockNanos"
  , "now", "zoneOffset", "formatTime", "parseTime", "runProgram"
  , "spawnProgramWith"
  ]

{-| The implicit import is suppressed by an explicit import of the same module,
    matching how an explicit `import Prelude` overrides the implicit one in
    an implicitly imported module. -}
isPreludeModule :: ModuleName -> Bool
isPreludeModule (ModuleName segments) = NonEmpty.toList segments == preludeSegments

preludeSegments :: [Text]
preludeSegments = NonEmpty.toList preludePath

preludePath :: NonEmpty Text
preludePath = "Core" :| ["Prelude"]
