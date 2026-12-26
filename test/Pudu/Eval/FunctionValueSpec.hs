{-| @Test.Eval.FunctionValueSpec — a loop that calls a function held by a name
    calls the one the name holds this time, whatever it held when the loop was
    first planned. -}
module Pudu.Eval.FunctionValueSpec (functionValueProperties) where

import Data.Text (Text)
import Test.QuickCheck (Property, conjoin)

import Pudu.Eval.VmCoverageSpec (agrees)

functionValueProperties :: [(String, IO Property)]
functionValueProperties =
  [ ("function values: an array writer passed to a loop is the one that writes", conjoin <$> mapM agrees writers)
  , ("function values: a constructor passed to a loop is the one that makes", conjoin <$> mapM agrees makers)
  , ("function values: a variant a function captured is the one it reads", agrees captured)
  ]

type Program = ([Text], [Text], Text)

writers :: [Program]
writers =
  [ ( [ "fn setA(xs: Array[Int], i: Int, v: Int) -> Array[Int] { xs.remove(i).insert(i, v) }"
      , "fn setB(xs: Array[Int], i: Int, v: Int) -> Array[Int] { " <> other <> " }"
      , "fn run(f: fn(Array[Int], Int, Int) -> Array[Int]) -> Array[Int] { var xs = [0, 0, 0]\n for i in 0..3 { xs = f(xs, i, i + 1) }\n xs }"
      ]
    , []
    , "(run(setA), run(setB), run(setA))"
    )
  | other <- ["xs.remove(i).insert(i, v + 100)", "xs.push(v * 100 + i)", "xs"]
  ]

makers :: [Program]
makers =
  [ ( [ "type Side = Left(Int) | Right(Int)"
      , "fn run(make: fn(Int) -> Side) -> Int { var sum = 0\n for i in 0..4 { match make(i) { case Left(n) => { sum = sum + n } case Right(n) => { sum = sum + n * 100 } } }\n sum }"
      ]
    , []
    , "(run(Left), run(Right), run(Left))"
    )
  ]

captured :: Program
captured =
  ( [ "type Way = Up | Down"
    , "fn stepper(way: Way) -> fn(Int) -> Int { fn(n: Int) -> Int { match way { case Up => n + 1 case Down => n - 1 } } }"
    , "fn run(step: fn(Int) -> Int) -> Int { var at = 0\n for _ in 0..5 { at = step(at) }\n at }"
    ]
  , []
  , "(run(stepper(Up)), run(stepper(Down)), run(stepper(Up)))"
  )
