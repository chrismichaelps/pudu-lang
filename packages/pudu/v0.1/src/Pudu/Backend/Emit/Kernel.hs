{-| @Backend.Emit.Kernel — the runtime call behind each kernel: its function,
    the part that defines it, and how the operand cells are passed. -}
module Pudu.Backend.Emit.Kernel (frameKernel) where

import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Backend.Emit.Cell (aggregateHelper, aggregateNeed)
import Pudu.Core (CoreKernelName (..), CoreType (..))
import Pudu.Core.Frame (FrameFault (..), FrameSlot (..), FrameValue (..))
import Pudu.IntegerLiteral (IntegerKind (UnsignedKind))

{-| How one kernel is called: the function and its part, the operands passed
    as their unsigned word, and fixed arguments after the layout integers. -}
data Entry = Entry !Text ![Int] ![Text]

{-| The call text and the parts it needs. Operands are passed in order as
    the frame holds them, then the kernel's integers, then the fixed
    arguments. A flat-table kernel also takes the tree operations of the
    control store and the slot store. -}
frameKernel :: (FrameSlot -> Either FrameFault Text) -> FrameValue -> CoreKernelName -> [Int] -> [FrameSlot]
  -> Either FrameFault (Text, [Text])
frameKernel readSlot value name constants arguments = do
  cells <- traverse readSlot arguments
  case name of
    KernelPresent -> case cells of
      [box] -> Right ("(" <> box <> " != NULL)", [])
      _ -> refused "a presence test without one box"
    _ | name `elem` [KernelSwissFind, KernelSwissInsert, KernelSwissDelete] -> case map frameSlotType arguments of
          CoreRecordType _ [held] : _ ->
            let word = CoreIntegerType (UnsignedKind 64)
                stores = [CoreStoreType word, CoreStoreType (CoreTupleType [word, held])]
             in Right ( call (cells <> [aggregateHelper "ops" store <> "()" | store <- stores])
                      , part : [aggregateNeed "ops" store | store <- stores] )
          _ -> refused "a flat-table kernel without its table"
    -- A decoded record is a map from name to node; the reader builds it
    -- through that map type's own tree operations.
    KernelBinaryDecode ->
      let fields = CoreMapType CoreTextType (frameValueType value)
       in Right ( call (cells <> map (Text.pack . show) constants <> [aggregateHelper "ops" fields <> "()", aggregateHelper "wrap" fields])
                , [part, aggregateNeed "ops" fields, aggregateNeed "wrap" fields] )
    -- A held value's box is named by the function that releases it.
    KernelHost host | host `elem` releasesOperand, kind : _ <- reverse (map frameSlotType arguments) ->
      Right (hosted (call (cells <> [aggregateHelper "drop" kind])), [part, aggregateNeed "drop" kind])
    KernelHost host | host `elem` releasesAnswer ->
      Right (hosted (call (cells <> [aggregateHelper "drop" (frameValueType value)])), [part, aggregateNeed "drop" (frameValueType value)])
    -- The renderer keeps subtrees it has seen before and releases them with
    -- the page type's own drop.
    -- Each pair is made by the program's own pair constructor.
    KernelHttpHeaders | CoreArrayType pair <- frameValueType value ->
      Right (call (cells <> [aggregateHelper "make" pair]), [part, aggregateNeed "make" pair])
    KernelHtmlRender | kind : _ <- map frameSlotType arguments ->
      Right (call (cells <> map (Text.pack . show) constants <> [aggregateHelper "drop" kind]), [part, aggregateNeed "drop" kind])
    _ -> Right (hosted (call (passed cells <> map (Text.pack . show) constants <> fixed)), [part])
 where
  releasesOperand = ["cell_open", "cell_swap", "channel_push", "thread_spawn", "scope_adopt", "scope_stash"]
  releasesAnswer = ["cell_get", "channel_pull", "channel_pull_within", "scope_stashed"]
  Entry function worded fixed = kernelEntry name
  part = Text.drop 5 function
  call operands = function <> "(" <> Text.intercalate ", " operands <> ")"
  hosted text = case name of
    KernelHost host | not (ungated host) -> "PUDU_HOSTED(" <> text <> ")"
    _ -> text
  passed cells = [if position `elem` worded then cell <> ".bits" else cell | (position, cell) <- zip [0 ..] cells]
  refused reason = Left (FrameFault (Just (frameValueSpan value)) reason)

{-| Whether a host call reaches only its operands and the calling thread, so
    it is made without the run gate. -}
ungated :: Text -> Bool
ungated host = Set.member host ungatedHosts || any (`Text.isPrefixOf` host) ["math_", "int_", "float_", "lanes_", "raster_"]

{-| An attempt runs the program's own code, which must not hold the gate; the
    others read a clock or ask the file system about one path. -}
ungatedHosts :: Set Text
ungatedHosts = Set.fromList
  [ "thread_attempt", "clock", "clock_nanos", "now", "deflate", "inflate"
  , "read_file", "write_file", "file_exists", "file_size", "is_symbolic_link", "canonical_path", "list_directory" ]

