{-| @Test.Frontend.TemplateSpec — end-to-end compiler and LSP tests for
    `template`, `extends`, `infer`, `only`, `without`, `keyof`, comprehensions,
    and built-in type templates. -}
module Pudu.Frontend.TemplateSpec
  ( templateProperties
  ) where

import qualified Data.Map.Strict as Map
import Data.Text (Text)
import qualified Data.Text as Text
import qualified Data.Text.IO as TextIO
import Pudu.Compiler (CompileResult (..), runCompile)
import Pudu.Compiler.Program (ProgramResult (..), compileProgramSourceOver)
import Pudu.Diagnostic (diagnosticCode, diagnosticCodeText)
import Pudu.Lsp.Analysis (analyse)
import Pudu.Lsp.Completion (completionAt)
import Pudu.Lsp.Documents (Analysis (..), Documents, emptyDocuments, rememberAnalysis)
import Pudu.Lsp.Hover (hoverAt)
import Pudu.Lsp.Json (Json (..), lookupField)
import Pudu.Lsp.SemanticTokens (semanticTokensFull)
import Pudu.Source (SourceName (SourceName), newSource)
import Test.QuickCheck (Property, conjoin, counterexample, once, (===))

templateProperties :: [(String, IO Property)]
templateProperties =
  [ ("record extends flattens multi-level chains and rejects collisions", testRecordExtends)
  , ("only and without project records and reject typo keys", testOnlyWithout)
  , ("built-in Partial DeepOptional DeepRequired MakeOptional MakeRequired OmitNever DeepOmit DeepPick ReturnType Params", testBuiltinTemplates)
  , ("user templates with extends infer comprehensions and composition", testUserTemplates)
  , ("algebra invariants: idempotent sum Partial, recursive DeepOptional, mut invariance, constrained and repeated infer", testAlgebraInvariants)
  , ("versatile extends on fn/type generics, defaults, generalized infer, Readonly/Mutable/FieldOf/Merge/typeof", testVersatileExtendsAndQuickRef)
  , ("Std.Types standard library modules import and expand across modules", testStdTypesLibrary)
  , ("imported template results defer to the import layer and compose with &, local templates, and extends fns", testImportLayerDeferral)
  , ("Std.Types.Ui and Std.Types.Web expand component, form, HTML, and route types", testStdTypesUiAndWeb)
  , ("LSP supports semantic tokens, completions, hover, and diagnostics for template and extends", testLspSupport)
  , ("LSP hover stress test over all StdTypesAll.pudu types never leaks __PuduTemplate_", testLspHoverStressAllStdTypes)
  ]

compileCodes :: [Text] -> IO [Text]
compileCodes ls = do
  src <- newSource (SourceName "template-spec.pudu") (Text.unlines ls)
  res <- runCompile src
  pure (map (diagnosticCodeText . diagnosticCode) (compileDiagnostics res))

testRecordExtends :: IO Property
testRecordExtends = do
  okCodes <- compileCodes
    [ "module M"
    , "type Entity = { id: Int, createdAt: Int }"
    , "type User extends Entity = { mut name: Str, email: Str }"
    , "type Admin extends User = { level: Int, auditTag: Str }"
    , "export fn run() -> Int {"
    , "  let u = User{ id: 1, createdAt: 100, name: \"Alice\", email: \"a@b.c\" }"
    , "  let a = Admin{ id: 2, createdAt: 200, name: \"Bob\", email: \"b@b.c\", level: 9, auditTag: \"root\" }"
    , "  u.id + u.createdAt + a.id + a.level"
    , "}"
    ]
  collisionCodes <- compileCodes
    [ "module M"
    , "type Entity = { id: Int }"
    , "type Bad extends Entity = { id: Str }"
    ]
  nonRecordCodes <- compileCodes
    [ "module M"
    , "type Bad extends Int = { x: Int }"
    ]
  pure $ conjoin
    [ counterexample "multi-level record extends compiles clean" (okCodes === [])
    , counterexample "colliding field is E1070" (collisionCodes === ["E1070"])
    , counterexample "non-record base is E1070" (nonRecordCodes === ["E1070"])
    ]

testOnlyWithout :: IO Property
testOnlyWithout = do
  okCodes <- compileCodes
    [ "module M"
    , "type User = { id: Int, name: Str, password: Str, token: Str }"
    , "type PublicUser = User without { password, token }"
    , "type UserSummary = User only { id, name }"
    , "type ExtendedPublic extends PublicUser = { role: Str }"
    , "export fn run() -> Str {"
    , "  let p = PublicUser{ id: 1, name: \"Alice\" }"
    , "  let s = UserSummary{ id: p.id, name: p.name }"
    , "  let e = ExtendedPublic{ id: s.id, name: s.name, role: \"admin\" }"
    , "  e.role"
    , "}"
    ]
  typoCodes <- compileCodes
    [ "module M"
    , "type User = { id: Int, password: Str }"
    , "type Bad = User without { pasword }"
    ]
  typoOnlyCodes <- compileCodes
    [ "module M"
    , "type User = { id: Int, password: Str }"
    , "type Bad = User only { nonexistent }"
    ]
  pure $ conjoin
    [ counterexample "only, without, and extends composition compile clean" (okCodes === [])
    , counterexample "unknown key in without is E1071" (typoCodes === ["E1071"])
    , counterexample "unknown key in only is E1071" (typoOnlyCodes === ["E1071"])
    ]

