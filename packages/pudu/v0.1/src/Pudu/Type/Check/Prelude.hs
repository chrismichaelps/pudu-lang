{-| @Type.Check.Prelude — the names a program has without declaring them.

    The constructors every program can write, and the signature of every effect
    the prelude provides. These are a table rather than a rule: nothing here
    decides anything, it states what the language already has, so it depends on
    nothing in checking and nothing in checking reaches back into it. -}
module Pudu.Type.Check.Prelude
  ( declareBuiltinConstructors
  , effectSignatures
  ) where

import qualified Data.List.NonEmpty as NonEmpty
import Data.Text (Text)
import Pudu.FloatKernel (KernelShape (..), floatKernelName, floatKernelShape, floatKernels)
import Pudu.LaneKernel (LaneType (..), laneKernelName, laneKernelSignature, laneKernels)
import Pudu.Frontend.Syntax.Name (ModuleName (..))
import Pudu.Type.Env
  ( Checker
  , bindName
  , bindConstructorName
  )
import Pudu.Type.Value
  ( NominalId (..)
  , Scheme
  , boolType
  , bytesType
  , charType
  , decimalType
  , floatType
  , integerType
  , stringType
  , Type (..)
  , monotype
  , polytype
  )

{-| The constructors of the wired-in sums exist without any declaration, so
    they are bound before the module's own declarations are. A module that
    declares its own `Ok` shadows this binding rather than colliding with it. -}
