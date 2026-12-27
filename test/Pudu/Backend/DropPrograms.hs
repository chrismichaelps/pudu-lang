{-| @Test.Backend.DropPrograms — values that need drop are dropped once, in
    reverse declaration order, on every way a scope ends, with the same trace
    in the interpreter and native code. -}
module Pudu.Backend.DropPrograms
  ( dropSuccessPrograms
  , dropStopPrograms
  ) where

import Data.Text (Text)
import qualified Data.Text as Text
import Pudu.Comptime.Limits (callDepthLimit)

{-| Programs that finish, with the trace both engines print. -}
dropSuccessPrograms :: [(String, Text, Text)]
dropSuccessPrograms =
  [ ( "every way a scope ends drops what it owns, newest first"
    , program
        [ "type Pair = { left: Res, right: Res }"
        , "fn make(name: Str) -> Res { Res{name: name} }"
        , "fn consume(r: Res) -> () {"
        , "  let _ = print(\"consume \" + r.name)"
        , "}"
        , "fn passBack(r: Res) -> Res { r }"
        , "fn early(flag: Bool) -> Int {"
        , "  let guard = make(\"guard\")"
        , "  if flag { return 1 }"
        , "  let late = make(\"late\")"
        , "  2"
        , "}"
        , "fn fallible(ok: Bool) -> Result[Int, Str] {"
        , "  let held = make(\"held\")"
        , "  let value: Result[Int, Str] = if ok { Ok(1) } else { Err(\"no\") }"
        , "  let got = value?"
        , "  Ok(got + 1)"
        , "}"
        , "fn conditional(flag: Bool) -> Int {"
        , "  let r = make(\"cond\")"
        , "  if flag { let taken = r }"
        , "  0"
        , "}"
        , "fn main() -> Int {"
        , "  let a = make(\"a\")"
        , "  let b = make(\"b\")"
        , "  {"
        , "    let inner = make(\"inner\")"
        , "    let _ = print(\"in block\")"
        , "  }"
        , "  consume(make(\"arg\"))"
        , "  let kept = passBack(make(\"back\"))"
        , "  var v = make(\"v1\")"
        , "  v = make(\"v2\")"
        , "  let _ = make(\"discard\")"
        , "  make(\"statement\")"
        , "  let _ = print(\"early \" + display(early(true)))"
        , "  let _ = print(\"early \" + display(early(false)))"
        , "  let _ = print(\"cond \" + display(conditional(true)))"
        , "  let _ = print(\"cond \" + display(conditional(false)))"
        , "  let _ = print(show(fallible(false)))"
        , "  var i = 0"
        , "  while i < 2 {"
        , "    let turn = make(\"turn\" + display(i))"
        , "    i = i + 1"
        , "    if i == 1 { continue }"
        , "    break"
        , "  }"
        , "  let p = Pair{left: make(\"left\"), right: make(\"right\")}"
        , "  let o = Some(make(\"some\"))"
        , "  match o {"
        , "    case Some(r) => { let _ = print(\"matched \" + r.name) }"
        , "    case None => { }"
        , "  }"
        , "  let _ = print(\"end\")"
        , "  0"
        , "}"
        ]
    , lines'
        [ "in block", "drop inner", "consume arg", "drop arg", "drop v1", "drop discard"
        , "drop statement", "drop guard", "early 1", "drop late", "drop guard", "early 2"
        , "drop cond", "cond 0", "drop cond", "cond 0"
        , "drop held", "Err(\"no\")", "drop turn0", "drop turn1", "matched some", "drop some"
        , "end", "drop left", "drop right", "drop v2", "drop back", "drop b", "drop a" ] )
  , ( "a value's own drop runs before its parts, and replaced values drop before the store"
    , program
        [ "type Holder = { label: Str, first: Res, second: Option[Res] }"
        , "impl Drop for Holder {"
        , "  fn drop(self: &mut Self) -> () {"
        , "    let _ = print(\"drop holder \" + self.label)"
        , "  }"
        , "}"
        , "fn pair() -> (Res, Res) { (Res{name: \"p1\"}, Res{name: \"p2\"}) }"
        , "fn main() -> Int {"
        , "  let h = Holder{label: \"h\", first: Res{name: \"f\"}, second: Some(Res{name: \"s\"})}"
        , "  let (x, y) = pair()"
        , "  var w = Res{name: \"w1\"}"
        , "  var n = 0"
        , "  while n < 3 {"
        , "    w = Res{name: \"w\" + display(n + 2)}"
        , "    n = n + 1"
        , "  }"
        , "  let moved = w"
        , "  let _ = print(\"done \" + x.name + y.name + moved.name)"
        , "  0"
        , "}"
        ]
    , lines'
        [ "drop w1", "drop w2", "drop w3", "done p1p2w4", "drop w4", "drop p2", "drop p1"
        , "drop holder h", "drop f", "drop s" ] )
  , ( "a value lent with &mut stays with its owner and is dropped once, when the owner ends"
    , program
        [ "type Ticket = { mut seat: Str, mut uses: Int }"
        , "impl Drop for Ticket {"
        , "  fn drop(self: &mut Self) -> () {"
        , "    let _ = print(\"drop \" + self.seat + display(self.uses))"
        , "  }"
        , "}"
        , "trait Use { fn use(self: &mut Self) -> () }"
        , "impl Use for Ticket {"
        , "  fn use(self: &mut Self) -> () { self.uses = self.uses + 1 }"
        , "}"
        , "fn change(ticket: &mut Ticket, seat: Str) -> () { ticket.seat = seat }"
        , "fn attempt(ticket: &mut Ticket, stop: Bool) -> Int {"
        , "  ticket.use()"
        , "  if stop { return 1 }"
        , "  change(&mut *ticket, \"C\")"
        , "  2"
        , "}"
        , "fn put(seat: &mut Str) -> () { *seat = \"D\" }"
        , "fn main() -> Int {"
        , "  var mine = Ticket{seat: \"A\", uses: 0}"
        , "  change(&mut mine, \"B\")"
        , "  mine.use()"
        , "  let _ = print(mine.seat + display(mine.uses))"
        , "  let _ = print(display(attempt(&mut mine, true)) + mine.seat)"
        , "  let _ = print(display(attempt(&mut mine, false)) + mine.seat)"
        , "  put(&mut mine.seat)"
        , "  let _ = print(\"lent \" + mine.seat)"
        , "  mine = Ticket{seat: \"E\", uses: 9}"
        , "  let _ = print(\"end\")"
        , "  0"
        , "}"
        ]
    , lines' [ "B1", "1B", "2C", "lent D", "drop D3", "end", "drop E9" ] )
  , ( "a closure drops the parameter it owns when the closure ends"
    , program
        [ "fn make(name: Str) -> Res { Res{name: name} }"
        , "fn apply(f: fn(Res) -> Int) -> Int { f(make(\"arg\")) }"
        , "fn main() -> Int {"
        , "  let _ = apply(|r: Res| {"
        , "    let _ = print(\"in \" + r.name)"
        , "    0"
        , "  })"
        , "  let _ = print(\"after\")"
        , "  0"
        , "}"
        ]
    , lines' [ "in arg", "drop arg", "after" ] )
  , ( "a task awaited where it is made owns its async function's parameters and drops them when it ends, named or not"
    , program
        [ "async fn useIt(r: Res) -> Int {"
        , "  let _ = print(\"task \" + r.name)"
        , "  1"
        , "}"
        , "async fn ignore(r: Res) -> Int { 2 }"
        , "async fn main() -> Result[Int, Str] {"
        , "  let _ = print(\"made\")"
        , "  let a = useIt(Res{name: \"used\"}).await"
        , "  let b = ignore(Res{name: \"ignored\"}).await"
        , "  let lifted = async fn(r: Res) -> Int {"
        , "    let _ = print(\"lambda \" + r.name)"
        , "    3"
        , "  }"
        , "  let c = lifted(Res{name: \"lam\"}).await"
        , "  let _ = print(\"sum \" + display(a + b + c))"
        , "  Ok(0)"
        , "}"
        ]
    , lines'
        [ "made", "task used", "drop used", "drop ignored", "lambda lam", "drop lam", "sum 6" ] )
  , ( "an awaited result that needs drop belongs to the scope that awaited it"
    , program
        [ "async fn mk() -> Res { Res{name: \"awaited\"} }"
        , "async fn main() -> Result[Int, Str] {"
        , "  let a = mk().await"
        , "  let _ = print(\"after\")"
        , "  Ok(0)"
        , "}"
        ]
    , lines' [ "after", "drop awaited" ] )
  , ( "variants without a payload build values of sums that need drop, bare and qualified"
    , program
        [ "type Slot = | Empty | Full(Res)"
        , "type Mode = | On | Off"
        , "impl Drop for Mode {"
        , "  fn drop(self: &mut Self) -> () {"
        , "    let _ = print(\"drop mode\")"
        , "  }"
        , "}"
        , "fn main() -> Int {"
        , "  let s = Empty"
        , "  let f = Full(Res{name: \"full\"})"
        , "  let m = Mode.On"
        , "  let o = Off"
        , "  let _ = print(\"built\")"
        , "  0"
        , "}"
        ]
    , lines' [ "built", "drop mode", "drop mode", "drop full" ] )
  , ( "direct and stored calls transfer every owned argument beyond thirty-two"
    , program
        [ "fn acceptAll(" <> Text.intercalate ", " (map resourceParameter [0 .. 39]) <> ") -> Int { 0 }"
        , "fn main() -> Int {"
        , "  let direct = acceptAll(" <> resourceArguments "direct" 40 <> ")"
        , "  let selected = acceptAll"
        , "  let indirect = selected(" <> resourceArguments "indirect" 40 <> ")"
        , "  let _ = print(\"done\")"
        , "  0"
        , "}"
        ]
    , lines' (reverseResourceDrops "direct" 40 <> reverseResourceDrops "indirect" 40 <> ["done"]) )
  , ( "an early exit in a later operand drops earlier owned operands in LIFO order"
    , program
        [ "type PairRec = { first: Res, second: Res }"
        , "type PairSum = Pair(Res, Res) | Empty"
        , "fn takeTwo(a: Res, b: Res) -> Int { 0 }"
        , "fn failRec() -> Result[PairRec, Str] {"
        , "  let bad: Result[Res, Str] = Err(\"rec\")"
        , "  Ok(PairRec{first: Res{name: \"rec1\"}, second: bad ?})"
        , "}"
        , "fn failTuple() -> Result[(Res, Res), Str] {"
        , "  let bad: Result[Res, Str] = Err(\"tup\")"
        , "  Ok((Res{name: \"tup1\"}, bad ?))"
        , "}"
        , "fn failSum() -> Result[PairSum, Str] {"
        , "  let bad: Result[Res, Str] = Err(\"sum\")"
        , "  Ok(Pair(Res{name: \"sum1\"}, bad ?))"
        , "}"
        , "fn failCall() -> Result[Int, Str] {"
        , "  let bad: Result[Res, Str] = Err(\"call\")"
        , "  Ok(takeTwo(Res{name: \"call1\"}, bad ?))"
        , "}"
        , "fn failQualified() -> Result[PairSum, Str] {"
        , "  let bad: Result[Res, Str] = Err(\"qual\")"
        , "  Ok(PairSum.Pair(Res{name: \"qual1\"}, bad ?))"
        , "}"
        , "fn main() -> Int {"
        , "  let _ = failRec()"
        , "  let _ = failTuple()"
        , "  let _ = failSum()"
        , "  let _ = failCall()"
        , "  let _ = failQualified()"
        , "  let _ = print(\"done\")"
        , "  0"
        , "}"
        ]
    , lines' ["drop rec1", "drop tup1", "drop sum1", "drop call1", "drop qual1", "done"] )
  , ( "unmatched refutable patterns drop owned payloads in if let, let else, and while let"
    , program
        [ "fn checkLetElse() -> Int {"
        , "  let value: Result[Int, Res] = Err(Res{name: \"letelse\"})"
        , "  let Ok(n) = value else {"
        , "    let _ = print(\"else\")"
        , "    return 0"
        , "  }"
        , "  n"
        , "}"
        , "fn main() -> Int {"
        , "  let opt: Option[Res] = Some(Res{name: \"iflet\"})"
        , "  if let None = opt {"
        , "    let _ = print(\"none\")"
        , "  } else {"
        , "    let _ = print(\"not none\")"
        , "  }"
        , "  let _ = checkLetElse()"
        , "  var count = 0"
        , "  while let Ok(n) = (if count == 0 {"
        , "    count = 1"
        , "    Ok(1)"
        , "  } else {"
        , "    Err(Res{name: \"whilelet\"})"
        , "  }) {"
        , "    let _ = print(display(n))"
        , "  }"
        , "  let _ = print(\"done\")"
        , "  0"
        , "}"
        ]
    , lines' ["drop iflet", "not none", "drop letelse", "else", "1", "drop whilelet", "done"] )
  , ( "default parameter expressions drop their owned locals and temporaries"
    , program
        [ "fn withDefault(x: Int = {"
        , "  let r = Res{name: \"def\"}"
        , "  7"
        , "}) -> Int { x }"
        , "fn main() -> Int {"
        , "  let _ = print(display(withDefault()))"
        , "  let _ = print(\"done\")"
        , "  0"
        , "}"
        ]
    , lines' ["drop def", "7", "done"] )
  ]

{-| Programs that stop: what each owns is dropped before the stop is reported,
    and both engines report it alike. -}
dropStopPrograms :: [(String, Text)]
dropStopPrograms =
  [ ( "a stop drops what every frame still owns, innermost first"
    , program
        [ "fn deeper(r: Res) -> Int {"
        , "  let inner = Res{name: \"inner\"}"
        , "  panic(\"stop \" + r.name)"
        , "}"
        , "fn main() -> Int {"
        , "  let a = Res{name: \"a\"}"
        , "  let b = Res{name: \"b\"}"
        , "  deeper(Res{name: \"param\"})"
        , "}"
        ] )
  , ( "a tuple stops after its first owned member was evaluated"
    , program
        [ "fn main() -> Int {"
        , "  let value: (Res, Res) = (Res{name: \"tuple\"}, panic(\"tuple stop\"))"
        , "  0"
        , "}"
        ] )
  , ( "a record stops after its first owned field was evaluated"
    , program
        [ "type Pair = { first: Res, second: Res }"
        , "fn main() -> Int {"
        , "  let value: Pair = Pair{first: Res{name: \"record\"}, second: panic(\"record stop\")}"
        , "  0"
        , "}"
        ] )
  , ( "a sum stops after its first owned payload was evaluated"
    , program
        [ "type Choice = | Pair(Res, Res) | Empty"
        , "fn main() -> Int {"
        , "  let value: Choice = Pair(Res{name: \"sum\"}, panic(\"sum stop\"))"
        , "  0"
        , "}"
        ] )
  , ( "a stored call stops while evaluating its later resource argument"
    , program
        [ "fn fail() -> Res { panic(\"later argument stop\") }"
        , "fn accept(first: Res, second: Res) -> Int { 0 }"
        , "fn main() -> Int {"
        , "  let selected = accept"
        , "  selected(Res{name: \"earlier\"}, fail())"
        , "}"
        ] )
  , ( "a depth refusal keeps the last moved resource available to unwind"
    , program
        [ "fn descend(value: Res, remaining: Int) -> Int {"
        , "  if remaining == 0 { 0 } else { descend(value, remaining - 1) }"
        , "}"
        , "fn main() -> Int { descend(Res{name: \"depth\"}, " <> Text.pack (show (callDepthLimit + 8)) <> ") }"
        ] )
  ]

resourceParameter :: Int -> Text
resourceParameter index = "r" <> Text.pack (show index) <> ": Res"

resourceArguments :: Text -> Int -> Text
resourceArguments label count = Text.intercalate ", "
  [ "Res{name: \"" <> label <> Text.pack (show index) <> "\"}"
  | index <- [0 .. count - 1] ]

reverseResourceDrops :: Text -> Int -> [Text]
reverseResourceDrops label count =
  [ "drop " <> label <> Text.pack (show index) | index <- reverse [0 .. count - 1] ]

{-| A module declaring the resource every program drops. -}
program :: [Text] -> Text
program body = Text.unlines
  ([ "module Main", ""
   , "type Res = { name: Str }"
   , "impl Drop for Res {"
   , "  fn drop(self: &mut Self) -> () {"
   , "    let _ = print(\"drop \" + self.name)"
   , "  }"
   , "}"
   ] <> body)

lines' :: [Text] -> Text
lines' = Text.unlines