testBuiltinTemplates :: IO Property
testBuiltinTemplates = do
  okCodes <- compileCodes
    [ "module M"
    , "type Inner = { baz: Int, biz: Bool }"
    , "type Nested = { foo: Str, bar: Inner, dead: Never }"
    , "type LiveNested = OmitNever[Nested]"
    , "type OptNested = DeepOptional[LiveNested]"
    , "type ReqNested = DeepRequired[OptNested]"
    , "type OmittedNested = DeepOmit[LiveNested, #{foo}]"
    , "type PickedNested = DeepPick[LiveNested, #{foo}]"
    , "type OptFoo = MakeOptional[LiveNested, #{foo}]"
    , "type ReqFoo = MakeRequired[OptFoo, #{foo}]"
    , "type SyncRet = ReturnType[fn(Int, Bool) -> Str]"
    , "type AsyncRet = ReturnType[async fn(Int) -> Str]"
    , "type UnsafeRet = ReturnType[unsafe(raw) fn(Int) -> Int]"
    , "type DivRet = ReturnType[fn() -> Never]"
    , "type FetchArgs = Params[fn(Int, Bool) -> Str]"
    , "export fn run() -> Int {"
    , "  let live = LiveNested{ foo: \"hi\", bar: Inner{ baz: 10, biz: true } }"
    , "  let om = OmittedNested{ bar: Inner{ baz: 20, biz: false } }"
    , "  let pk = PickedNested{ foo: \"only\" }"
    , "  let ofoo = OptFoo{ foo: None, bar: Inner{ baz: 3, biz: true } }"
    , "  let rfoo = ReqFoo{ foo: \"ok\", bar: ofoo.bar }"
    , "  let s: SyncRet = pk.foo"
    , "  let args: FetchArgs = (7, true)"
    , "  live.bar.baz + om.bar.baz + rfoo.bar.baz + args[0]"
    , "}"
    ]
  badRet <- compileCodes
    [ "module M"
    , "type Bad = ReturnType[Int]"
    ]
  badMakeKey <- compileCodes
    [ "module M"
    , "type User = { id: Int }"
    , "type Bad = MakeOptional[User, #{typo}]"
    ]
  pure $ conjoin
    [ counterexample "all dev.to built-in templates compile clean" (okCodes === [])
    , counterexample "ReturnType on non-function is E1073" (badRet === ["E1073"])
    , counterexample "MakeOptional typo key is E1071" (badMakeKey === ["E1071"])
    ]

testUserTemplates :: IO Property
testUserTemplates = do
  okCodes <- compileCodes
    [ "module M"
    , "template PatchOf[T extends { id: Int }] {"
    , "  DeepOptional[OmitNever[T without { id }]]"
    , "}"
    , "template PublicView[T extends { id: Int, name: Str }, K] {"
    , "  T without K"
    , "}"
    , "template Unwrap[T] {"
    , "  T extends Option[infer U] ? U : T"
    , "}"
    , "template CustomRet[F extends fn(.._) -> infer R] {"
    , "  R"
    , "}"
    , "template FormErrors[T] {"
    , "  { for K in keyof T => K: Option[Str] }"
    , "}"
    , "type User = { id: Int, name: Str, password: Str, ghost: Never }"
    , "type UserPatch = PatchOf[User]"
    , "type PublicUser = PublicView[User without { ghost }, #{password}]"
    , "type UserErrors = FormErrors[PublicUser]"
    , "type UnwrappedOpt = Unwrap[Option[Int]]"
    , "type UnwrappedInt = Unwrap[Int]"
    , "type Out = CustomRet[fn(Int) -> Str]"
    , "export fn run() -> Int {"
    , "  let p = UserPatch{ name: Some(\"Chris\"), password: None }"
    , "  let pub = PublicUser{ id: 7, name: \"Chris\" }"
    , "  let err = UserErrors{ id: None, name: Some(\"required\") }"
    , "  let a: UnwrappedOpt = 1"
    , "  let b: UnwrappedInt = 2"
    , "  let s: Out = \"ok\""
    , "  pub.id + a + b"
    , "}"
    ]
  badBound <- compileCodes
    [ "module M"
    , "template PatchOf[T extends { id: Int }] {"
    , "  DeepOptional[T without { id }]"
    , "}"
    , "type NoId = { name: Str }"
    , "type Bad = PatchOf[NoId]"
    ]
  pure $ conjoin
    [ counterexample "composed user templates with extends, infer, and comprehensions compile clean" (okCodes === [])
    , counterexample "violated template extends bound is E1072" (badBound === ["E1072"])
    ]

testAlgebraInvariants :: IO Property
testAlgebraInvariants = do
  okCodes <- compileCodes
    [ "module M"
    , "// 1. Idempotent Partial on custom sum types (no Option[Option[Int]])"
    , "type Shape = Circle { radius: Int } | Rect { w: Int, h: Option[Int] }"
    , "type PartialShape = Partial[Shape]"
    , "type DoublePartialShape = Partial[PartialShape]"
    , "// 2. Cycle-safe recursive DeepOptional"
    , "type Menu = { title: Str, kids: Array[Menu] }"
    , "type OptMenu = DeepOptional[Menu]"
    , "// 3. Constrained infer + repeated infer consistency"
    , "template OwnerOf[T extends { owner: infer O extends { id: Int } }] { O }"
    , "template SamePair[T] { T extends { a: infer X, b: infer X } ? X : Never }"
    , "type Author = { id: Int, name: Str }"
    , "type Article = { title: Str, owner: Author }"
    , "type ExtractedOwner = OwnerOf[Article]"
    , "type IntPairVal = SamePair[{ a: Int, b: Int }]"
    , "type MixedPairVal = SamePair[{ a: Int, b: Str }]"
    , "// 4. Mutability invariance: mut bound matches mut field; immutable bound matches both"
    , "template MutCounter[T extends { mut count: Int }] { T }"
    , "template ReadCounter[T extends { count: Int }] { T }"
    , "type LiveCounter = { mut count: Int, label: Str }"
    , "type MutOk = MutCounter[LiveCounter]"
    , "type ReadOk = ReadCounter[LiveCounter]"
    , "export fn run() -> Int {"
    , "  let s1 = PartialShape.Rect{ w: Some(3), h: Some(4) }"
    , "  let s2 = DoublePartialShape.Circle{ radius: Some(5) }"
    , "  let m = OptMenu{ title: Some(\"Root\"), kids: None }"
    , "  let o: ExtractedOwner = Author{ id: 9, name: \"Ada\" }"
    , "  let p: IntPairVal = 11"
    , "  let mc = MutOk{ count: 1, label: \"m\" }"
    , "  let rc = ReadOk{ count: 2, label: \"r\" }"
    , "  o.id + p + mc.count + rc.count"
    , "}"
    ]
  badMutCodes <- compileCodes
    [ "module M"
    , "template MutCounter[T extends { mut count: Int }] { T }"
    , "type FrozenCounter = { count: Int }"
    , "type Bad = MutCounter[FrozenCounter]"
    ]
  badConstrainedInfer <- compileCodes
    [ "module M"
    , "template OwnerOf[T extends { owner: infer O extends { id: Int } }] { O }"
    , "type Tag = { label: Str }"
    , "type BadArticle = { title: Str, owner: Tag }"
    , "type Bad = OwnerOf[BadArticle]"
    ]
  pure $ conjoin
    [ counterexample "algebra invariants compile clean" (okCodes === [])
    , counterexample "mut bound rejects immutable field with E1072" (badMutCodes === ["E1072"])
    , counterexample "constrained infer rejects owner lacking id with E1072" (badConstrainedInfer === ["E1072"])
    ]