declareBuiltinConstructors :: Checker ()
declareBuiltinConstructors = do
  bindConstructorName "Option" "Some"
    (polytype [("T", 0)] [] (FunctionTypeValue False [RigidType "T"] optionOf))
  bindConstructorName "Option" "None" (polytype [("T", 0)] [] optionOf)
  bindConstructorName "Result" "Ok"
    (polytype [("T", 0), ("E", 0)] [] (FunctionTypeValue False [RigidType "T"] resultOf))
  bindConstructorName "Result" "Err"
    (polytype [("T", 0), ("E", 0)] [] (FunctionTypeValue False [RigidType "E"] resultOf))
  bindName "panic" (monotype (FunctionTypeValue False [stringType] NeverType))
  {-| The one conversion that cannot be written in the language: a scalar value
      is an integer, and a character is not a one-element string, so nothing in
      the language relates them. It answers with `Option` because not every
      integer is a scalar value. -}
  bindName "charFromCode"
    (monotype (FunctionTypeValue False [integerType] (NominalType "Option" [charType])))
  {-| A map and a set are built from an array of what they hold, because a
      literal syntax for either would need a decision about how it reads beside
      the block and record forms that already use braces. -}
  bindName "mapOf"
    ( polytype [("K", 0), ("V", 0)] []
        ( FunctionTypeValue False
            [NominalType "Array" [TupleTypeValue [RigidType "K", RigidType "V"]]]
            (NominalType "Map" [RigidType "K", RigidType "V"])
        )
    )
  {-| Rendering is polymorphic in what it renders and answers with text. It is a
      prelude value rather than a trait method because it works for every type
      including the ones no module declared, and a trait would have to be
      implemented for each. -}
  bindName "show"
    (polytype [("T", 0)] [] (FunctionTypeValue False [RigidType "T"] stringType))
  {-| What an interpolated string renders each hole through. Separate from
      `show` because a message wants a string's content and an inspection wants
      its quotes. -}
  bindName "display"
    (polytype [("T", 0)] [] (FunctionTypeValue False [RigidType "T"] stringType))
  {-| The conversion between integer types, which nothing in the language can
      express: every other integer operation works within one type, and this one
      crosses. The target is the first type parameter so a caller writes only
      it — `convertInteger[UInt8](300)` — and inference settles the source from
      the argument. -}
  bindName "convertInteger"
    ( polytype [("T", 0), ("S", 0)] []
        ( FunctionTypeValue False
            [RigidType "S"]
            (NominalType "Option" [RigidType "T"])
        )
    )
  {-| The decimal primitives nothing in the language can express.

      Each is deliberately low level, and the two that round take the mode as a
      plain code rather than a named one, because a wired-in signature cannot
      mention a type a library module declares. `Std.Decimal` wraps them in the
      typed surface a program writes against, which is where the `Rounding` sum
      lives. -}
  bindName "decimalOf"
    (monotype (FunctionTypeValue False [stringType] (NominalType "Option" [decimalType])))
  bindName "decimalFromInt"
    (monotype (FunctionTypeValue False [integerType] decimalType))
  bindName "decimalScale"
    (monotype (FunctionTypeValue False [decimalType] integerType))
  bindName "decimalToInt"
    (monotype (FunctionTypeValue False [decimalType] (NominalType "Option" [integerType])))
  {-| Lossy in both the ways it can be, and documented as such in
      `Std.Decimal`: a coefficient may carry more significant digits than
      binary64 holds, and a terminating base-ten fraction is usually not one in
      base two. -}
  bindName "decimalToFloat"
    (monotype (FunctionTypeValue False [decimalType] floatType))
  {-| Answers `None` only for a zero divisor. A non-terminating quotient is not
      a failure here, because the caller already said how many digits to keep
      and how to round the last one. -}
  bindName "decimalDivide"
    ( monotype
        ( FunctionTypeValue False
            [decimalType, decimalType, integerType, integerType]
            (NominalType "Option" [decimalType])
        )
    )
  bindName "decimalRound"
    ( monotype
        ( FunctionTypeValue False
            [decimalType, integerType, integerType]
            decimalType
        )
    )
  mapM_ (\kernel -> bindName (floatKernelName kernel) (monotype (kernelType (floatKernelShape kernel)))) floatKernels
  mapM_ (\kernel -> bindName (laneKernelName kernel) (monotype (laneSignatureType (laneKernelSignature kernel)))) laneKernels
  {-| The effects a program may perform.

      Each answers with `Result[T, Str]` rather than failing: the language has
      no exceptions, so a missing file is an outcome a caller handles. The
      failure carries what the operating system said, which is more useful to a
      program's own user than a message this compiler invented. -}
  mapM_ (uncurry bindName) effectSignatures
  bindName "setOf"
    ( polytype [("T", 0)] []
        ( FunctionTypeValue False
            [NominalType "Array" [RigidType "T"]]
            (NominalType "Set" [RigidType "T"])
        )
    )
  {-| A byte sequence is built from an array of `UInt8` for the same reason a
      map and a set are built from arrays: there is no literal syntax for one,
      and adding one would need a decision about how it reads beside the forms
      that already use brackets. Text reaches bytes through its own `toBytes`
      method, which is the commoner direction and needs no array at all. -}
  {-| Hashing, wired in because the language cannot yet afford to run its own
      implementation in a loop. `hashOf` is a number for a keyed collection and
      not a digest; the other three are. -}
  bindName "sha256Of" (monotype (FunctionTypeValue False [bytesType] bytesType))
  bindName "sha512Of" (monotype (FunctionTypeValue False [bytesType] bytesType))
  bindName "sha3_256Of" (monotype (FunctionTypeValue False [bytesType] bytesType))
  bindName "sha3_512Of" (monotype (FunctionTypeValue False [bytesType] bytesType))
  bindName "blake2b256Of" (monotype (FunctionTypeValue False [bytesType] bytesType))
  bindName "blake2b512Of" (monotype (FunctionTypeValue False [bytesType] bytesType))
  {-| Checksums, wired in for the reason the digests are: a table step per
      byte is more than the evaluator can afford over a transfer. The
      algorithm is a code because a wired-in signature cannot name the sum
      `Std.Checksum` would declare; that module is the typed surface. -}
  bindName "checksumOf"
    (monotype (FunctionTypeValue False [integerType, NominalType "UInt64" [], bytesType] (NominalType "UInt64" [])))
  bindName "hmacSha512Of" (monotype (FunctionTypeValue False [bytesType, bytesType] bytesType))
  bindName "constantTimeEqual" (monotype (FunctionTypeValue False [bytesType, bytesType] boolType))
  bindName "verifyRsaSha256"
    (monotype (FunctionTypeValue False [bytesType, bytesType, bytesType, bytesType] boolType))
  bindName "verifyEcdsaSha256"
    (monotype (FunctionTypeValue False [bytesType, bytesType, bytesType, bytesType] boolType))
  bindName "x25519PublicKeyRaw"
    (monotype (FunctionTypeValue False [bytesType] bytesType))
  bindName "x25519SharedSecretRaw"
    (monotype (FunctionTypeValue False [bytesType, bytesType] bytesType))
  bindName "ed25519PublicKeyRaw"
    (monotype (FunctionTypeValue False [bytesType] bytesType))
  bindName "ed25519SignRaw"
    (monotype (FunctionTypeValue False [bytesType, bytesType] bytesType))
  bindName "ed25519VerifyRaw"
    (monotype (FunctionTypeValue False [bytesType, bytesType, bytesType] boolType))
  bindName "sealBytes"
    ( monotype
        ( FunctionTypeValue False
            [bytesType, bytesType, bytesType, bytesType]
            (NominalType "Option" [bytesType])
        )
    )
  bindName "openSealedBytes"
    ( monotype
        ( FunctionTypeValue False
            [bytesType, bytesType, bytesType, bytesType]
            (NominalType "Option" [bytesType])
        )
    )
  bindName "hmacSha256Of" (monotype (FunctionTypeValue False [bytesType, bytesType] bytesType))
  bindName "deriveKey"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType, integerType] bytesType))
  bindName "audioToneBytes"
    ( monotype
        ( FunctionTypeValue False
            [integerType, integerType, integerType, integerType, integerType, integerType]
            (NominalType "Option" [bytesType])
        )
    )
  bindName "audioRampBytes"
    ( monotype
        ( FunctionTypeValue False
            [bytesType, integerType, integerType, integerType, integerType, integerType, integerType]
            (NominalType "Option" [bytesType])
        )
    )
  mapM_ (\name -> bindName name
    (polytype [("K", 0)] [] (FunctionTypeValue False [wordMapType, wordMapType] wordMapType)))
    ["wordMapUnion", "wordMapIntersection", "wordMapDifference", "wordMapSymmetricDifference"]
  mapM_ (\name -> bindName name
    (polytype [("K", 0)] [] (FunctionTypeValue False [wordMapType, wordMapType] (NominalType "Bool" []))))
    ["wordMapIsSubsetOf", "wordMapIsDisjointFrom"]
  bindName "wordMapPopCount"
    (polytype [("K", 0)] [] (FunctionTypeValue False
      [NominalType "Map" [RigidType "K", NominalType "UInt64" []]]
      (NominalType "UInt128" [])))
  bindName "multiMapAdd"
    (polytype [("K", 0), ("V", 0)] [] (FunctionTypeValue False
      [ReferenceTypeValue False multiMapType, RigidType "K", RigidType "V"] multiMapType))
  bindName "multiMapContains"
    (polytype [("K", 0), ("V", 0)] [] (FunctionTypeValue False
      [ReferenceTypeValue False multiMapType, RigidType "K", RigidType "V"] boolType))
  bindName "wordMapMembers"
    (monotype (FunctionTypeValue False
      [NominalType "Map" [NominalType "UInt64" [], NominalType "UInt64" []]]
      (NominalType "Array" [NominalType "UInt64" []])))
  bindName "bufferAlloc"
    (monotype (FunctionTypeValue False [integerType] bytesType))
  bindName "bufferReadU64"
    (monotype (FunctionTypeValue False [bytesType, integerType] (NominalType "Option" [NominalType "UInt64" []])))
  bindName "bufferWriteU64"
    (monotype (FunctionTypeValue False [bytesType, integerType, NominalType "UInt64" []] (NominalType "Option" [bytesType])))
  bindName "bufferScanU64"
    (monotype (FunctionTypeValue False [bytesType, integerType, integerType, NominalType "UInt64" []] (NominalType "Option" [integerType])))
  bindName "bufferCopy"
    (monotype (FunctionTypeValue False [bytesType, integerType, bytesType, integerType, integerType] (NominalType "Option" [bytesType])))
  bindName "bytesJoin"
    (monotype (FunctionTypeValue False [NominalType "Array" [bytesType]] bytesType))
  bindName "bytesXor"
    (monotype (FunctionTypeValue False [bytesType, bytesType] bytesType))
  bindName "bufferSize"
    (monotype (FunctionTypeValue False [bytesType] integerType))
  bindName "textByteAt"
    (monotype (FunctionTypeValue False [stringType, integerType] (NominalType "Option" [NominalType "UInt8" []])))
  bindName "textByteSize"
    (monotype (FunctionTypeValue False [stringType] integerType))
  bindName "textByteSlice"
    (monotype (FunctionTypeValue False [stringType, integerType, integerType] (NominalType "Option" [stringType])))
  bindName "textByteFind"
    (monotype (FunctionTypeValue False [stringType, stringType, integerType] (NominalType "Option" [integerType])))
  bindName "textByteFindLast"
    (monotype (FunctionTypeValue False [stringType, stringType] (NominalType "Option" [integerType])))
  bindName "textScalarAt"
    (monotype (FunctionTypeValue False [stringType, integerType]
      (NominalType "Option" [TupleTypeValue [charType, integerType]])))
  bindName "bufferReadI64"
    (monotype (FunctionTypeValue False [bytesType, integerType] (NominalType "Option" [NominalType "Int64" []])))
  bindName "bufferWriteI64"
    (monotype (FunctionTypeValue False [bytesType, integerType, NominalType "Int64" []] (NominalType "Option" [bytesType])))
  bindName "bufferReadF64"
    (monotype (FunctionTypeValue False [bytesType, integerType] (NominalType "Option" [NominalType "Float64" []])))
  bindName "bufferWriteF64"
    (monotype (FunctionTypeValue False [bytesType, integerType, NominalType "Float64" []] (NominalType "Option" [bytesType])))
  bindName "bufferReadU32"
    (monotype (FunctionTypeValue False [bytesType, integerType] (NominalType "Option" [NominalType "UInt32" []])))
  bindName "bufferWriteU32"
    (monotype (FunctionTypeValue False [bytesType, integerType, NominalType "UInt32" []] (NominalType "Option" [bytesType])))
  bindName "bufferFill"
    (monotype (FunctionTypeValue False [bytesType, integerType, integerType, NominalType "UInt8" []] (NominalType "Option" [bytesType])))
  bindName "bufferCompare"
    (monotype (FunctionTypeValue False [bytesType, integerType, bytesType, integerType, integerType] (NominalType "Option" [integerType])))
  bindName "columnSumU64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] (NominalType "UInt64" [])))
  bindName "columnMinU64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] (NominalType "Option" [NominalType "UInt64" []])))
  bindName "columnMaxU64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] (NominalType "Option" [NominalType "UInt64" []])))
  bindName "columnFilterGtU64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType, NominalType "UInt64" []] bytesType))
  bindName "columnProjectU64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, bytesType, integerType] (TupleTypeValue [bytesType, bytesType, integerType])))
  bindName "columnSumF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] (NominalType "Float64" [])))
  bindName "columnMinF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] (NominalType "Option" [NominalType "Float64" []])))
  bindName "columnMaxF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] (NominalType "Option" [NominalType "Float64" []])))
  bindName "columnFilterGtF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType, NominalType "Float64" []] bytesType))
  bindName "columnFilterLtF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType, NominalType "Float64" []] bytesType))
  bindName "columnProjectF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, bytesType, integerType] (TupleTypeValue [bytesType, bytesType, integerType])))
  bindName "columnAddF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, bytesType, bytesType, integerType] (TupleTypeValue [bytesType, bytesType])))
  bindName "columnBitmapAnd"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] bytesType))
  bindName "columnBitmapOr"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] bytesType))
  bindName "columnBitmapNot"
    (monotype (FunctionTypeValue False [bytesType, integerType] bytesType))
  bindName "columnBitmapCount"
    (monotype (FunctionTypeValue False [bytesType, integerType] integerType))
  bindName "columnSortIndicesU64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] bytesType))
  bindName "columnSortIndicesF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType] bytesType))
  bindName "columnBinarySearchU64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType, NominalType "UInt64" []] (NominalType "Option" [integerType])))
  bindName "columnBinarySearchF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, integerType, NominalType "Float64" []] (NominalType "Option" [integerType])))
  bindName "columnGatherU64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, bytesType, integerType] (TupleTypeValue [bytesType, bytesType, integerType])))
  bindName "columnGatherF64"
    (monotype (FunctionTypeValue False [bytesType, bytesType, bytesType, integerType] (TupleTypeValue [bytesType, bytesType, integerType])))


  bindName "swissTableEmpty"
    (polytype [("V", 0)] [] (FunctionTypeValue False [integerType] (flatMapType (RigidType "V"))))
  bindName "swissTableLookup"
    (polytype [("V", 0)] [] (FunctionTypeValue False [borrowFlatMap (RigidType "V"), NominalType "UInt64" []] (NominalType "Option" [RigidType "V"])))
  bindName "swissTableInsert"
    (polytype [("V", 0)] [] (FunctionTypeValue False [borrowFlatMap (RigidType "V"), NominalType "UInt64" [], RigidType "V"] (flatMapType (RigidType "V"))))
  bindName "swissTableDelete"
    (polytype [("V", 0)] [] (FunctionTypeValue False [borrowFlatMap (RigidType "V"), NominalType "UInt64" []] (flatMapType (RigidType "V"))))
  bindName "swissTableEntries"
    (polytype [("V", 0)] [] (FunctionTypeValue False [borrowFlatMap (RigidType "V")] (NominalType "Array" [TupleTypeValue [NominalType "UInt64" [], RigidType "V"]])))
  bindName "swissTableSize"
    (polytype [("V", 0)] [] (FunctionTypeValue False [borrowFlatMap (RigidType "V")] integerType))
  bindName "hashOf" (polytype [("T", 0)] [] (FunctionTypeValue False [RigidType "T"] integerType))
  bindName "mixHash" (monotype (FunctionTypeValue False [integerType] integerType))
  {-| The indexed store `Std.HashMap` reaches its buckets through. Built empty
      and grown by its methods, like a map or a set. -}
  bindName "bucketsOf"
    (polytype [("V", 0)] [] (FunctionTypeValue False [] (NominalType "Buckets" [RigidType "V"])))
  bindName "bytesOf"
    (monotype (FunctionTypeValue False [NominalType "Array" [byteType]] bytesType))
  {-| The complete separated records at the front of a buffer, with the bytes
      and characters they span, or nothing when a record is not valid text.
      `Std.Csv` reads through it; see `Pudu.Eval.Csv`. -}
  bindName "csvRecords"
    ( monotype
        ( FunctionTypeValue False [bytesType, NominalType "Str" []]
            ( NominalType "Option"
                [ TupleTypeValue
                    [ NominalType "Array" [NominalType "Array" [NominalType "Str" []]]
                    , integerType
                    , integerType
                    ]
                ]
            )
        )
    )
  {-| The value a JSON text holds, or nothing when the native decoder leaves
      the text to `Std.Json.decode`'s own reading; see `Pudu.Eval.Json`. -}
  bindName "jsonDecode"
    (monotype (FunctionTypeValue False [NominalType "Str" []] (NominalType "Option" [NominalType stdJsonId []])))
  {-| A `Std.Json` value written as text, compact or pretty; see `Pudu.Eval.Json`. -}
  bindName "jsonEncode"
    ( monotype
        ( FunctionTypeValue False
            [ReferenceTypeValue False (NominalType stdJsonId []), boolType]
            (NominalType "Str" [])
        )
    )
  {-| A `Std.Html` page as text, a document's with its doctype line; see
      `Pudu.Eval.HtmlRender`. -}
  bindName "htmlRender"
    ( monotype
        ( FunctionTypeValue False
            [ReferenceTypeValue False (NominalType stdHtmlId []), boolType]
            (NominalType "Str" [])
        )
    )
  {-| A URL component percent-encoded; see `Pudu.Eval.UrlEncode`. -}
  bindName "urlEncodeComponent" (monotype (FunctionTypeValue False [NominalType "Str" []] (NominalType "Str" [])))
  {-| Linear-time regex kernels; see `Pudu.Eval.Regex`. -}
  bindName "regexIsMatch" (monotype (FunctionTypeValue False [NominalType "Array" [NominalType "Int" []], NominalType "Array" [NominalType "Int" []], NominalType "Str" [], NominalType "Bool" [], NominalType "Str" []] (NominalType "Bool" [])))
  bindName "regexFindSlots" (monotype (FunctionTypeValue False [NominalType "Array" [NominalType "Int" []], NominalType "Array" [NominalType "Int" []], NominalType "Int" [], NominalType "Str" [], NominalType "Bool" [], NominalType "Str" [], NominalType "Int" []] (NominalType "Array" [NominalType "Int" []])))
  bindName "regexFindAllSlots" (monotype (FunctionTypeValue False [NominalType "Array" [NominalType "Int" []], NominalType "Array" [NominalType "Int" []], NominalType "Int" [], NominalType "Str" [], NominalType "Bool" [], NominalType "Str" []] (NominalType "Array" [NominalType "Int" []])))
  {-| A request head's header pairs, or none for the caller to read; see
      `Pudu.Eval.HttpHeaders`. -}
  bindName "httpHeaderPairs" (monotype (FunctionTypeValue False [NominalType "Str" []] (NominalType "Array" [TupleTypeValue [NominalType "Str" [], NominalType "Str" []]])))
  {-| A `Std.Binary` node tree as bytes; see `Pudu.Eval.Binary`. -}
  bindName "binaryEncode"
    (monotype (FunctionTypeValue False [ReferenceTypeValue False (NominalType stdBinaryNodeId [])] (NominalType "Bytes" [])))
  {-| The node tree bytes hold, or why they hold none; see `Pudu.Eval.Binary`. -}
  bindName "binaryDecode"
    (monotype (FunctionTypeValue False [NominalType "Bytes" []] (NominalType "Result" [NominalType stdBinaryNodeId [], NominalType "Str" []])))
  {-| A document's root element, or nothing when the native reader leaves the
      document to `Std.Xml.decode`'s own reading; see `Pudu.Eval.Xml`. -}
  bindName "xmlDecode"
    (monotype (FunctionTypeValue False [NominalType "Str" []] (NominalType "Option" [NominalType stdXmlTagId []])))
 where
  laneSignatureType (arguments, result) = FunctionTypeValue False (map laneType arguments) (laneType result)
  laneType lane = case lane of
    LaneBytes -> bytesType
    LaneFloat -> floatType
    LaneInt -> integerType
    LaneFloats -> NominalType "Array" [floatType]
    LaneInts -> NominalType "Array" [integerType]
    LaneOption held -> NominalType "Option" [laneType held]
    LanePair -> TupleTypeValue [bytesType, bytesType]
    LaneTriple -> TupleTypeValue [bytesType, bytesType, bytesType]
  kernelType shape = case shape of
    FloatArguments count -> FunctionTypeValue False (replicate count floatType) floatType
    FloatToWord -> FunctionTypeValue False [floatType] (NominalType "UInt64" [])
    WordToFloat -> FunctionTypeValue False [NominalType "UInt64" []] floatType
    IntToFloat -> FunctionTypeValue False [integerType] floatType
    FloatToInt -> FunctionTypeValue False [floatType] (NominalType "Option" [integerType])
  wordMapType = NominalType "Map" [RigidType "K", NominalType "UInt64" []]
  byteType = NominalType "UInt8" []
  stdFlatMapId = NominalId (Just (ModuleName ("Std" NonEmpty.:| ["FlatMap"]))) "FlatMap"
  stdMultiMapId = NominalId (Just (ModuleName ("Std" NonEmpty.:| ["MultiMap"]))) "MultiMap"
  multiMapType = NominalType stdMultiMapId [RigidType "K", RigidType "V"]
  stdJsonId = NominalId (Just (ModuleName ("Std" NonEmpty.:| ["Json"]))) "Json"
  stdHtmlId = NominalId (Just (ModuleName ("Std" NonEmpty.:| ["Html"]))) "Html"
  stdBinaryNodeId = NominalId (Just (ModuleName ("Std" NonEmpty.:| ["Binary"]))) "Node"
  stdXmlTagId = NominalId (Just (ModuleName ("Std" NonEmpty.:| ["Xml"]))) "Tag"
  flatMapType v = NominalType stdFlatMapId [v]
  borrowFlatMap v = ReferenceTypeValue False (flatMapType v)
  optionOf = NominalType "Option" [RigidType "T"]
  resultOf = NominalType "Result" [RigidType "T", RigidType "E"]

{-| The type of every effect the runtime provides.

    Listed here and nowhere else, so the checker and the evaluator cannot
    disagree about which names exist or what they answer with. -}

{-| The type of every effect the runtime provides.

    Listed here and nowhere else, so the checker and the evaluator cannot
    disagree about which names exist or what they answer with. -}
effectSignatures :: [(Text, Scheme)]
effectSignatures =
  [ ("print", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("printError", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("printPart", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("printErrorPart", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("readLine", monotype (FunctionTypeValue False [] (resultOf (optionOf stringType))))
  , ("readFile", monotype (FunctionTypeValue False [stringType] (resultOf stringType)))
  , ("writeFile", monotype (FunctionTypeValue False [stringType, stringType] (resultOf unitTypeValue)))
  , ("appendFile", monotype (FunctionTypeValue False [stringType, stringType] (resultOf unitTypeValue)))
  , ("fileExists", monotype (FunctionTypeValue False [stringType] boolType))
  , ("spawnProgram", monotype (FunctionTypeValue False [stringType, arrayOf stringType] (resultOf integerType)))
  , ( "spawnProgramWith"
    , monotype
        ( FunctionTypeValue
            False
            [stringType, arrayOf stringType, arrayOf (TupleTypeValue [stringType, stringType]), boolType, stringType]
            (resultOf integerType)
        )
    )
  , ("childReadChunk", monotype (FunctionTypeValue False [integerType, integerType] (resultOf (NominalType "Option" [bytesType]))))
  , ("childReadErrorChunk", monotype (FunctionTypeValue False [integerType, integerType] (resultOf (NominalType "Option" [bytesType]))))
  , ("childWriteChunk", monotype (FunctionTypeValue False [integerType, bytesType] (resultOf unitTypeValue)))
  , ("childCloseInput", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("childWait", monotype (FunctionTypeValue False [integerType] (resultOf integerType)))
  , ("childWaitWithin", monotype (FunctionTypeValue False [integerType, integerType] (resultOf (NominalType "Option" [integerType]))))
  , ("childStop", monotype (FunctionTypeValue False [integerType] (resultOf integerType)))
  , ("signalWatchStop", monotype (FunctionTypeValue False [] boolType))
  , ("signalStopRequested", monotype (FunctionTypeValue False [] boolType))
  , ("removeFile", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("listDirectory", monotype (FunctionTypeValue False [stringType] (resultOf (arrayOf stringType))))
  , ("createDirectory", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("renamePath", monotype (FunctionTypeValue False [stringType, stringType] (resultOf unitTypeValue)))
  , ("writeFileAtomically", monotype (FunctionTypeValue False [stringType, bytesType] (resultOf unitTypeValue)))
  , ("createTemporaryFile", monotype (FunctionTypeValue False [stringType, stringType] (resultOf stringType)))
  , ("createDirectoryExclusive", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("removeEmptyDirectory", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("permissionsOf", monotype (FunctionTypeValue False [stringType] (resultOf integerType)))
  , ("setPermissionsOf", monotype (FunctionTypeValue False [stringType, integerType] (resultOf unitTypeValue)))
  , ("pathIsSymbolicLink", monotype (FunctionTypeValue False [stringType] (resultOf boolType)))
  , ("createSymbolicLink", monotype (FunctionTypeValue False [stringType, stringType] (resultOf unitTypeValue)))
  , ("canonicalPath", monotype (FunctionTypeValue False [stringType] (resultOf stringType)))
  , ("fileSize", monotype (FunctionTypeValue False [stringType] (resultOf integerType)))
  , ("modifiedTime", monotype (FunctionTypeValue False [stringType] (resultOf integerType)))
  , ("executablePath", monotype (FunctionTypeValue False [] (resultOf stringType)))
  , ("directoryExists", monotype (FunctionTypeValue False [stringType] boolType))
  , ("openReader", monotype (FunctionTypeValue False [stringType] (resultOf integerType)))
  , ("openWriter", monotype (FunctionTypeValue False [stringType] (resultOf integerType)))
  , ("openAppender", monotype (FunctionTypeValue False [stringType] (resultOf integerType)))
  , ("readChunk", monotype (FunctionTypeValue False [integerType, integerType] (resultOf (NominalType "Option" [bytesType]))))
  , ("writeChunk", monotype (FunctionTypeValue False [integerType, bytesType] (resultOf unitTypeValue)))
  , ("seekReader", monotype (FunctionTypeValue False [integerType, integerType] (resultOf unitTypeValue)))
  , ("flushWriter", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("closeHandle", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("tcpListen", monotype (FunctionTypeValue False [stringType, integerType, integerType] (resultOf integerType)))
  , ("tcpAccept", monotype (FunctionTypeValue False [integerType] (resultOf integerType)))
  , ("tcpConnect", monotype (FunctionTypeValue False [stringType, integerType] (resultOf integerType)))
  , ("tcpConnectWithin", monotype (FunctionTypeValue False [stringType, integerType, integerType] (resultOf integerType)))
  , ("socketSend", monotype (FunctionTypeValue False [integerType, bytesType] (resultOf unitTypeValue)))
  , ("socketSendWithin", monotype (FunctionTypeValue False [integerType, bytesType, integerType] (resultOf unitTypeValue)))
  , ("socketReceive", monotype (FunctionTypeValue False [integerType, integerType] (resultOf (NominalType "Option" [bytesType]))))
  , ("socketReceiveWithin", monotype (FunctionTypeValue False [integerType, integerType, integerType] (resultOf (NominalType "Option" [bytesType]))))
  , ("socketAwait", monotype (FunctionTypeValue False [integerType, integerType] (resultOf boolType)))
  , ("socketClose", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("socketFinish", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("socketPeer", monotype (FunctionTypeValue False [integerType] (resultOf stringType)))
  , ("socketPort", monotype (FunctionTypeValue False [integerType] (resultOf integerType)))
  , ("udpBind", monotype (FunctionTypeValue False [stringType, integerType] (resultOf integerType)))
  , ("udpSendTo", monotype (FunctionTypeValue False [integerType, stringType, integerType, bytesType] (resultOf integerType)))
  , ("udpRecvFromWithin", monotype (FunctionTypeValue False [integerType, integerType, integerType] (resultOf bytesType)))
  , ("unixListen", monotype (FunctionTypeValue False [stringType, integerType] (resultOf integerType)))
  , ("unixConnect", monotype (FunctionTypeValue False [stringType] (resultOf integerType)))
  , ("netResolve", monotype (FunctionTypeValue False [stringType] (resultOf stringType)))
  , ("socketSetNoDelay", monotype (FunctionTypeValue False [integerType, boolType] (resultOf unitTypeValue)))
  , ("socketSetKeepAlive", monotype (FunctionTypeValue False [integerType, boolType] (resultOf unitTypeValue)))
  , ("tlsConnect", monotype (FunctionTypeValue False [stringType, integerType] (resultOf integerType)))
  , ("gzipCompress", monotype (FunctionTypeValue False [bytesType, integerType, integerType] (resultOf bytesType)))
  , ("deflateRaw", monotype (FunctionTypeValue False [bytesType, integerType, integerType] (resultOf bytesType)))
  , ("inflateRaw", monotype (FunctionTypeValue False [bytesType, integerType] (resultOf bytesType)))
  , ("gzipDecompress", monotype (FunctionTypeValue False [bytesType, integerType] (resultOf bytesType)))
  , ("tlsUpgradeWithin", monotype (FunctionTypeValue False [integerType, stringType, integerType] (resultOf integerType)))
  , ("tlsConnectWithin", monotype (FunctionTypeValue False [stringType, integerType, integerType] (resultOf integerType)))
  , ("tlsSend", monotype (FunctionTypeValue False [integerType, bytesType] (resultOf unitTypeValue)))
  , ("tlsSendWithin", monotype (FunctionTypeValue False [integerType, bytesType, integerType] (resultOf unitTypeValue)))
  , ("tlsReceive", monotype (FunctionTypeValue False [integerType, integerType] (resultOf (NominalType "Option" [bytesType]))))
  , ("tlsReceiveWithin", monotype (FunctionTypeValue False [integerType, integerType, integerType] (resultOf (NominalType "Option" [bytesType]))))
  , ("tlsAwait", monotype (FunctionTypeValue False [integerType, integerType] (resultOf boolType)))
  , ("tlsClose", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("tlsCloseWithin", monotype (FunctionTypeValue False [integerType, integerType] (resultOf unitTypeValue)))
  , ("tlsPeer", monotype (FunctionTypeValue False [integerType] (resultOf stringType)))
  , ("spawnThread", monotype (FunctionTypeValue False [FunctionTypeValue False [] unitTypeValue] (resultOf integerType)))
  , ("attemptAction", monotype (FunctionTypeValue False [FunctionTypeValue False [] unitTypeValue] (resultOf unitTypeValue)))
  , ("attemptTracedAction", monotype (FunctionTypeValue False [FunctionTypeValue False [] unitTypeValue] (NominalType "Result" [unitTypeValue, TupleTypeValue [stringType, stringType]])))
  , ("joinThread", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("sleepMillis", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("channelOpen", monotype (FunctionTypeValue False [integerType] integerType))
  , ("channelPush", polytype [("T", 0)] [] (FunctionTypeValue False [integerType, RigidType "T"] (resultOf unitTypeValue)))
  , ("channelPull", polytype [("T", 0)] [] (FunctionTypeValue False [integerType] (resultOf (NominalType "Option" [RigidType "T"]))))
  , ("channelPullWithin", polytype [("T", 0)] [] (FunctionTypeValue False [integerType, integerType] (resultOf (NominalType "Option" [NominalType "Option" [RigidType "T"]]))))
  , ("channelWaiting", monotype (FunctionTypeValue False [integerType] (resultOf integerType)))
  , ("channelFinish", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("mutexOpen", monotype (FunctionTypeValue False [] integerType))
  , ("mutexAcquire", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("mutexAcquireWithin", monotype (FunctionTypeValue False [integerType, integerType] (resultOf boolType)))
  , ("mutexRelease", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("cellOpen", polytype [("T", 0)] [] (FunctionTypeValue False [RigidType "T"] integerType))
  , ("cellDispose", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("mutexDispose", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("mutexClose", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("forgetThread", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("atomicOpen", monotype (FunctionTypeValue False [integerType] integerType))
  , ("atomicLoad", monotype (FunctionTypeValue False [integerType] (resultOf integerType)))
  , ("atomicStore", monotype (FunctionTypeValue False [integerType, integerType] (resultOf unitTypeValue)))
  , ("atomicSwap", monotype (FunctionTypeValue False [integerType, integerType] (resultOf integerType)))
  , ("atomicFetchAdd", monotype (FunctionTypeValue False [integerType, integerType] (resultOf integerType)))
  , ("atomicCompareExchange", monotype (FunctionTypeValue False [integerType, integerType, integerType] (resultOf boolType)))
  , ("atomicDispose", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("rwLockOpen", monotype (FunctionTypeValue False [] integerType))
  , ("rwLockReadAcquire", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("rwLockReadRelease", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("rwLockWriteAcquire", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("rwLockWriteRelease", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("rwLockDispose", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("cellGet", polytype [("T", 0)] [] (FunctionTypeValue False [integerType] (resultOf (RigidType "T"))))
  , ("cellSwap", polytype [("T", 0)] [] (FunctionTypeValue False [integerType, RigidType "T"] (resultOf (RigidType "T"))))
  , ("secureRandomBytes", monotype (FunctionTypeValue False [integerType] (resultOf bytesType)))
  , ("desktopOpen", monotype (FunctionTypeValue False [stringType, integerType, integerType, boolType] (resultOf integerType)))
  , ("desktopPresent", monotype (FunctionTypeValue False [integerType, integerType, integerType, bytesType] (resultOf unitTypeValue)))
  , ("desktopPump", monotype (FunctionTypeValue False [integerType, integerType] (resultOf boolType)))
  , ("desktopInputs", monotype (FunctionTypeValue False [integerType] (resultOf stringType)))
  , ("desktopConfigure", monotype (FunctionTypeValue False (replicate 8 integerType <> [boolType]) (resultOf unitTypeValue)))
  , ("desktopClipboardRead", monotype (FunctionTypeValue False [] (resultOf stringType)))
  , ("desktopClipboardWrite", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("desktopAccessibility", monotype (FunctionTypeValue False [integerType, stringType] (resultOf unitTypeValue)))
  , ("desktopAccessibilityReport", monotype (FunctionTypeValue False [integerType] (resultOf stringType)))
  , ("desktopMenu", monotype (FunctionTypeValue False [integerType, stringType] (resultOf unitTypeValue)))
  , ("desktopMenuReport", monotype (FunctionTypeValue False [integerType] (resultOf stringType)))
  , ("desktopClose", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("webviewSend", monotype (FunctionTypeValue False [stringType] (resultOf unitTypeValue)))
  , ("webviewPump", monotype (FunctionTypeValue False [integerType] (resultOf boolType)))
  , ("webviewEvents", monotype (FunctionTypeValue False [] (resultOf bytesType)))
  , ("webviewBody", monotype (FunctionTypeValue False [integerType] (resultOf bytesType)))
  , ("webviewRespond", monotype (FunctionTypeValue False [integerType, integerType, stringType, bytesType] (resultOf unitTypeValue)))
  , ("vaultAvailable", monotype (FunctionTypeValue False [] (resultOf boolType)))
  , ("vaultStore", monotype (FunctionTypeValue False [stringType, stringType, stringType] (resultOf unitTypeValue)))
  , ("vaultRead", monotype (FunctionTypeValue False [stringType, stringType] (resultOf stringType)))
  , ("vaultDelete", monotype (FunctionTypeValue False [stringType, stringType] (resultOf unitTypeValue)))
  , ("audioDevicePlay", monotype (FunctionTypeValue False [integerType, integerType, bytesType, integerType, integerType, integerType] (resultOf integerType)))
  , ("audioStreamOpen", monotype (FunctionTypeValue False [integerType, integerType, integerType, integerType] (resultOf (arrayOf integerType))))
  , ("audioStreamWrite", monotype (FunctionTypeValue False [integerType, integerType, integerType, bytesType, integerType] (resultOf (arrayOf integerType))))
  , ("audioStreamPause", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("audioStreamResume", monotype (FunctionTypeValue False [integerType] (resultOf unitTypeValue)))
  , ("audioStreamVolume", monotype (FunctionTypeValue False [integerType, floatType] (resultOf unitTypeValue)))
  , ("audioStreamSnapshot", monotype (FunctionTypeValue False [integerType] (resultOf (arrayOf integerType))))
  , ("audioStreamClose", monotype (FunctionTypeValue False [integerType, boolType, integerType] (resultOf unitTypeValue)))
  , ("arguments", monotype (FunctionTypeValue False [] (arrayOf stringType)))
  , ("environment", monotype (FunctionTypeValue False [] (arrayOf (TupleTypeValue [stringType, stringType]))))
  , ("temporaryPath", monotype (FunctionTypeValue False [] stringType))
  , ("userHome", monotype (FunctionTypeValue False [] (NominalType "Option" [stringType])))
  , ("pathSeparators", monotype (FunctionTypeValue False [] (arrayOf stringType)))
  , ("searchSeparator", monotype (FunctionTypeValue False [] stringType))
  , ("exit", monotype (FunctionTypeValue False [integerType] UnitTypeValue))
  , ("clock", monotype (FunctionTypeValue False [] integerType))
  , ("clockNanos", monotype (FunctionTypeValue False [] integerType))
  , ("now", monotype (FunctionTypeValue False [] integerType))
  , ("zoneOffset", monotype (FunctionTypeValue False [] integerType))
  ,
    ( "formatTime"
    , monotype
        (FunctionTypeValue False [stringType, integerType, stringType] (resultOf stringType))
    )
  ,
    ( "parseTime"
    , monotype (FunctionTypeValue False [stringType, stringType] (resultOf integerType))
    )
  ,
    ( "runProgram"
    , monotype
        ( FunctionTypeValue False
            [stringType, arrayOf stringType, stringType]
            (resultOf (TupleTypeValue [integerType, stringType, stringType]))
        )
    )
  ]
 where
  resultOf held = NominalType "Result" [held, stringType]
  optionOf held = NominalType "Option" [held]
  arrayOf held = NominalType "Array" [held]
  unitTypeValue = UnitTypeValue

{-| The names the effects are bound under, for the prelude and the compile-time
    purity check that must know them. -}
