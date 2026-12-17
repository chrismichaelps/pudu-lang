{-| @Type.Readable — a checker type as a reader can write it. A record shape
    that template expansion named is shown as its fields, since no program can
    write that name. -}
module Pudu.Type.Readable
  ( readableTypeWith
  ) where

import Data.Char (isDigit)
import Data.List (nub, sortOn)
import Data.Ord (Down (..))
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Type.Value (NominalId, Type (..), nominalName, renderType)

-- | Renders a type, unfolding each generated record through the field lookup.
readableTypeWith :: Monad m => (NominalId -> m (Maybe [(Text, Type)])) -> Type -> m Text
readableTypeWith fieldsOf = go generatedDepthLimit
 where
  go depth typeValue
    | depth <= 0 = pure (renderType typeValue)
    | otherwise = do
        shapes <- mapM (shapeOf depth) (nub (generatedRecords typeValue))
        let byLength = sortOn (Down . Text.length . fst) [shape | Just shape <- shapes]
        pure (foldl (\txt (name, fields) -> replaceName name fields txt) (renderType typeValue) byLength)
  shapeOf depth identity = do
    declared <- fieldsOf identity
    case declared of
      Nothing -> pure Nothing
      Just fields -> do
        rendered <- mapM (\(field, fieldType) -> ((field <> ": ") <>) <$> go (depth - 1) fieldType) fields
        pure (Just (nominalName identity, "{ " <> Text.intercalate ", " rendered <> " }"))

-- | Nested generated shapes are unfolded this many levels deep.
generatedDepthLimit :: Int
generatedDepthLimit = 8

generatedRecords :: Type -> [NominalId]
generatedRecords typeValue = case typeValue of
  NominalType identity arguments
    | generatedPrefix `Text.isPrefixOf` nominalName identity -> identity : concatMap generatedRecords arguments
    | otherwise -> concatMap generatedRecords arguments
  TupleTypeValue members -> concatMap generatedRecords members
  FunctionTypeRequiring _ inputs _ result -> concatMap generatedRecords (result : inputs)
  ReferenceTypeValue _ target -> generatedRecords target
  AppliedType head' arguments -> concatMap generatedRecords (head' : arguments)
  RestrictedType _ inner -> generatedRecords inner
  _ -> []

-- | The prefix template expansion gives the record shapes it names.
generatedPrefix :: Text
generatedPrefix = "__PuduTemplate_"

-- | Replaces whole occurrences of a generated name: `_1` does not match inside `_12`.
replaceName :: Text -> Text -> Text -> Text
replaceName name replacement = go
 where
  go txt = case Text.breakOn name txt of
    (before, rest)
      | Text.null rest -> before
      | otherwise ->
          let after = Text.drop (Text.length name) rest
           in case Text.uncons after of
                Just (c, _) | isDigit c -> before <> name <> go after
                _ -> before <> replacement <> go after
