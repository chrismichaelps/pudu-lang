{-| @Eval.Builtin.Definition — names the evaluator's wired-in functions. -}
module Pudu.Eval.Builtin.Definition
  ( Builtin (..)
  , builtinName
  ) where

import Data.Text (Text)
import Pudu.FloatKernel (FloatKernel, floatKernelName)
import Pudu.LaneKernel (LaneKernel, laneKernelName)

{-| A wired-in function the evaluator recognizes by name rather than by closure. -}
data Builtin
  = PanicBuiltin
  | CharFromCodeBuiltin
  | MapOfBuiltin
  | SetOfBuiltin
  | BytesOfBuiltin
  | BucketsOfBuiltin
  | ShowBuiltin
  | DisplayBuiltin
  | PrintBuiltin
  | PrintErrorBuiltin
  | PrintPartBuiltin
  | PrintErrorPartBuiltin
  | ReadLineBuiltin
  | ReadFileBuiltin
  | WriteFileBuiltin
  | AppendFileBuiltin
  | FileExistsBuiltin
  | Sha512Builtin
  | Sha3_256Builtin
  | Sha3_512Builtin
  | Blake2b256Builtin
  | Blake2b512Builtin
  | ChecksumBuiltin
  | HmacSha512Builtin
  | ConstantTimeEqualBuiltin
  | SpawnBuiltin
  | SpawnWithBuiltin
  | ChildReadBuiltin
  | ChildReadErrorBuiltin
  | ChildWriteBuiltin
  | ChildCloseInputBuiltin
  | ChildWaitBuiltin
  | ChildWaitWithinBuiltin
  | ChildStopBuiltin
  | DeflateBuiltin
  | InflateBuiltin
  | VerifyRsaBuiltin
  | VerifyEcdsaBuiltin
  | X25519PublicBuiltin
  | X25519SharedBuiltin
  | Ed25519PublicBuiltin
  | Ed25519SignBuiltin
  | Ed25519VerifyBuiltin
  | SealBuiltin
  | OpenSealedBuiltin
  | SignalWatchStopBuiltin
  | SignalStopRequestedBuiltin
  | RemoveFileBuiltin
  | ListDirectoryBuiltin
  | OpenReaderBuiltin
  | OpenWriterBuiltin
  | OpenAppenderBuiltin
  | ReadChunkBuiltin
  | SeekReaderBuiltin
  | WriteChunkBuiltin
  | FlushWriterBuiltin
  | CloseHandleBuiltin
  | TcpListenBuiltin
  | TcpAcceptBuiltin
  | TcpConnectBuiltin
  | TcpConnectWithinBuiltin
  | SocketSendBuiltin
  | SocketSendWithinBuiltin
  | SocketReceiveBuiltin
  | SocketReceiveWithinBuiltin
  | SocketAwaitBuiltin
  | SocketCloseBuiltin
  | SocketPeerBuiltin
  | SocketPortBuiltin
  | SocketFinishBuiltin
  | UdpBindBuiltin
  | UdpSendToBuiltin
  | UdpRecvFromWithinBuiltin
  | UnixListenBuiltin
  | UnixConnectBuiltin
  | NetResolveBuiltin
  | SocketSetNoDelayBuiltin
  | SocketSetKeepAliveBuiltin
  | TlsConnectBuiltin
  | GzipCompressBuiltin
  | GzipDecompressBuiltin
  | TlsUpgradeWithinBuiltin
  | TlsConnectWithinBuiltin
  | TlsSendBuiltin
  | TlsSendWithinBuiltin
  | TlsReceiveBuiltin
  | TlsReceiveWithinBuiltin
  | TlsAwaitBuiltin
  | TlsCloseBuiltin
  | TlsCloseWithinBuiltin
  | TlsPeerBuiltin
  | SpawnThreadBuiltin
  | AttemptActionBuiltin
  | AttemptTracedBuiltin
  | JoinThreadBuiltin
  | SleepBuiltin
  | ChannelOpenBuiltin
  | ChannelPushBuiltin
  | ChannelPullBuiltin
  | ChannelWaitingBuiltin
  | ChannelFinishBuiltin
  | MutexOpenBuiltin
  | MutexAcquireBuiltin
  | MutexReleaseBuiltin
  | CellOpenBuiltin
  | CellGetBuiltin
  | CellSwapBuiltin
  | SecureBytesBuiltin
  | DesktopOpenBuiltin
  | DesktopPresentBuiltin
  | DesktopPumpBuiltin
  | DesktopInputsBuiltin
  | DesktopConfigureBuiltin
  | DesktopClipboardReadBuiltin
  | DesktopClipboardWriteBuiltin
  | DesktopAccessibilityBuiltin
  | DesktopAccessibilityReportBuiltin
  | DesktopMenuBuiltin
  | DesktopMenuReportBuiltin
  | DesktopCloseBuiltin
  | WebviewSendBuiltin
  | WebviewPumpBuiltin
  | WebviewEventsBuiltin
  | WebviewBodyBuiltin
  | WebviewRespondBuiltin
  | VaultAvailableBuiltin
  | VaultStoreBuiltin
  | VaultReadBuiltin
  | VaultDeleteBuiltin
  | AudioDevicePlayBuiltin
  | AudioStreamOpenBuiltin
  | AudioStreamWriteBuiltin
  | AudioStreamPauseBuiltin
  | AudioStreamResumeBuiltin
  | AudioStreamVolumeBuiltin
  | AudioStreamSnapshotBuiltin
  | AudioStreamCloseBuiltin
  | AudioToneBytesBuiltin
  | AudioRampBytesBuiltin
  | Sha256Builtin
  | HmacBuiltin
  | DeriveKeyBuiltin
  | MultiMapAddBuiltin
  | MultiMapContainsBuiltin
  | WordMapUnionBuiltin
  | WordMapIntersectionBuiltin
  | WordMapDifferenceBuiltin
  | WordMapSymmetricDifferenceBuiltin
  | WordMapIsSubsetOfBuiltin
  | WordMapIsDisjointFromBuiltin
  | WordMapPopCountBuiltin
  | WordMapMembersBuiltin
  | HashOfBuiltin
  | MixHashBuiltin
  | CreateDirectoryBuiltin
  | ArgumentsBuiltin
  | EnvironmentBuiltin
  | TemporaryDirectoryBuiltin
  | RenamePathBuiltin
  | WriteFileAtomicallyBuiltin
  | CreateTemporaryFileBuiltin
  | CreateDirectoryExclusiveBuiltin
  | RemoveEmptyDirectoryBuiltin
  | PermissionsOfBuiltin
  | SetPermissionsOfBuiltin
  | PathIsSymbolicLinkBuiltin
  | CreateSymbolicLinkBuiltin
  | CanonicalPathBuiltin
  | FileSizeBuiltin
  | ModifiedTimeBuiltin
  | ExecutablePathBuiltin
  | DirectoryExistsBuiltin
  | HomeDirectoryBuiltin
  | PathSeparatorsBuiltin
  | SearchSeparatorBuiltin
  | ExitBuiltin
  | ClockBuiltin
  | ClockNanosBuiltin
  | NowBuiltin
  | FormatTimeBuiltin
  | ParseTimeBuiltin
  | ZoneOffsetBuiltin
  | RunBuiltin
  | ConvertIntegerBuiltin
  | DecimalOfBuiltin
  | DecimalFromIntBuiltin
  | DecimalScaleBuiltin
  | DecimalToIntBuiltin
  | DecimalToFloatBuiltin
  | DecimalDivideBuiltin
  | DecimalRoundBuiltin
  | BufferAllocBuiltin
  | BufferReadU64Builtin
  | BufferWriteU64Builtin
  | BufferScanU64Builtin
  | BufferCopyBuiltin
  | BytesXorBuiltin
  | BytesJoinBuiltin
  | BufferSizeBuiltin
  | TextByteSizeBuiltin
  | TextByteSliceBuiltin
  | TextByteFindBuiltin
  | TextByteFindLastBuiltin
  | TextScalarAtBuiltin
  {-| `#index`: `[]` on a type implementing `Std.Index`, after checking
      rewrote it into a call. -}
  | IndexOperatorBuiltin
  {-| `#setIndex`: assignment through `[]` on such a type. -}
  | SetIndexOperatorBuiltin
  | SwissTableEmptyBuiltin
  | SwissTableLookupBuiltin
  | SwissTableInsertBuiltin
  | SwissTableDeleteBuiltin
  | SwissTableEntriesBuiltin
  | SwissTableSizeBuiltin
  | BufferReadI64Builtin
  | BufferWriteI64Builtin
  | BufferReadF64Builtin
  | BufferWriteF64Builtin
  | BufferReadU32Builtin
  | BufferWriteU32Builtin
  | BufferFillBuiltin
  | BufferCompareBuiltin
  | ColumnSumU64Builtin
  | ColumnMinU64Builtin
  | ColumnMaxU64Builtin
  | ColumnFilterGtU64Builtin
  | ColumnProjectU64Builtin
  | ColumnSumF64Builtin
  | ColumnMinF64Builtin
  | ColumnMaxF64Builtin
  | ColumnFilterGtF64Builtin
  | ColumnFilterLtF64Builtin
  | ColumnProjectF64Builtin
  | ColumnAddF64Builtin
  | ColumnBitmapAndBuiltin
  | ColumnBitmapOrBuiltin
  | ColumnBitmapNotBuiltin
  | ColumnBitmapCountBuiltin
  | ColumnSortIndicesU64Builtin
  | ColumnSortIndicesF64Builtin
  | ColumnBinarySearchU64Builtin
  | ColumnBinarySearchF64Builtin
  | ColumnGatherU64Builtin
  | ColumnGatherF64Builtin
  | CsvRecordsBuiltin
  | JsonDecodeBuiltin
  | JsonEncodeBuiltin
  | HtmlRenderBuiltin
  | HttpHeadersBuiltin
  | UrlEncodeBuiltin
  | RegexIsMatchBuiltin
  | RegexFindSlotsBuiltin
  | RegexFindAllSlotsBuiltin
  | BinaryEncodeBuiltin
  | BinaryDecodeBuiltin
  | XmlDecodeBuiltin
  | CellDisposeBuiltin
  | MutexDisposeBuiltin
  | ForgetThreadBuiltin
  | AtomicOpenBuiltin
  | AtomicLoadBuiltin
  | AtomicStoreBuiltin
  | AtomicSwapBuiltin
  | AtomicFetchAddBuiltin
  | AtomicCompareExchangeBuiltin
  | AtomicDisposeBuiltin
  | RwLockOpenBuiltin
  | RwLockReadAcquireBuiltin
  | RwLockReadReleaseBuiltin
  | RwLockWriteAcquireBuiltin
  | RwLockWriteReleaseBuiltin
  | RwLockDisposeBuiltin
  | ChannelPullWithinBuiltin
  | MutexAcquireWithinBuiltin
  | MutexCloseBuiltin
  | FloatKernelBuiltin !FloatKernel
  | LaneKernelBuiltin !LaneKernel
  | TextByteAtBuiltin
  deriving stock (Eq, Show)

{-| The source-level binding for a built-in tag. -}
builtinName :: Builtin -> Text
builtinName value = case value of
  PanicBuiltin -> "panic"
  CharFromCodeBuiltin -> "charFromCode"
  MapOfBuiltin -> "mapOf"
  SetOfBuiltin -> "setOf"
  BytesOfBuiltin -> "bytesOf"
  BucketsOfBuiltin -> "bucketsOf"
  ShowBuiltin -> "show"
  DisplayBuiltin -> "display"
  PrintBuiltin -> "print"
  PrintErrorBuiltin -> "printError"
  PrintPartBuiltin -> "printPart"
  PrintErrorPartBuiltin -> "printErrorPart"
  ReadLineBuiltin -> "readLine"
  ReadFileBuiltin -> "readFile"
  WriteFileBuiltin -> "writeFile"
  AppendFileBuiltin -> "appendFile"
  FileExistsBuiltin -> "fileExists"
  Sha512Builtin -> "sha512Of"
  Sha3_256Builtin -> "sha3_256Of"
  Sha3_512Builtin -> "sha3_512Of"
  Blake2b256Builtin -> "blake2b256Of"
  Blake2b512Builtin -> "blake2b512Of"
  ChecksumBuiltin -> "checksumOf"
  HmacSha512Builtin -> "hmacSha512Of"
  ConstantTimeEqualBuiltin -> "constantTimeEqual"
  SpawnBuiltin -> "spawnProgram"
  SpawnWithBuiltin -> "spawnProgramWith"
  ChildReadBuiltin -> "childReadChunk"
  ChildReadErrorBuiltin -> "childReadErrorChunk"
  ChildWriteBuiltin -> "childWriteChunk"
  ChildCloseInputBuiltin -> "childCloseInput"
  ChildWaitBuiltin -> "childWait"
  ChildWaitWithinBuiltin -> "childWaitWithin"
  ChildStopBuiltin -> "childStop"
  DeflateBuiltin -> "deflateRaw"
  InflateBuiltin -> "inflateRaw"
  VerifyRsaBuiltin -> "verifyRsaSha256"
  VerifyEcdsaBuiltin -> "verifyEcdsaSha256"
  X25519PublicBuiltin -> "x25519PublicKeyRaw"
  X25519SharedBuiltin -> "x25519SharedSecretRaw"
  Ed25519PublicBuiltin -> "ed25519PublicKeyRaw"
  Ed25519SignBuiltin -> "ed25519SignRaw"
  Ed25519VerifyBuiltin -> "ed25519VerifyRaw"
  SealBuiltin -> "sealBytes"
  OpenSealedBuiltin -> "openSealedBytes"
  SignalWatchStopBuiltin -> "signalWatchStop"
  SignalStopRequestedBuiltin -> "signalStopRequested"
  RemoveFileBuiltin -> "removeFile"
  ListDirectoryBuiltin -> "listDirectory"
  OpenReaderBuiltin -> "openReader"
  OpenWriterBuiltin -> "openWriter"
  OpenAppenderBuiltin -> "openAppender"
  ReadChunkBuiltin -> "readChunk"
  SeekReaderBuiltin -> "seekReader"
  WriteChunkBuiltin -> "writeChunk"
  FlushWriterBuiltin -> "flushWriter"
  CloseHandleBuiltin -> "closeHandle"
  TcpListenBuiltin -> "tcpListen"
  TcpAcceptBuiltin -> "tcpAccept"
  TcpConnectBuiltin -> "tcpConnect"
  TcpConnectWithinBuiltin -> "tcpConnectWithin"
  SocketSendBuiltin -> "socketSend"
  SocketSendWithinBuiltin -> "socketSendWithin"
  SocketReceiveBuiltin -> "socketReceive"
  SocketReceiveWithinBuiltin -> "socketReceiveWithin"
  SocketAwaitBuiltin -> "socketAwait"
  SocketCloseBuiltin -> "socketClose"
  SocketPeerBuiltin -> "socketPeer"
  SocketPortBuiltin -> "socketPort"
  SocketFinishBuiltin -> "socketFinish"
  UdpBindBuiltin -> "udpBind"
  UdpSendToBuiltin -> "udpSendTo"
  UdpRecvFromWithinBuiltin -> "udpRecvFromWithin"
  UnixListenBuiltin -> "unixListen"
  UnixConnectBuiltin -> "unixConnect"
  NetResolveBuiltin -> "netResolve"
  SocketSetNoDelayBuiltin -> "socketSetNoDelay"
  SocketSetKeepAliveBuiltin -> "socketSetKeepAlive"
  TlsConnectBuiltin -> "tlsConnect"
  GzipCompressBuiltin -> "gzipCompress"
  GzipDecompressBuiltin -> "gzipDecompress"
  TlsUpgradeWithinBuiltin -> "tlsUpgradeWithin"
  TlsConnectWithinBuiltin -> "tlsConnectWithin"
  TlsSendBuiltin -> "tlsSend"
  TlsSendWithinBuiltin -> "tlsSendWithin"
  TlsReceiveBuiltin -> "tlsReceive"
  TlsReceiveWithinBuiltin -> "tlsReceiveWithin"
  TlsAwaitBuiltin -> "tlsAwait"
  TlsCloseBuiltin -> "tlsClose"
  TlsCloseWithinBuiltin -> "tlsCloseWithin"
  TlsPeerBuiltin -> "tlsPeer"
  SpawnThreadBuiltin -> "spawnThread"
  AttemptActionBuiltin -> "attemptAction"
  AttemptTracedBuiltin -> "attemptTracedAction"
  JoinThreadBuiltin -> "joinThread"
  SleepBuiltin -> "sleepMillis"
  ChannelOpenBuiltin -> "channelOpen"
  ChannelPushBuiltin -> "channelPush"
  ChannelPullBuiltin -> "channelPull"
  ChannelPullWithinBuiltin -> "channelPullWithin"
  ChannelWaitingBuiltin -> "channelWaiting"
  ChannelFinishBuiltin -> "channelFinish"
  MutexOpenBuiltin -> "mutexOpen"
  MutexAcquireBuiltin -> "mutexAcquire"
  MutexAcquireWithinBuiltin -> "mutexAcquireWithin"
  MutexReleaseBuiltin -> "mutexRelease"
  CellOpenBuiltin -> "cellOpen"
  CellGetBuiltin -> "cellGet"
  CellSwapBuiltin -> "cellSwap"
  CellDisposeBuiltin -> "cellDispose"
  MutexDisposeBuiltin -> "mutexDispose"
  MutexCloseBuiltin -> "mutexClose"
  ForgetThreadBuiltin -> "forgetThread"
  AtomicOpenBuiltin -> "atomicOpen"
  AtomicLoadBuiltin -> "atomicLoad"
  AtomicStoreBuiltin -> "atomicStore"
  AtomicSwapBuiltin -> "atomicSwap"
  AtomicFetchAddBuiltin -> "atomicFetchAdd"
  AtomicCompareExchangeBuiltin -> "atomicCompareExchange"
  AtomicDisposeBuiltin -> "atomicDispose"
  RwLockOpenBuiltin -> "rwLockOpen"
  RwLockReadAcquireBuiltin -> "rwLockReadAcquire"
  RwLockReadReleaseBuiltin -> "rwLockReadRelease"
  RwLockWriteAcquireBuiltin -> "rwLockWriteAcquire"
  RwLockWriteReleaseBuiltin -> "rwLockWriteRelease"
  RwLockDisposeBuiltin -> "rwLockDispose"
  SecureBytesBuiltin -> "secureRandomBytes"
  DesktopOpenBuiltin -> "desktopOpen"
  DesktopPresentBuiltin -> "desktopPresent"
  DesktopPumpBuiltin -> "desktopPump"
  DesktopInputsBuiltin -> "desktopInputs"
  DesktopConfigureBuiltin -> "desktopConfigure"
  DesktopClipboardReadBuiltin -> "desktopClipboardRead"
  DesktopClipboardWriteBuiltin -> "desktopClipboardWrite"
  DesktopAccessibilityBuiltin -> "desktopAccessibility"
  DesktopAccessibilityReportBuiltin -> "desktopAccessibilityReport"
  DesktopMenuBuiltin -> "desktopMenu"
  DesktopMenuReportBuiltin -> "desktopMenuReport"
  DesktopCloseBuiltin -> "desktopClose"
  WebviewSendBuiltin -> "webviewSend"
  WebviewPumpBuiltin -> "webviewPump"
  WebviewEventsBuiltin -> "webviewEvents"
  WebviewBodyBuiltin -> "webviewBody"
  WebviewRespondBuiltin -> "webviewRespond"
  VaultAvailableBuiltin -> "vaultAvailable"
  VaultStoreBuiltin -> "vaultStore"
  VaultReadBuiltin -> "vaultRead"
  VaultDeleteBuiltin -> "vaultDelete"
  AudioDevicePlayBuiltin -> "audioDevicePlay"
  AudioStreamOpenBuiltin -> "audioStreamOpen"
  AudioStreamWriteBuiltin -> "audioStreamWrite"
  AudioStreamPauseBuiltin -> "audioStreamPause"
  AudioStreamResumeBuiltin -> "audioStreamResume"
  AudioStreamVolumeBuiltin -> "audioStreamVolume"
  AudioStreamSnapshotBuiltin -> "audioStreamSnapshot"
  AudioStreamCloseBuiltin -> "audioStreamClose"
  AudioToneBytesBuiltin -> "audioToneBytes"
  AudioRampBytesBuiltin -> "audioRampBytes"
  Sha256Builtin -> "sha256Of"
  HmacBuiltin -> "hmacSha256Of"
  DeriveKeyBuiltin -> "deriveKey"
  MultiMapAddBuiltin -> "multiMapAdd"
  MultiMapContainsBuiltin -> "multiMapContains"
  WordMapUnionBuiltin -> "wordMapUnion"
  WordMapIntersectionBuiltin -> "wordMapIntersection"
  WordMapDifferenceBuiltin -> "wordMapDifference"
  WordMapSymmetricDifferenceBuiltin -> "wordMapSymmetricDifference"
  WordMapIsSubsetOfBuiltin -> "wordMapIsSubsetOf"
  WordMapIsDisjointFromBuiltin -> "wordMapIsDisjointFrom"
  WordMapPopCountBuiltin -> "wordMapPopCount"
  WordMapMembersBuiltin -> "wordMapMembers"
  HashOfBuiltin -> "hashOf"
  MixHashBuiltin -> "mixHash"
  CreateDirectoryBuiltin -> "createDirectory"
  ArgumentsBuiltin -> "arguments"
  EnvironmentBuiltin -> "environment"
  TemporaryDirectoryBuiltin -> "temporaryPath"
  RenamePathBuiltin -> "renamePath"
  WriteFileAtomicallyBuiltin -> "writeFileAtomically"
  CreateTemporaryFileBuiltin -> "createTemporaryFile"
  CreateDirectoryExclusiveBuiltin -> "createDirectoryExclusive"
  RemoveEmptyDirectoryBuiltin -> "removeEmptyDirectory"
  PermissionsOfBuiltin -> "permissionsOf"
  SetPermissionsOfBuiltin -> "setPermissionsOf"
  PathIsSymbolicLinkBuiltin -> "pathIsSymbolicLink"
  CreateSymbolicLinkBuiltin -> "createSymbolicLink"
  CanonicalPathBuiltin -> "canonicalPath"
  FileSizeBuiltin -> "fileSize"
  ModifiedTimeBuiltin -> "modifiedTime"
  ExecutablePathBuiltin -> "executablePath"
  DirectoryExistsBuiltin -> "directoryExists"
  HomeDirectoryBuiltin -> "userHome"
  PathSeparatorsBuiltin -> "pathSeparators"
  SearchSeparatorBuiltin -> "searchSeparator"
  ExitBuiltin -> "exit"
  ClockBuiltin -> "clock"
  ClockNanosBuiltin -> "clockNanos"
  NowBuiltin -> "now"
  FormatTimeBuiltin -> "formatTime"
  ParseTimeBuiltin -> "parseTime"
  ZoneOffsetBuiltin -> "zoneOffset"
  RunBuiltin -> "runProgram"
  ConvertIntegerBuiltin -> "convertInteger"
  DecimalOfBuiltin -> "decimalOf"
  DecimalFromIntBuiltin -> "decimalFromInt"
  DecimalScaleBuiltin -> "decimalScale"
  DecimalToIntBuiltin -> "decimalToInt"
  DecimalToFloatBuiltin -> "decimalToFloat"
  FloatKernelBuiltin kernel -> floatKernelName kernel
  LaneKernelBuiltin kernel -> laneKernelName kernel
  DecimalDivideBuiltin -> "decimalDivide"
  DecimalRoundBuiltin -> "decimalRound"
  BufferAllocBuiltin -> "bufferAlloc"
  BufferReadU64Builtin -> "bufferReadU64"
  BufferWriteU64Builtin -> "bufferWriteU64"
  BufferScanU64Builtin -> "bufferScanU64"
  BufferCopyBuiltin -> "bufferCopy"
  BytesXorBuiltin -> "bytesXor"
  BytesJoinBuiltin -> "bytesJoin"
  BufferSizeBuiltin -> "bufferSize"
  TextByteAtBuiltin -> "textByteAt"
  TextByteSizeBuiltin -> "textByteSize"
  TextByteSliceBuiltin -> "textByteSlice"
  TextByteFindBuiltin -> "textByteFind"
  TextByteFindLastBuiltin -> "textByteFindLast"
  TextScalarAtBuiltin -> "textScalarAt"
  IndexOperatorBuiltin -> "#index"
  SetIndexOperatorBuiltin -> "#setIndex"
  SwissTableEmptyBuiltin -> "swissTableEmpty"
  SwissTableLookupBuiltin -> "swissTableLookup"
  SwissTableInsertBuiltin -> "swissTableInsert"
  SwissTableDeleteBuiltin -> "swissTableDelete"
  SwissTableEntriesBuiltin -> "swissTableEntries"
  SwissTableSizeBuiltin -> "swissTableSize"
  BufferReadI64Builtin -> "bufferReadI64"
  BufferWriteI64Builtin -> "bufferWriteI64"
  BufferReadF64Builtin -> "bufferReadF64"
  BufferWriteF64Builtin -> "bufferWriteF64"
  BufferReadU32Builtin -> "bufferReadU32"
  BufferWriteU32Builtin -> "bufferWriteU32"
  BufferFillBuiltin -> "bufferFill"
  BufferCompareBuiltin -> "bufferCompare"
  ColumnSumU64Builtin -> "columnSumU64"
  ColumnMinU64Builtin -> "columnMinU64"
  ColumnMaxU64Builtin -> "columnMaxU64"
  ColumnFilterGtU64Builtin -> "columnFilterGtU64"
  ColumnProjectU64Builtin -> "columnProjectU64"
  ColumnSumF64Builtin -> "columnSumF64"
  ColumnMinF64Builtin -> "columnMinF64"
  ColumnMaxF64Builtin -> "columnMaxF64"
  ColumnFilterGtF64Builtin -> "columnFilterGtF64"
  ColumnFilterLtF64Builtin -> "columnFilterLtF64"
  ColumnProjectF64Builtin -> "columnProjectF64"
  ColumnAddF64Builtin -> "columnAddF64"
  ColumnBitmapAndBuiltin -> "columnBitmapAnd"
  ColumnBitmapOrBuiltin -> "columnBitmapOr"
  ColumnBitmapNotBuiltin -> "columnBitmapNot"
  ColumnBitmapCountBuiltin -> "columnBitmapCount"
  ColumnSortIndicesU64Builtin -> "columnSortIndicesU64"
  ColumnSortIndicesF64Builtin -> "columnSortIndicesF64"
  ColumnBinarySearchU64Builtin -> "columnBinarySearchU64"
  ColumnBinarySearchF64Builtin -> "columnBinarySearchF64"
  ColumnGatherU64Builtin -> "columnGatherU64"
  ColumnGatherF64Builtin -> "columnGatherF64"
  CsvRecordsBuiltin -> "csvRecords"
  JsonDecodeBuiltin -> "jsonDecode"
  JsonEncodeBuiltin -> "jsonEncode"
  HtmlRenderBuiltin -> "htmlRender"
  HttpHeadersBuiltin -> "httpHeaderPairs"
  UrlEncodeBuiltin -> "urlEncodeComponent"
  RegexIsMatchBuiltin -> "regexIsMatch"
  RegexFindSlotsBuiltin -> "regexFindSlots"
  RegexFindAllSlotsBuiltin -> "regexFindAllSlots"
  BinaryEncodeBuiltin -> "binaryEncode"
  BinaryDecodeBuiltin -> "binaryDecode"
  XmlDecodeBuiltin -> "xmlDecode"
