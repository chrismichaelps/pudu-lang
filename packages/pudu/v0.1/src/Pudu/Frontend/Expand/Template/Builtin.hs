{-| @Frontend.Expand.Template.Builtin — the templates available without an import -}
module Pudu.Frontend.Expand.Template.Builtin
  ( BuiltinTemplate (..)
  , builtinTemplates
  , isBuiltinTemplate
  ) where

import Data.Map.Strict (Map)
import qualified Data.Map.Strict as Map
import Data.Text (Text)

{-| @Expand.BuiltinTemplate — how a template the compiler provides is described -}
data BuiltinTemplate = BuiltinTemplate
  { builtinHeader :: !Text
  , builtinSummary :: !Text
  }
  deriving stock (Eq, Show)

isBuiltinTemplate :: Text -> Bool
isBuiltinTemplate name = Map.member name builtinTemplates

{-| Every template the expander evaluates itself, by name. -}
builtinTemplates :: Map Text BuiltinTemplate
builtinTemplates = Map.fromList
  [ ("Partial", BuiltinTemplate "template Partial[T]"
      "Makes every field of a record or sum variant payload `Option[...]` (idempotent).")
  , ("WrapOption", BuiltinTemplate "template WrapOption[T]"
      "Wraps `T` in `Option[T]` if it is not already an `Option`.")
  , ("DeepOptional", BuiltinTemplate "template DeepOptional[T]"
      "Recursively makes all nested record fields optional (cycle-safe).")
  , ("DeepRequired", BuiltinTemplate "template DeepRequired[T]"
      "Recursively unwraps `Option[...]` on all nested record fields.")
  , ("MakeOptional", BuiltinTemplate "template MakeOptional[T, #{keys}]"
      "Makes only the listed fields of record `T` optional (`Option[...]`).")
  , ("MakeRequired", BuiltinTemplate "template MakeRequired[T, #{keys}]"
      "Unwraps `Option[...]` on only the listed fields of record `T`.")
  , ("Readonly", BuiltinTemplate "template Readonly[T]"
      "Strips `mut` from all fields of record `T` (idempotent).")
  , ("Mutable", BuiltinTemplate "template Mutable[T]"
      "Marks all fields of record `T` as `mut` (idempotent).")
  , ("DeepReadonly", BuiltinTemplate "template DeepReadonly[T]"
      "Recursively strips `mut` across `T` and all nested records (idempotent).")
  , ("DeepMutable", BuiltinTemplate "template DeepMutable[T]"
      "Recursively marks fields as `mut` across `T` and all nested records (idempotent).")
  , ("SetReadonly", BuiltinTemplate "template SetReadonly[T, #{keys}]"
      "Strips `mut` from only the listed fields of record `T` (typo-checked).")
  , ("SetMutable", BuiltinTemplate "template SetMutable[T, #{keys}]"
      "Marks only the listed fields of record `T` as `mut` (typo-checked).")
  , ("FieldOf", BuiltinTemplate "template FieldOf[T, #{field}]"
      "Extracts the type of `field` from record `T` (typo-checked).")
  , ("Merge", BuiltinTemplate "template Merge[A, B]"
      "Collision-free intersection / merge of records `A` and `B` (same as `A & B`).")
  , ("OmitNever", BuiltinTemplate "template OmitNever[T]"
      "Removes all fields of record `T` whose type is `Never`.")
  , ("DeepOmit", BuiltinTemplate "template DeepOmit[T, #{keys}]"
      "Recursively removes all fields matching `#{keys}` from record `T` and nested records.")
  , ("DeepPick", BuiltinTemplate "template DeepPick[T, #{keys}]"
      "Recursively retains only fields matching `#{keys}` across record `T` and nested records.")
  , ("ReturnType", BuiltinTemplate "template ReturnType[F]"
      "Extracts the return type of a function type (`async fn` yields `Task[R]`).")
  , ("Params", BuiltinTemplate "template Params[F]"
      "Extracts the parameter tuple type of a function type.")
  , ("SyncFn", BuiltinTemplate "template SyncFn[F]"
      "Converts an `async fn` type into its synchronous `fn` counterpart.")
  , ("AsyncFn", BuiltinTemplate "template AsyncFn[F]"
      "Converts a synchronous `fn` type into its `async fn` counterpart.")
  , ("PureFn", BuiltinTemplate "template PureFn[F]"
      "Strips `unsafe(...)` capabilities from a function type.")
  , ("RouteParams", BuiltinTemplate "template RouteParams[Pattern]"
      "Extracts `:param` segments from a compile-time URL pattern string literal into a flat `{ param: Str, ... }` record.")
  , ("PrefixKeys", BuiltinTemplate "template PrefixKeys[T, Prefix]"
      "Prepends string literal `Prefix` to every field name of record `T` (collision-checked).")
  , ("SuffixKeys", BuiltinTemplate "template SuffixKeys[T, Suffix]"
      "Appends string literal `Suffix` to every field name of record `T` (collision-checked).")
  , ("SnakeKeys", BuiltinTemplate "template SnakeKeys[T]"
      "Converts every camelCase field name of record `T` to snake_case (collision-checked).")
  , ("CamelKeys", BuiltinTemplate "template CamelKeys[T]"
      "Converts every snake_case field name of record `T` to camelCase (collision-checked).")
  , ("QueryParams", BuiltinTemplate "template QueryParams[Spec]"
      "Extracts comma-separated query parameter names into `{ param: Option[Str], ... }`.")
  , ("TupleConcat", BuiltinTemplate "template TupleConcat[A, B]"
      "Concatenates arbitrary-length tuples `A` and `B`.")
  , ("TuplePush", BuiltinTemplate "template TuplePush[T, X]"
      "Appends element `X` onto arbitrary-length tuple `T`.")
  , ("TupleUnshift", BuiltinTemplate "template TupleUnshift[X, T]"
      "Prepends element `X` onto arbitrary-length tuple `T`.")
  , ("TupleReverse", BuiltinTemplate "template TupleReverse[T]"
      "Reverses an arbitrary-length tuple `T`.")
  , ("TupleHead", BuiltinTemplate "template TupleHead[T]"
      "Extracts the first element type of arbitrary-length tuple `T`.")
  , ("TupleTail", BuiltinTemplate "template TupleTail[T]"
      "Drops the first element of arbitrary-length tuple `T`.")
  , ("TupleInit", BuiltinTemplate "template TupleInit[T]"
      "Drops the last element of arbitrary-length tuple `T`.")
  , ("TupleLast", BuiltinTemplate "template TupleLast[T]"
      "Extracts the last element type of arbitrary-length tuple `T`.")
  , ("TupleZip", BuiltinTemplate "template TupleZip[A, B]"
      "Zips two arbitrary-length tuples pairwise into `((A0, B0), ...)`.")
  , ("Packed", BuiltinTemplate "template Packed[T]"
      "Reorders record fields by descending natural C11 alignment to minimize struct padding.")
  , ("VariantPayload", BuiltinTemplate "template VariantPayload[S, #{Variant}]"
      "Extracts the payload type of `Variant` from sum type `S` (typo-checked).")
  ]
