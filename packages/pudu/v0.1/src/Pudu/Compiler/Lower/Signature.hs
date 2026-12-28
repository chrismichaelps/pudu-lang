{-| @Pudu.Compiler.Lower.Signature — memoized admission of reachable native signatures. -}
module Pudu.Compiler.Lower.Signature (ensureSignature, expansionMark, functionLevelRefusal, taskResultKey, taskSignatureResult) where

import qualified Data.Map.Strict as Map
import Data.Set (Set)
import qualified Data.Set as Set
import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Compiler.Lower.Default (trailingDefaults)
import Pudu.Compiler.Lower.Dynamic (runtimeResultType, settledMutableLayout)
import Pudu.Compiler.Lower.State
  ( CoreSignature (..), Instance (..), LowerContext (..), LowerState (..), MutableSite (MutableParameterSite), intType, refuse )
import Pudu.Compiler.Lower.Types (formedCoreTypeIn, lookupScheme, nativeValueType, typeBindings)
import Pudu.Type.Value (Scheme (..), Type (FunctionTypeRequiring, ReferenceTypeValue, RestrictedType), requiredCount)
import Pudu.Core
import Pudu.Frontend.Syntax
  ( Function (..), FunctionBody (..), Located (..), Parameter (..), TypeParam (..) )
import Pudu.Source (Span, spanOrigin, spanStart, unOffset)

taskResultKey :: Text -> Span -> Text
taskResultKey parent at = parent <> "#" <> Text.pack (show (unOffset (spanStart at))) <> expansionMark at

{-| Which copy of a written body this is, when expansion made several: a derive
    or a macro repeats one position once per field or use, and each copy holds
    its own constants and types. -}
expansionMark :: Span -> Text
expansionMark at = case spanOrigin at of
  Nothing -> ""
  Just (_, request, ordinal) -> "@" <> Text.pack (show (unOffset (spanStart request))) <> "." <> Text.pack (show ordinal)

taskSignatureResult :: LowerContext -> Text -> Function -> CoreType -> CoreType
taskSignatureResult context parent function checked = case (functionBody function, checked) of
  (Just body, CoreFunctionType [] result) ->
    CoreFunctionType [] (runtimeResultType result
      (Map.findWithDefault Set.empty (taskResultKey parent (locatedSpan body)) (contextRuntimeResults context)))
  _ -> checked

{-| Admit each reachable monomorphic signature once, including refusals,
    memoized by the function's canonical name. The scheme is read from the
    current module's facts, so the caller enters the function's module first.
    An instance brings its own scheme; its rigid parameters must all be bound
    in the current facts, and then its bounds were already proved by checking
    for the types they are bound to. -}