testVersatileExtendsAndQuickRef :: IO Property
testVersatileExtendsAndQuickRef = do
  okCodes <- compileCodes
    [ "module M"
    , "type Entity = { id: Int }"
    , "type Author = { id: Int, name: Str }"
    , "type Article = { title: Str, owner: Author }"
    , "type Meta = { tag: Str }"
    , "// 1. Generic function with structural extends"
    , "fn getId[T extends { id: Int }](x: T) -> Int { x.id }"
    , "// 2. Multi-parameter subtype extends (B extends A)"
    , "fn keepSub[A, B extends A](b: B) -> B { b }"
    , "// 3. Telescopic extends (B extends { owner: A })"
    , "fn getOwner[A, B extends { owner: A }](b: B) -> A { b.owner }"
    , "// 4. Generic type with extends bound"
    , "type IdBox[T extends { id: Int }] = { item: T }"
    , "type AuthorBox = IdBox[Author]"
    , "// 5. Default template parameter [T, E = Str]"
    , "template Envelope[T, E = Str] { { ok: T, err: E } }"
    , "type DefaultEnv = Envelope[Int]"
    , "type CustomEnv = Envelope[Int, Bool]"
    , "// 6. Generalized infer on arbitrary generics (Result) and tuples"
    , "template OkOf[T] { T extends Result[infer O, _] ? O : Never }"
    , "template FstOf[T] { T extends (infer A, _) ? A : Never }"
    , "type OkInt = OkOf[Result[Int, Str]]"
    , "type FstStr = FstOf[(Str, Int)]"
    , "// 7. Readonly, Mutable, FieldOf, A & B intersection, typeof"
    , "type MutableAuthor = Mutable[Author]"
    , "type FrozenAuthor = Readonly[MutableAuthor]"
    , "type AuthorName = FieldOf[Author, #{name}]"
    , "type TaggedAuthor = Author & Meta"
    , "fn greet(n: Int) -> Str { \"hi\" }"
    , "type GreetRet = ReturnType[typeof greet]"
    , "export fn run() -> Int {"
    , "  let a = Author{ id: 7, name: \"Ada\" }"
    , "  let art = Article{ title: \"Spec\", owner: a }"
    , "  let id1 = getId[Author](a)"
    , "  let sub = keepSub[Entity, Author](a)"
    , "  let own = getOwner[Author, Article](art)"
    , "  let bx = AuthorBox{ item: a }"
    , "  let e1 = DefaultEnv{ ok: 1, err: \"none\" }"
    , "  let e2 = CustomEnv{ ok: 2, err: true }"
    , "  let okv: OkInt = 3"
    , "  let fst: FstStr = \"ok\""
    , "  let nm: AuthorName = a.name"
    , "  let ta = TaggedAuthor{ id: 1, name: \"Ada\", tag: \"v1\" }"
    , "  let gr: GreetRet = greet(1)"
    , "  id1 + sub.id + own.id + bx.item.id + e1.ok + e2.ok + okv + ta.id"
    , "}"
    ]
  badFnExt <- compileCodes
    [ "module M"
    , "fn getId[T extends { id: Int }](x: T) -> Int { x.id }"
    , "type NoId = { name: Str }"
    , "export fn run() -> Int { getId[NoId](NoId{ name: \"x\" }) }"
    ]
  badTelescopic <- compileCodes
    [ "module M"
    , "type Author = { id: Int }"
    , "type Tag = { label: Str }"
    , "type BadArticle = { owner: Tag }"
    , "fn getOwner[A, B extends { owner: A }](b: B) -> A { b.owner }"
    , "export fn run() -> Author { getOwner[Author, BadArticle](BadArticle{ owner: Tag{ label: \"x\" } }) }"
    ]
  badMergeCollision <- compileCodes
    [ "module M"
    , "type A = { id: Int }"
    , "type B = { id: Str }"
    , "type Bad = A & B"
    ]
  pure $ conjoin
    [ counterexample "versatile fn/type extends, defaults, generalized infer, Readonly/Mutable/FieldOf/Merge/typeof compile clean" (okCodes === [])
    , counterexample "fn extends violation is E1072" (badFnExt === ["E1072"])
    , counterexample "telescopic fn extends violation is E1072" (badTelescopic === ["E1072"])
    , counterexample "record intersection collision is E1070" (badMergeCollision === ["E1070"])
    ]

