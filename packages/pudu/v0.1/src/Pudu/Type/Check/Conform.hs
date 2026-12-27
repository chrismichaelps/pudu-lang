{-| @Type.Check.Conform — holds an implementation to the trait it names.

    A call through a bound is checked against the trait alone. It runs as it was
    checked when the implementation provides every member the trait leaves
    without a body, gives each the signature the trait declares, and writes
    nothing the trait does not name. -}
module Pudu.Type.Check.Conform
  ( Promise (..)
  , checkMembers
  , checkSignature
  , signatureAgrees
  ) where

import Control.Monad (unless)
import Data.Foldable (for_)
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Frontend.Syntax.Located (Located (..))
import Pudu.Frontend.Syntax.Tree (Function (..), Impl (..), Trait (..))
import Pudu.Type.Env (Checker, report)
import Pudu.Type.Unify (unify)
import Pudu.Type.Value (Type (..), renderType)

{-| A member as one side states it, in the implementation's own names: how many
    arguments each of its type parameters takes, what they must implement, and
    its type. -}
data Promise = Promise
  { promiseArities :: ![Int]
  , promiseBounds :: ![(Text, [Type])]
  , promiseType :: !Type
  }

{-| Compare the names an implementation writes with the names its trait
    declares. `inherited` holds the members the trait's own bodies supply. -}
checkMembers :: Text -> [Located Function] -> Trait -> Impl -> Checker ()
checkMembers target inherited trait value = do
  unless (null missing) $
    report "E3123" (locatedSpan (implTrait value))
      (target <> " does not provide " <> Text.intercalate ", " missing <> ", which " <> traitText <> " requires")
      (Just "write each of them here, or give it a body in the trait")
  for_ unknown $ \name ->
    report "E3124" (locatedSpan name) (traitText <> " has no member " <> locatedValue name)
      (Just ("its members are " <> Text.intercalate ", " declared))
  for_ (repeated [] written) $ \name ->
    report "E3126" (locatedSpan name) (locatedValue name <> " is written more than once in this implementation")
      (Just "keep one of them")
 where
  traitText = locatedValue (traitName trait)
  names = map (functionName . locatedValue)
  written = names (implFunctions value)
  declared = map locatedValue (names (traitMembers trait))
  provided = map locatedValue (written <> names inherited)
  missing = filter (`notElem` provided) declared
  unknown = filter ((`notElem` declared) . locatedValue) written

repeated :: [Text] -> [Located Text] -> [Located Text]
repeated _ [] = []
repeated seen (name : rest)
  | locatedValue name `elem` seen = name : repeated seen rest
  | otherwise = repeated (locatedValue name : seen) rest

{-| Hold a written member to its promise. What the implementation leaves
    unwritten takes the promised type. A member may ask its type parameters for
    less than the trait promises, and never for more. -}
checkSignature :: Text -> Located Text -> Promise -> Promise -> Checker ()
checkSignature traitText name promised written
  | promiseArities promised /= promiseArities written =
      refuse (count promised <> " in " <> traitText <> " and " <> count written <> " here")
  | not (signatureAgrees (promiseType promised) (promiseType written)) =
      refuse (renderType (promiseType promised) <> " in " <> traitText <> " and " <> renderType (promiseType written) <> " here")
  | (parameter, bound) : _ <- excess =
      report "E3125" (locatedSpan name)
        (locatedValue name <> " asks for " <> parameter <> ": " <> renderType bound <> ", which " <> traitText <> " does not promise")
        (Just "add the bound to the trait's member, or do without it here")
  | otherwise = () <$ unify (locatedSpan name) (promiseType promised) (promiseType written)
 where
  refuse difference =
    report "E3125" (locatedSpan name) (locatedValue name <> " is " <> difference)
      (Just "give it the signature the trait declares")
  count side = case length (promiseArities side) of
    1 -> "generic over 1 type"
    several -> "generic over " <> Text.pack (show several) <> " types"
  excess =
    [ (parameter, bound)
    | (parameter, bounds) <- promiseBounds written, bound <- bounds
    , bound `notElem` concat [held | (owner, held) <- promiseBounds promised, owner == parameter]
    ]

{-| Whether two signatures are one, with every unwritten part open. -}
signatureAgrees :: Type -> Type -> Bool
signatureAgrees promised written = case (promised, written) of
  (VariableType _, _) -> True
  (_, VariableType _) -> True
  (ErrorType, _) -> True
  (_, ErrorType) -> True
  (NominalType left lefts, NominalType right rights) -> left == right && agreeAll lefts rights
  (AppliedType left lefts, AppliedType right rights) -> signatureAgrees left right && agreeAll lefts rights
  (TupleTypeValue lefts, TupleTypeValue rights) -> agreeAll lefts rights
  (FunctionTypeRequiring leftAsync lefts _ left, FunctionTypeRequiring rightAsync rights _ right) ->
    leftAsync == rightAsync && agreeAll lefts rights && signatureAgrees left right
  (ReferenceTypeValue leftMutable left, ReferenceTypeValue rightMutable right) ->
    leftMutable == rightMutable && signatureAgrees left right
  (RestrictedType lefts left, RestrictedType rights right) -> lefts == rights && signatureAgrees left right
  _ -> promised == written
 where
  agreeAll lefts rights = length lefts == length rights && and (zipWith signatureAgrees lefts rights)