ensureSignature :: Text -> Located Function -> LowerState -> (LowerState, Maybe CoreSignature)
ensureSignature key located state = case Map.lookup key (contextSignatures context) of
  Just memo -> (state, memo)
  Nothing -> case boundFunctionRefusal (Map.keysSet (typeBindings (contextTypes context))) function of
    Just (spanValue, construct) -> memoize (refuse spanValue construct state) Nothing
    Nothing -> case unrestricted <$> maybe (lookupScheme (contextTypes context) name) (Just . instanceScheme) (Map.lookup key (contextInstances context)) of
      Just Scheme{schemeParams, schemeBounds, schemeType = FunctionTypeRequiring asynchronous inputs required result}
        | all ((`Map.member` typeBindings (contextTypes context)) . fst) schemeParams
        , not asynchronous || null [() | ReferenceTypeValue True _ <- inputs]
        , not (null schemeParams) || null schemeBounds
        , length inputs == length (functionParameters function)
        , requiredCount required >= length inputs - length defaults
        , requiredCount required <= length inputs ->
            let (afterParameters, given) = foldl' validateParameter (state, [])
                  (zip3 [0 ..] (map locatedValue (functionParameters function)) inputs)
                loaned = [index | (index, ReferenceTypeValue True _) <- zip [0 ..] inputs]
                parameters = zipWith carry [0 ..] given
                  <> [CoreParameter (CoreLocal (length inputs) suppliedCountName intType) atName | requiredCount required < length inputs]
                carry index parameter
                  | index `elem` loaned =
                      let local = coreParameterLocal parameter
                          kind = settledMutableLayout context (MutableParameterSite key index) (coreLocalType local)
                       in parameter{coreParameterLocal = local{coreLocalType = kind}}
                  | otherwise = parameter
                (afterReturn, answered) = validateReturn afterParameters result
                -- An async function answers the task of its body.
                resultType = if asynchronous then taskSignatureResult context key function (CoreFunctionType [] answered)
                  else runtimeResultType answered (Map.findWithDefault Set.empty key (contextRuntimeResults context))
                added = length (contextRefusals (lowerContext afterReturn))
                  - length (contextRefusals context)
             in if added == 0
                  then memoize afterReturn (Just (CoreSignature parameters resultType loaned))
                  else memoize afterReturn Nothing
      _ -> memoize (refuse atName "a function without a supported solved monomorphic signature" state) Nothing
  where
    context = lowerContext state
    function = locatedValue located
    name = locatedValue (functionName function)
    atName = locatedSpan (functionName function)
    defaults = [value | Just value <- trailingDefaults function]
    memoize after memo =
      ( after
          { lowerContext =
              (lowerContext after)
                { contextSignatures = Map.insert key memo (contextSignatures context) }
          }
      , memo
      )

    -- A `&mut T` parameter holds a T: the call copies the place's value in
    -- and stores the parameter's final value back.
    validateParameter (current, collected) (index, parameter, parameterTypeValue) =
      case formedCoreTypeIn (contextTypes (lowerContext current)) (lent parameterTypeValue) of
        Just coreType | nativeValueType coreType ->
          ( current
          , collected <> [CoreParameter
              { coreParameterLocal = CoreLocal index (locatedValue (parameterName parameter)) coreType
              , coreParameterSpan = locatedSpan (parameterName parameter)
              }]
          )
        projected ->
          ( refuse (maybe (locatedSpan (parameterName parameter)) locatedSpan (parameterType parameter))
              (maybe "a parameter type outside the native subset" (("a parameter of type " <>) . coreTypeName) projected) current
          , collected
          )

    validateReturn current result = case formedCoreTypeIn (contextTypes (lowerContext current)) result of
      Just coreType | nativeValueType coreType -> (current, coreType)
      projected ->
        ( refuse (maybe atName locatedSpan (functionReturn function))
            (maybe "a return type outside the native subset" (("a return type of " <>) . coreTypeName) projected) current
        , intType
        )

    lent (ReferenceTypeValue True target) = target
    lent other = other

    -- What an unsafe function may reach was checked where it is called; the
    -- function under the restriction is what runs.
    unrestricted scheme = case schemeType scheme of
      RestrictedType _ inner -> scheme{schemeType = inner}
      _ -> scheme

functionLevelRefusal :: Function -> Maybe (Span, Text)
functionLevelRefusal = boundFunctionRefusal Set.empty

{-| A copy of a generic function knows its type parameters, and checking
    proved its constraints for them, so neither refuses there. -}
boundFunctionRefusal :: Set Text -> Function -> Maybe (Span, Text)
boundFunctionRefusal bound function
  | not specialized = Just (atName, "type parameters")
  | not (null (functionConstraints function)) && null (functionTypeParams function) = Just (atName, "function constraints")
  | otherwise = case functionBody function of
      Nothing -> Just (atName, "a function without a body")
      Just (Located _ (ExpressionBody _)) -> Nothing
      Just (Located _ (BlockBody _)) -> Nothing
  where
    atName = locatedSpan (functionName function)
    specialized = all ((`Set.member` bound) . locatedValue . typeParamName . locatedValue) (functionTypeParams function)