testStdTypesLibrary :: IO Property
testStdTypesLibrary = do
  let body =
        Text.unlines
          [ "module StdTypesTest"
          , "import Std.Types { Pick, Omit, Overwrite, Split, SetOptional, SetRequired, ReadonlyDeep, WritableDeep, Reverse3, FnReturnOk, FnUnwrapAsync, Swap, NonNullable, IfExtends }"
          , "import Std.Types.Record as Rec"
          , "import Std.Types.Function { FirstArg, SecondArg }"
          , "import Std.Types.Tuple { RotateLeft3, Zip2, FlattenArray2, Reverse4, Tail3, Init3 }"
          , "import Std.Types.Union { UnwrapResult }"
          , "import Std.Types.Logic { OwnerOf, SamePair, Identity }"
          , "type Base = { id: Int, createdAt: Int }"
          , "type Extra = { mut name: Str, secret: Str, dead: Never }"
          , "type User = Rec.Compact[Rec.Merge[Base, Extra]]"
          , "type PublicUser = Omit[User, #{secret}]"
          , "type ShortUser = Pick[PublicUser, #{id, name}]"
          , "type ReplacedId = Overwrite[ShortUser, #{id}, { id: Str }]"
          , "type SplitUser = Split[ShortUser, #{id}]"
          , "type OptName = SetOptional[ShortUser, #{name}]"
          , "type ReqName = SetRequired[OptName, #{name}]"
          , "type FrozenDeep = ReadonlyDeep[ShortUser]"
          , "type MutDeep = WritableDeep[FrozenDeep]"
          , "type MutNameOnly = Rec.SetMutableFields[FrozenDeep, #{name}]"
          , "type RoNameOnly = Rec.SetReadonlyFields[MutDeep, #{name}]"
          , "type AuditedUser = Rec.Versioned[PublicUser]"
          , "type SoftUser = Rec.SoftDeletable[PublicUser]"
          , "fn load(uid: Int, flag: Bool) -> Result[Str, Int] { Ok(\"ok\") }"
          , "type LoadOk = FnReturnOk[typeof load]"
          , "type Arg1 = FirstArg[typeof load]"
          , "type Arg2 = SecondArg[typeof load]"
          , "type AsyncOut = FnUnwrapAsync[async fn(Int) -> Int]"
          , "type Swapped = Swap[(Int, Str)]"
          , "type Rev3 = Reverse3[(Int, Str, Bool)]"
          , "type Rev4 = Reverse4[(Int, Str, Bool, Int)]"
          , "type T3 = Tail3[(Int, Str, Bool)]"
          , "type I3 = Init3[(Int, Str, Bool)]"
          , "type Rotated = RotateLeft3[(Int, Str, Bool)]"
          , "type Zipped = Zip2[(Int, Str), (Bool, Int)]"
          , "type Flat2 = FlattenArray2[Array[Array[Array[Int]]]]"
          , "type Strict = NonNullable[Option[Str]]"
          , "type Fallback = UnwrapResult[Int, Str]"
          , "type CondOk = IfExtends[PublicUser, { id: Int }, Int, Str]"
          , "type Article = { title: Str, owner: PublicUser }"
          , "type ArtOwner = OwnerOf[Article]"
          , "type Same = SamePair[{ a: Int, b: Int }]"
          , "type SameId = Identity[Int]"
          , "export fn run() -> Int {"
          , "  let u = PublicUser{ id: 10, createdAt: 100, name: \"Ada\" }"
          , "  let rep = ReplacedId{ name: \"Ada\", id: \"usr_10\" }"
          , "  let aud = AuditedUser{ id: 10, createdAt: 100, name: \"Ada\", version: 2, updatedBy: \"sys\" }"
          , "  let r3: Rev3 = (true, \"a\", 1)"
          , "  let r4: Rev4 = (2, false, \"b\", 3)"
          , "  let t3: T3 = (\"c\", true)"
          , "  let i3: I3 = (4, \"d\")"
          , "  let a1: Arg1 = 1"
          , "  let a2: Arg2 = true"
          , "  let okv: LoadOk = \"ok\""
          , "  let ao: AsyncOut = 5"
          , "  let sw: Swapped = (\"hi\", 7)"
          , "  let rot: Rotated = (\"x\", true, 3)"
          , "  let zip: Zipped = ((1, true), (\"a\", 2))"
          , "  let f2: Flat2 = [1, 2]"
          , "  let st: Strict = rep.id"
          , "  let fb: Fallback = \"fb\""
          , "  let co: CondOk = 4"
          , "  let sm: Same = 6"
          , "  let si: SameId = 8"
          , "  u.id + aud.version + r3[2] + r4[0] + i3[0] + a1 + ao + sw[1] + rot[2] + co + sm + si"
          , "}"
          ]
  src <- newSource (SourceName "std-types-test.pudu") body
  prog <- compileProgramSourceOver Map.empty "." src
  let codes = map (diagnosticCodeText . diagnosticCode) (programDiagnostics prog)
  pure (counterexample "Std.Types.* imports expand and typecheck cleanly" (codes === []))

programCodes :: [Text] -> IO [Text]
programCodes ls = do
  src <- newSource (SourceName "import-layer-test.pudu") (Text.unlines ls)
  prog <- compileProgramSourceOver Map.empty "." src
  pure (map (diagnosticCodeText . diagnosticCode) (programDiagnostics prog))

testImportLayerDeferral :: IO Property
testImportLayerDeferral = do
  okCodes <- programCodes
    [ "module ImportLayerTest"
    , "import Std.Types { Pick, Omit, Identity }"
    , "import Std.Types.Record as Rec"
    , "type User = { id: Int, name: Str, password: Str }"
    , "type Seen = { seen: Int }"
    , "template Public[T] {"
    , "  T without { password }"
    , "}"
    , "type Profile = Pick[User, #{id, name}]"
    , "type Audited = Profile & Seen"
    , "type Direct = Identity[User] & Seen"
    , "type Qualified = Rec.Pick[User, #{id}] & Seen"
    , "type Layered = Public[Omit[User, #{name}]] & Seen"
    , "type Loose = Partial[Pick[User, #{id}]]"
    , "fn named[T extends { name: Str }](value: &T) -> Str {"
    , "  value.name"
    , "}"
    , "fn local() -> Str {"
    , "  named[User](&User{ id: 1, name: \"Ada\", password: \"x\" })"
    , "}"
    , "fn layered(p: Profile) -> Str {"
    , "  named[Profile](&p)"
    , "}"
    , "export fn run() -> Int {"
    , "  let a = Audited{ id: 1, name: \"Ada\", seen: 2 }"
    , "  let d = Direct{ id: 1, name: \"Ada\", password: \"x\", seen: 3 }"
    , "  let q = Qualified{ id: 1, seen: 4 }"
    , "  let l = Layered{ id: 1, seen: 5 }"
    , "  let o = Loose{ id: Some(1) }"
    , "  let n = layered(Profile{ id: 1, name: \"Ada\" }).length() + local().length()"
    , "  let oid = match o.id {"
    , "    case Some(v) => v"
    , "    case None => 0"
    , "  }"
    , "  a.seen + d.seen + q.seen + l.seen + n + oid"
    , "}"
    ]
  nonRecordCodes <- programCodes
    [ "module ImportLayerTest"
    , "import Std.Types { Pick }"
    , "type User = { id: Int, name: Str }"
    , "type Bad = Pick[User, #{id}] & Int"
    ]
  typoCodes <- programCodes
    [ "module ImportLayerTest"
    , "import Std.Types { Pick }"
    , "type User = { id: Int, name: Str }"
    , "type Bad = Pick[User, #{nmae}]"
    ]
  pure $ conjoin
    [ counterexample "imported template results compose with & and local templates" (okCodes === [])
    , counterexample "imported result merged with a non-record is one E1070" (nonRecordCodes === ["E1070"])
    , counterexample "unknown key through an imported template is one E1071" (typoCodes === ["E1071"])
    ]