kernelEntry :: CoreKernelName -> Entry
kernelEntry name = case name of
  KernelPresent -> plain "pudu_kernel_present"
  KernelBufferAlloc -> plain "pudu_buffer_alloc"
  KernelBufferFits -> plain "pudu_buffer_fits"
  KernelBufferReadU64 -> plain "pudu_buffer_read_u64"
  KernelBufferReadI64 -> plain "pudu_buffer_read_i64"
  KernelBufferReadF64 -> plain "pudu_buffer_read_f64"
  KernelBufferReadU32 -> plain "pudu_buffer_read_u32"
  KernelBufferWriteWord -> plain "pudu_buffer_write_word"
  KernelBufferWriteF64 -> plain "pudu_buffer_write_f64"
  KernelBufferSpanFits -> plain "pudu_buffer_span_fits"
  KernelBufferFill -> plain "pudu_buffer_fill"
  KernelBufferPairFits -> plain "pudu_buffer_pair_fits"
  KernelBufferCompare -> plain "pudu_buffer_compare"
  KernelBufferCopy -> plain "pudu_buffer_copy"
  KernelBytesXor -> plain "pudu_bytes_xor"
  KernelBytesJoin -> plain "pudu_bytes_join"
  KernelBufferScan -> plain "pudu_buffer_scan"
  KernelColumnSumU64 -> plain "pudu_column_sum_u64"
  KernelColumnAny -> plain "pudu_column_any"
  KernelColumnMinU64 -> Entry "pudu_column_extreme_u64" [] ["0"]
  KernelColumnMaxU64 -> Entry "pudu_column_extreme_u64" [] ["1"]
  KernelColumnFilterU64 -> Entry "pudu_column_filter" [3] ["0"]
  KernelColumnProject -> plain "pudu_column_project"
  KernelColumnSumF64 -> plain "pudu_column_sum_f64"
  KernelColumnMinF64 -> Entry "pudu_column_extreme_f64" [] ["0"]
  KernelColumnMaxF64 -> Entry "pudu_column_extreme_f64" [] ["1"]
  KernelColumnFilterF64 -> plain "pudu_column_filter"
  KernelColumnAddF64 -> plain "pudu_column_add_f64"
  KernelColumnBitmap -> plain "pudu_column_bitmap"
  KernelColumnBitmapNot -> plain "pudu_column_bitmap_not"
  KernelColumnBitmapCount -> plain "pudu_column_bitmap_count"
  KernelColumnSort -> plain "pudu_column_sort"
  KernelColumnFoundU64 -> Entry "pudu_column_found" [3] ["0"]
  KernelColumnFoundF64 -> Entry "pudu_column_found" [] ["1"]
  KernelColumnSearchU64 -> Entry "pudu_column_row" [3] ["0"]
  KernelColumnSearchF64 -> Entry "pudu_column_row" [] ["1"]
  KernelColumnGather -> plain "pudu_column_gather"
  KernelSha256 -> plain "pudu_sha256_of"
  KernelSha512 -> plain "pudu_sha512_of"
  KernelSha3 -> plain "pudu_sha3_of"
  KernelBlake2b -> plain "pudu_blake2b_of"
  KernelHmacSha256 -> plain "pudu_hmac_sha256_of"
  KernelHmacSha512 -> plain "pudu_hmac_sha512_of"
  KernelDeriveKey -> plain "pudu_derive_key"
  KernelConstantTimeEqual -> plain "pudu_constant_time_equal"
  KernelChecksumKnown -> plain "pudu_checksum_known"
  KernelChecksum -> plain "pudu_checksum"
  KernelSealFits -> plain "pudu_seal_fits"
  KernelSeal -> plain "pudu_seal"
  KernelOpenFits -> plain "pudu_open_fits"
  KernelOpen -> plain "pudu_open_sealed"
  KernelVerifyRsa -> plain "pudu_verify_rsa"
  KernelVerifyEcdsa -> plain "pudu_verify_ecdsa"
  KernelX25519Public -> plain "pudu_x25519_public"
  KernelX25519Shared -> plain "pudu_x25519_shared"
  KernelEd25519Public -> plain "pudu_ed25519_public"
  KernelEd25519Sign -> plain "pudu_ed25519_sign"
  KernelEd25519Verify -> plain "pudu_ed25519_verify"
  KernelAudioToneFits -> plain "pudu_audio_tone_fits"
  KernelAudioTone -> plain "pudu_audio_tone"
  KernelAudioRampFits -> plain "pudu_audio_ramp_fits"
  KernelAudioRamp -> plain "pudu_audio_ramp"
  KernelJsonDecode -> plain "pudu_json_decode"
  KernelJsonEncode -> plain "pudu_json_encode"
  KernelHtmlRender -> plain "pudu_html_render"
  KernelHttpHeaders -> plain "pudu_http_header_pairs"
  KernelUrlEncode -> plain "pudu_url_encode"
  KernelRegexIsMatch -> plain "pudu_regex_is_match"
  KernelRegexFindSlots -> plain "pudu_regex_find_slots"
  KernelRegexFindAllSlots -> plain "pudu_regex_find_all_slots"
  KernelBinaryEncode -> plain "pudu_binary_encode"
  KernelBinaryDecode -> plain "pudu_binary_decode"
  KernelXmlDecode -> plain "pudu_xml_decode"
  KernelCsvDelimiter -> plain "pudu_csv_delimiter"
  KernelCsvRecords -> plain "pudu_csv_records"
  KernelSwissCapacity -> plain "pudu_swiss_capacity"
  KernelSwissFind -> plain "pudu_swiss_find"
  KernelSwissInsert -> plain "pudu_swiss_insert"
  KernelSwissDelete -> plain "pudu_swiss_delete"
  KernelHost host -> plain ("pudu_host_" <> host)
  KernelHostState -> plain "pudu_host_state"
  KernelHostMessage -> plain "pudu_host_message"
 where
  plain function = Entry function [] []