testStdTypesUiAndWeb :: IO Property
testStdTypesUiAndWeb = do
  let body =
        Text.unlines
          [ "module StdTypesUiWebTest"
          , "import Std.Html as Html"
          , "import Std.Http as Http"
          , "import Std.Http.Server as Server"
          , "import Std.Http.Server.Guard as Guard"
          , "import Std.Http.Server.Route as Route"
          , "import Std.Http.Sse as Sse"
          , "import Std.Ui as Ui"
          , "import Std.Web.Style as Style"
          , "import Std.Types.Ui { ComponentState, ComponentEvent, ComponentViewFn, ComponentUpdateFn, ComponentProps, ComponentView, PropsWithChildren, PropsWithAttributes, PropsWithPath, PropsWithStyle, PolymorphicProps, EventHandler, EventPayload, ControlledValue, FormState, AsyncViewState, StatePatch, SelectorOutput }"
          , "import Std.Types.Web { WithHtmlAttributes, WithHtmlChildren, WithDestination, WithStyleDecls, WithStyleSheet, WithSelector, WithHeaders, HttpRequestPatch, HttpResponsePatch, TextResponse, BinaryResponse, CookiePatch, RouteRequest, RouteResponse, RouteHandler, AsyncRouteHandler, RouteMiddleware, RouteEntry, RouterTable, WithRouteContext, WithAuthContext, RouteRequestPatch, PagedResponse, CursorResponse, HandlerRequest, HandlerResponse, MiddlewareRequest, MiddlewareNext, ServerLimits, ServerLimitsPatch, ServerConfigPatch, ReadonlyServer, RunningStatus, SharingPatch, SseEventPatch, SerializedRecord, PublicPayload }"
          , "type ButtonBase = { label: Str, disabled: Bool, size: Str }"
          , "fn renderButton(props: ButtonBase) -> Html.Html { Html.text(props.label) }"
          , "type Counter = { state: Int, view: ComponentViewFn[Int], update: ComponentUpdateFn[Int, Str] }"
          , "type CounterState = ComponentState[Counter]"
          , "type CounterEv = ComponentEvent[Counter]"
          , "type ExtractedProps = ComponentProps[typeof renderButton]"
          , "type ExtractedView = ComponentView[typeof renderButton]"
          , "type CardProps = PropsWithChildren[PropsWithAttributes[{ title: Str }]]"
          , "type PathProps = PropsWithPath[PropsWithStyle[{ title: Str }]]"
          , "type PolyLink = PolymorphicProps[ButtonBase, { href: Html.Destination, size: Int }, #{size}]"
          , "type ClickEvent = { x: Int, y: Int }"
          , "type OnClick = EventHandler[ClickEvent]"
          , "type ClickData = EventPayload[OnClick]"
          , "type TextControl = ControlledValue[Str]"
          , "type LoginModel = { email: Str, remember: Bool }"
          , "type LoginForm = FormState[LoginModel]"
          , "type LoginQuery = SerializedRecord[LoginModel]"
          , "type User = { id: Int, name: Str, secret: Str }"
          , "type UserView = AsyncViewState[PublicPayload[User, #{secret}]]"
          , "type UserPatch = StatePatch[User]"
          , "type HtmlCard = WithHtmlAttributes[WithHtmlChildren[{ title: Str }]]"
          , "type HtmlLink = WithDestination[{ label: Str }]"
          , "type StyledBox = WithStyleDecls[WithStyleSheet[WithSelector[{ name: Str }]]]"
          , "type Headered = WithHeaders[{ body: Str }]"
          , "type UserReq = RouteRequest[{ id: Int }, { name: Str }]"
          , "type UserRes = RouteResponse[User]"
          , "type UserPage = PagedResponse[User]"
          , "type UserCursor = CursorResponse[User]"
          , "fn selectName(u: User) -> Str { u.name }"
          , "type SelectedName = SelectorOutput[typeof selectName]"
          , "async fn handleUser(req: UserReq) -> UserRes { UserRes{ status: Http.Status{ code: 200, reason: \"OK\" }, headers: [], data: None, error: None } }"
          , "type InReq = HandlerRequest[typeof handleUser]"
          , "type OutRes = HandlerResponse[typeof handleUser]"
          , "type RealReq = HandlerRequest[Route.Handler]"
          , "type RealRes = HandlerResponse[Route.Handler]"
          , "type RealMwReq = MiddlewareRequest[Route.Middleware]"
          , "type RealMwNext = MiddlewareNext[Route.Middleware]"
          , "type SrvLimits = ServerLimits[Server.Server]"
          , "type SrvLimitsP = ServerLimitsPatch[Server.Server]"
          , "type SrvCfgP = ServerConfigPatch[Server.Server]"
          , "type RoSrv = ReadonlyServer[Server.Server]"
          , "type RunPort = RunningStatus[Server.Running]"
          , "type CorsPatch = SharingPatch[Guard.Sharing]"
          , "type SsePatch = SseEventPatch[Sse.Event]"
          , "type ReqPatch = HttpRequestPatch[Http.Request]"
          , "type ResPatch = HttpResponsePatch[Http.Response]"
          , "type TxtRes = TextResponse"
          , "type BinRes = BinaryResponse"
          , "type CkPatch = CookiePatch[Http.SetCookie]"
          , "type CtxReq = WithRouteContext[{ traceId: Str }, Route.Request]"
          , "type AuthReq = WithAuthContext[Str, Route.Request]"
          , "type RtReqPatch = RouteRequestPatch[Route.Request]"
          , "export fn run() -> Int {"
          , "  let cs: CounterState = 1"
          , "  let b: ExtractedProps = ButtonBase{ label: \"Go\", disabled: false, size: \"md\" }"
          , "  let v: ExtractedView = renderButton(b)"
          , "  let dest = Html.Destination{ written: \"/docs\" }"
          , "  let pl = PolyLink{ label: \"Docs\", disabled: false, href: dest, size: 2 }"
          , "  let cd: ClickData = ClickEvent{ x: 1, y: 2 }"
          , "  let lq = LoginQuery{ email: \"a@b.c\", remember: \"true\" }"
          , "  let card = HtmlCard{ title: \"C\", children: [v], attributes: [(\"class\", \"card\")] }"
          , "  let lnk = HtmlLink{ label: \"Home\", href: dest }"
          , "  let sn: SelectedName = \"Ada\""
          , "  let lim = SrvLimits{ headLimit: 65536, bodyLimit: 1048576, readMillis: 5000, writeMillis: 5000, drainMillis: 3000, workers: 4, connections: 64, queueCapacity: 128 }"
          , "  let rp = RunPort{ port: 8080 }"
          , "  cs + pl.size + cd.x + cd.y + lim.workers + rp.port"
          , "}"
          ]
  src <- newSource (SourceName "std-types-ui-web-test.pudu") body
  prog <- compileProgramSourceOver Map.empty "." src
  let codes = map (diagnosticCodeText . diagnosticCode) (programDiagnostics prog)
  pure (counterexample "Std.Types.Ui and Std.Types.Web expand and typecheck cleanly" (codes === []))

testLspSupport :: IO Property
testLspSupport = do
  let uri = "file:///tmp/template-lsp.pudu"
      src =
        Text.unlines
          [ "module LspTemplate"
          , "template PatchOf[T extends { id: Int }] {"
          , "  DeepOptional[T without { id }]"
          , "}"
          , "template SwapPair[T] {"
          , "  T extends (infer A, infer B) ? (B, A) : Never"
          , "}"
          , "type User = { id: Int, name: Str }"
          , "type UserPatch = PatchOf[User]"
          , "type Swapped = SwapPair[(Int, Str)]"
          , "type UserOpt = Partial[User]"
          , "export fn main() -> Int {"
          , "  let p = UserPatch{ name: Some(\"ok\") }"
          , "  let s: Swapped = (\"hi\", 7)"
          , "  0"
          , "}"
          ]
  analysis <- analyse uri src
  let docs :: Documents
      docs = rememberAnalysis uri analysis emptyDocuments
      tokensJson = semanticTokensFull analysis
      hasTokenData = case lookupField "data" tokensJson of
        Just (JsonArray xs) -> not (null xs)
        _ -> False
      -- Hover over `DeepOptional`
      deepOptOffset = maybe 0 fst (findSubstring "DeepOptional" src)
      deepOptHover = hoverAt analysis deepOptOffset
      deepOptHasDoc = containsJsonText "DeepOptional" deepOptHover
      -- Hover over `Partial`
      partialOffset = maybe 0 fst (findSubstring "Partial" src)
      partialHover = hoverAt analysis partialOffset
      partialHasDoc = containsJsonText "Partial" partialHover
      -- Hover over `Swapped` at its use site `let s: Swapped = ...` shows inferred `(Str, Int)`
      swappedUseOffset = maybe 0 (\(_, e) -> e - 3) (findSubstring "let s: Swapped" src)
      swappedHover = hoverAt analysis swappedUseOffset
      swappedShowsInferred = containsJsonText "(Str, Int)" swappedHover
      -- Hover over `UserPatch` at its use site `UserPatch{` shows expanded `{ name: Option[Str] }`
      patchUseOffset = maybe 0 (\(_, e) -> e - 3) (findSubstring "let p = UserPatch" src)
      patchHover = hoverAt analysis patchUseOffset
      patchShowsExpanded = containsJsonText "Option[Str]" patchHover
      -- Completion at type position
      compParams =
        JsonObject
          [ ("textDocument", JsonObject [("uri", JsonText uri)])
          , ("position", JsonObject [("line", JsonNumber 10), ("character", JsonNumber 15)])
          ]
      compJson = completionAt docs compParams
      hasPartialComp = containsJsonText "Partial" compJson
      hasDeepOptComp = containsJsonText "DeepOptional" compJson
      hasDeepReadonlyComp = containsJsonText "DeepReadonly" compJson
      hasExtendsComp = containsJsonText "extends" compJson
  pure $ conjoin
    [ counterexample "LSP analysis produces zero diagnostics on valid template module" (null (analysisDiagnostics analysis) === True)
    , counterexample "LSP semanticTokensFull emits token data" (hasTokenData === True)
    , counterexample "LSP hover on DeepOptional returns docs" (deepOptHasDoc === True)
    , counterexample "LSP hover on Partial returns docs" (partialHasDoc === True)
    , counterexample ("LSP hover on Swapped shows inferred (Str, Int): " <> show swappedHover) (swappedShowsInferred === True)
    , counterexample ("LSP hover on UserPatch shows expanded Option[Str]: " <> show patchHover) (patchShowsExpanded === True)
    , counterexample "LSP completion offers Partial" (hasPartialComp === True)
    , counterexample "LSP completion offers DeepOptional" (hasDeepOptComp === True)
    , counterexample "LSP completion offers DeepReadonly" (hasDeepReadonlyComp === True)
    , counterexample "LSP completion offers extends" (hasExtendsComp === True)
    ]

findSubstring :: Text -> Text -> Maybe (Int, Int)
findSubstring needle haystack =
  let (before, rest) = Text.breakOn needle haystack
   in if Text.null rest
        then Nothing
        else Just (Text.length before, Text.length before + Text.length needle)

containsJsonText :: Text -> Json -> Bool
containsJsonText needle val = case val of
  JsonText t -> needle `Text.isInfixOf` t
  JsonArray xs -> any (containsJsonText needle) xs
  JsonObject kvs -> any (containsJsonText needle . snd) kvs
  _ -> False

{-| Deep LSP hover & completion stress test over the entire `StdTypesAll.pudu`
    fixture (150+ template-expanded types across all `Std.Types.*`, `Std.Ui`,
    `Std.Html`, `Std.Http`, `Std.Http.Server`, `Std.Http.Server.Route`,
    `Std.Http.Server.Guard`, and `Std.Http.Sse` modules).

    Verifies that:
    1. Every single `type <Name> = ...` produces a non-null hover.
    2. ZERO hovers anywhere in the file leak internal `__PuduTemplate_*` names.
    3. Hovering `Req` in `async fn routeHandler(req: Req) -> Res` unfolds
       inline anonymous records as `params: { id: Int }` and `body: { name: Str }`.
    4. Nested hoisted records (`SplitAcc`, `DeepOptNested`) unfold recursively.
    5. Cross-module `Route`/`Server` types (`SrvLim`, `RealHReq`, `RealHRes`,
       `RealMwReq`, `RealMwNext`, `CtxReq`) display their exact expanded shapes.
    6. Type completions never expose `__PuduTemplate_*` synthetic names. -}
testLspHoverStressAllStdTypes :: IO Property
testLspHoverStressAllStdTypes = do
  let filePath = "test-fixtures/stdlib/StdTypesAll.pudu"
      uri = "file:///test-fixtures/stdlib/StdTypesAll.pudu"
  src <- TextIO.readFile filePath
  analysis <- analyse uri src
  let docs = rememberAnalysis uri analysis emptyDocuments
      -- Collect every `type <Name> = ...` line offset in StdTypesAll.pudu
      allTypeOffsets = collectTypeDeclOffsets src
      allHovers = [(nm, hoverAt analysis off) | (nm, off) <- allTypeOffsets]
      nullHovers = [nm | (nm, JsonNull) <- allHovers]
      leakedHovers = [(nm, hv) | (nm, hv) <- allHovers, containsJsonText "__PuduTemplate_" hv]
      -- Exact user-reported case: hover `Req` in `async fn routeHandler(req: Req) -> Res`
      reqParamOff = maybe 0 (\(_, e) -> e - 2) (findSubstring "req: Req" src)
      reqHover = hoverAt analysis reqParamOff
      -- Nested hoisted records: SplitAcc and DeepOptNested
      splitHover = maybe JsonNull (hoverAt analysis) (lookup "SplitAcc" allTypeOffsets)
      deepOptHover = maybe JsonNull (hoverAt analysis) (lookup "DeepOptNested" allTypeOffsets)
      -- Cross-module Server & Route types
      srvLimHover = maybe JsonNull (hoverAt analysis) (lookup "SrvLim" allTypeOffsets)
      realHReqHover = maybe JsonNull (hoverAt analysis) (lookup "RealHReq" allTypeOffsets)
      realHResHover = maybe JsonNull (hoverAt analysis) (lookup "RealHRes" allTypeOffsets)
      realMwReqHover = maybe JsonNull (hoverAt analysis) (lookup "RealMwReq" allTypeOffsets)
      realMwNextHover = maybe JsonNull (hoverAt analysis) (lookup "RealMwNext" allTypeOffsets)
      ctxReqHover = maybe JsonNull (hoverAt analysis) (lookup "CtxReq" allTypeOffsets)
      -- Hovering imported templates at their use sites (`WebTypes.RouteRequest`, `Rec.Compact`, `Pick`)
      routeReqTmplOff = maybe 0 (\(_, e) -> e - 3) (findSubstring "WebTypes.RouteRequest" src)
      routeReqTmplHover = hoverAt analysis routeReqTmplOff
      compactTmplOff = maybe 0 (\(_, e) -> e - 3) (findSubstring "Rec.Compact" src)
      compactTmplHover = hoverAt analysis compactTmplOff
      pickTmplOff = maybe 0 (\(s, _) -> s + 1) (findSubstring "Pick[PublicAcc" src)
      pickTmplHover = hoverAt analysis pickTmplOff
      -- Phase 2 hovers: when-filtered comprehensions, SoA, effects, compile-time RouteParams & TypedRoute
      intsHover = maybe JsonNull (hoverAt analysis) (lookup "IntFieldsOnly" allTypeOffsets)
      mutOnlyHover = maybe JsonNull (hoverAt analysis) (lookup "MutOnly" allTypeOffsets)
      soaHover = maybe JsonNull (hoverAt analysis) (lookup "InnerSoA" allTypeOffsets)
      syncFnHover = maybe JsonNull (hoverAt analysis) (lookup "SyncRouteFn" allTypeOffsets)
      pureFnHover = maybe JsonNull (hoverAt analysis) (lookup "PureIoFn" allTypeOffsets)
      postParamsHover = maybe JsonNull (hoverAt analysis) (lookup "PostParams" allTypeOffsets)
      postRouteHover = maybe JsonNull (hoverAt analysis) (lookup "PostRoute" allTypeOffsets)
      -- Phases 3, 4, 5 hovers: key transforms, QueryParams, variadic tuples, sum algebra, Packed, Port refinement
      snakeHover = maybe JsonNull (hoverAt analysis) (lookup "SnakeBase" allTypeOffsets)
      queryHover = maybe JsonNull (hoverAt analysis) (lookup "PageQuery" allTypeOffsets)
      catTupHover = maybe JsonNull (hoverAt analysis) (lookup "CatTup" allTypeOffsets)
      circDataHover = maybe JsonNull (hoverAt analysis) (lookup "CircleData" allTypeOffsets)
      packedHover = maybe JsonNull (hoverAt analysis) (lookup "PackedRec" allTypeOffsets)
      -- Type completions must never expose internal `__PuduTemplate_*` names
      compParams =
        JsonObject
          [ ("textDocument", JsonObject [("uri", JsonText uri)])
          , ("position", JsonObject [("line", JsonNumber 25), ("character", JsonNumber 15)])
          ]
      compJson = completionAt docs compParams
      compLeaksSynthetic = containsJsonText "__PuduTemplate_" compJson
  pure $ once $ conjoin
    [ counterexample "StdTypesAll.pudu has zero LSP diagnostics" (null (analysisDiagnostics analysis) === True)
    , counterexample "StdTypesAll.pudu stress-tests > 100 type declarations" ((length allTypeOffsets > 100) === True)
    , counterexample ("no type hover is JsonNull; null: " <> show nullHovers) (nullHovers === [])
    , counterexample ("no type hover leaks __PuduTemplate_: " <> show (map fst leakedHovers)) (null leakedHovers === True)
    , counterexample ("hover Req names params by the declared ReqOnly: " <> show reqHover) (containsJsonText "params: ReqOnly" reqHover === True)
    , counterexample ("hover Req spells dependency names as modules: " <> show reqHover) (containsJsonText "__PuduDep_" reqHover === False)
    , counterexample ("hover Req unfolds body: { name: Str }: " <> show reqHover) (containsJsonText "body: { name: Str }" reqHover === True)
    , counterexample ("hover Req has zero __PuduTemplate_: " <> show reqHover) (containsJsonText "__PuduTemplate_" reqHover === False)
    , counterexample ("hover SplitAcc names kept by the declared ReqOnly: " <> show splitHover) (containsJsonText "kept: ReqOnly" splitHover === True)
    , counterexample ("hover DeepOptNested unfolds nested Option[{ ... }]: " <> show deepOptHover) (containsJsonText "code: Option[Int]" deepOptHover === True)
    , counterexample ("hover SrvLim shows headLimit: Int: " <> show srvLimHover) (containsJsonText "headLimit: Int" srvLimHover === True)
    , counterexample ("hover SrvLim strips router: " <> show srvLimHover) (containsJsonText "router:" srvLimHover === False)
    , counterexample ("hover RealHReq shows Route.Request: " <> show realHReqHover) (containsJsonText "Route.Request" realHReqHover === True)
    , counterexample ("hover RealHRes shows Http.Response: " <> show realHResHover) (containsJsonText "Http.Response" realHResHover === True)
    , counterexample ("hover RealMwReq shows Route.Request: " <> show realMwReqHover) (containsJsonText "Route.Request" realMwReqHover === True)
    , counterexample ("hover RealMwNext shows Route.Handler: " <> show realMwNextHover) (containsJsonText "Route.Handler" realMwNextHover === True)
    , counterexample ("hover CtxReq shows context: SessionCtx: " <> show ctxReqHover) (containsJsonText "context: SessionCtx" ctxReqHover === True)
    , counterexample ("hover WebTypes.RouteRequest shows template signature and Std.Types.Web: " <> show routeReqTmplHover)
        ((containsJsonText "template RouteRequest[" routeReqTmplHover && containsJsonText "Std.Types.Web" routeReqTmplHover) === True)
    , counterexample ("hover Rec.Compact shows template signature and Std.Types.Record: " <> show compactTmplHover)
        ((containsJsonText "template Compact[" compactTmplHover && containsJsonText "Std.Types.Record" compactTmplHover) === True)
    , counterexample ("hover Pick shows template signature and Std.Types: " <> show pickTmplHover)
        ((containsJsonText "template Pick[" pickTmplHover && containsJsonText "Std.Types" pickTmplHover) === True)
    , counterexample ("hover IntFieldsOnly keeps id/createdAt and drops email: " <> show intsHover)
        ((containsJsonText "id: Int" intsHover && not (containsJsonText "email:" intsHover)) === True)
    , counterexample ("hover MutOnly keeps mut name and drops id: " <> show mutOnlyHover)
        ((containsJsonText "mut name: Str" mutOnlyHover && not (containsJsonText "id:" mutOnlyHover)) === True)
    , counterexample ("hover InnerSoA maps fields to Array[...]: " <> show soaHover)
        ((containsJsonText "code: Array[Int]" soaHover && containsJsonText "active: Array[Bool]" soaHover) === True)
    , counterexample ("hover SyncRouteFn strips async: " <> show syncFnHover)
        ((containsJsonText "fn(Req) -> Res" syncFnHover && not (containsJsonText "async fn" syncFnHover)) === True)
    , counterexample ("hover PureIoFn strips unsafe(io): " <> show pureFnHover)
        ((containsJsonText "fn(Int) -> Str" pureFnHover && not (containsJsonText "unsafe" pureFnHover)) === True)
    , counterexample ("hover PostParams extracts userId/postId: " <> show postParamsHover)
        ((containsJsonText "userId: Str" postParamsHover && containsJsonText "postId: Str" postParamsHover) === True)
    , counterexample ("hover PostRoute names params and body by declared records and spells Std.Http: " <> show postRouteHover)
        ((containsJsonText "params: PostParams" postRouteHover && containsJsonText "body: DeepPickNested" postRouteHover && containsJsonText "method: Std.Http.Method" postRouteHover) === True)
    , counterexample ("hover SnakeBase shows created_at: Int: " <> show snakeHover)
        (containsJsonText "created_at: Int" snakeHover === True)
    , counterexample ("hover PageQuery shows page: Option[Str]: " <> show queryHover)
        ((containsJsonText "page: Option[Str]" queryHover && containsJsonText "sort: Option[Str]" queryHover) === True)
    , counterexample ("hover CatTup shows (Int, Str, Bool, Int): " <> show catTupHover)
        (containsJsonText "(Int, Str, Bool, Int)" catTupHover === True)
    , counterexample ("hover CircleData shows { r: Int }: " <> show circDataHover)
        (containsJsonText "r: Int" circDataHover === True)
    , counterexample ("hover PackedRec orders 8-byte fields before Bool: " <> show packedHover)
        (containsJsonText "id: Int, name: Str, flag1: Bool, flag2: Bool" packedHover === True)
    , counterexample "type completions never expose __PuduTemplate_*" (compLeaksSynthetic === False)
    ]

collectTypeDeclOffsets :: Text -> [(Text, Int)]
collectTypeDeclOffsets src = go 0 (Text.lines src)
 where
  go _ [] = []
  go off (ln : rest) =
    let nextOff = off + Text.length ln + 1
     in case Text.stripPrefix "type " ln of
          Just after ->
            let nm = Text.takeWhile (\c -> c /= ' ' && c /= '=' && c /= '[') after
             in if Text.null nm
                  then go nextOff rest
                  else (nm, off + 5) : go nextOff rest
          Nothing -> go nextOff rest
