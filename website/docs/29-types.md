# Types from types

A template computes a new record, sum, or type from existing ones while the program compiles. Nothing runs at run time: by the time the program starts, every derived type is an ordinary type with fixed fields.

## Everyday shapes

`Std.Types` holds the projections most programs reach for. `Pick` keeps the named fields of a record, `Omit` drops them, `Merge` joins two records, and `Patch` drops the keys in its set, the fields an update cannot change, and makes the rest optional. `Std.Types.Record` adds `CreateDto`, which leaves out the fields a database or the server fills in.

A key set is written `#{a, b}`. It lists field names, not values, and a name that the record does not have is error E1071. Merging two records that share a field name is error E1070, and so is an `extends` clause that redeclares a field the base already has.

`type X extends Base = { ... }` declares a record that starts with every field of `Base` and adds the ones written after it.

A top-level `type X = Template[...]` declares `X` as a type of its own. It is not an alias, so `X{...}` builds it, and it has its own name in diagnostics. The example below uses each form:

```pudu
module TypeShapes

import Std.Io as Io
import Std.Types {Pick, Omit, Merge, Patch}
import Std.Types.Record {CreateDto}

type User = { id: Int, createdAt: Int, name: Str, email: Str, mut visits: Int }
type Audit = { by: Str, at: Int }

type Contact = Pick[User, #{name, email}]
type Listing = Omit[User, #{email}]
type AuditedContact = Merge[Contact, Audit]
type UserPatch = Patch[User, #{id, createdAt}]
type NewUser = CreateDto[User]

type Admin extends User = { level: Int }

fn rename(patch: UserPatch, current: Str) -> Str {
  match patch.name {
    case Some(name) => name
    case None => current
  }
}

fn main() -> Int {
  let contact = Contact{name: "Ada", email: "ada@example.com"}
  let audited = AuditedContact{name: contact.name, email: contact.email, by: "ops", at: 1}
  let fresh = NewUser{name: "Lin", email: "lin@example.com", visits: 0}
  let listing = Listing{id: 2, createdAt: 0, name: "Bo", visits: 1}
  let root = Admin{id: 1, createdAt: 0, name: "Root", email: "root@example.com", visits: 0, level: 9}
  let patch = UserPatch{name: Some("Grace"), email: None, visits: None}
  let _shown = Io.writeLine("{audited.name} audited by {audited.by}; renamed to {rename(patch, fresh.name)}")
  if root.level == 9 && listing.visits == 1 { 0 } else { 1 }
}
```

The example builds one value from each derived type, then reads a field from the patch and the admin record.

## Deep templates

Some templates walk a type all the way down. These are available without an import:

| Template | Result |
| --- | --- |
| `Partial` | every field optional |
| `DeepOptional` | every field optional at every depth |
| `DeepRequired` | the inverse of `DeepOptional` |
| `MakeOptional`, `MakeRequired` | change optionality for chosen fields |
| `OmitNever` | drop fields whose type is `Never` |
| `DeepOmit`, `DeepPick` | `Omit` and `Pick` applied at every depth |

`DeepOptional` wraps each field in `Option` once. A field that is already `Option[...]` is left as it is, so applying the template twice does not nest options. The walk also reaches records inside arrays. `DeepRequired` undoes the wrapping.

A record that contains itself stops the walk. In the example, `Menu` holds `items: Array[Menu]`; `MenuDraft` makes `items` optional and the record inside it still has the type `Menu`, because the walk does not descend into a reference it has already entered.

```pudu
module DeepShapes

import Std.Io as Io

type Address = { city: Str, zip: Option[Str] }
type Profile = { name: Str, addresses: Array[Address] }
type Draft = DeepOptional[Profile]
type Complete = DeepRequired[Draft]

type Menu = { title: Str, items: Array[Menu] }
type MenuDraft = DeepOptional[Menu]

fn cityCount(draft: Draft) -> Int {
  match draft.addresses {
    case Some(addresses) => addresses.length()
    case None => 0
  }
}

fn main() -> Int {
  let draft = Draft{name: Some("Ada"), addresses: None}
  let done = Complete{name: "Ada", addresses: []}
  let menu = MenuDraft{title: Some("Root"), items: Some([Menu{title: "Leaf", items: []}])}
  let _shown = Io.writeLine("{done.name} has {cityCount(draft)} drafted addresses")
  match menu.items {
    case Some(items) => if items.length() == 1 { 0 } else { 1 }
    case None => 1
  }
}
```

## Writing templates

A template takes type parameters and returns a type. The body is an expression over those parameters:

```text
template Name[T] { ... }
```

A bound limits what an argument may be. `T extends { field: Type }` rejects any argument that does not have that field, so the error is reported at the call rather than inside the template.

`T extends Pattern ? Then : Else` tests an argument against a pattern. `infer X` inside the pattern binds the part of the argument that matches, and `Then` can use `X`. `infer O extends Bound` binds `O` and also requires the binding to satisfy `Bound`.

`A & B` merges two record types into one.

A template that picks a declared record out with `infer` hands back that record itself. In the example, `OwnerOf` returns the `owner` field's type, which is `Author`, so `Writer` accepts an `Author` value.

A name used inside a template resolves where the template is declared, not where it is used.

```pudu
module OwnTemplates

import Std.Io as Io

template Element[T] { T extends Array[infer E] ? E : Never }
template OwnerOf[T extends { owner: infer O extends { id: Int } }] { O }
template Labelled[T extends { name: Str }] { T & { label: Str } }

type Author = { id: Int, name: Str }
type Article = { title: Str, owner: Author }

type Writer = OwnerOf[Article]
type Tag = Element[Array[Str]]
type LabelledAuthor = Labelled[Author]

fn main() -> Int {
  let writer: Writer = Author{id: 7, name: "Ada"}
  let tag: Tag = "draft"
  let labelled = LabelledAuthor{id: writer.id, name: writer.name, label: tag}
  let _shown = Io.writeLine("{labelled.name} ({labelled.label})")
  if labelled.id == 7 { 0 } else { 1 }
}
```

## The Std.Types modules

`Std.Types` is the everyday entry point. The modules below group the templates by what they work on:

| Module | For |
| --- | --- |
| [Std.Types](/module/Std.Types) | everyday facade: Pick, Omit, Merge, Merge3, Overwrite, Split, Patch, DeepPatch, OptionalKeys, and more |
| [Std.Types.Record](/module/Std.Types.Record) | record projections and data transfer shapes: CreateDto, UpdateDto, PublicView, FormErrors, and more |
| [Std.Types.Function](/module/Std.Types.Function) | function signatures: Parameters, Return, ReturnOk, ReturnErr, FirstArg, ToAsync, and more |
| [Std.Types.Tuple](/module/Std.Types.Tuple) | tuples: Head, Tail, Last, Zip, Concat, Reverse, Swap, and more |
| [Std.Types.Union](/module/Std.Types.Union) | sums: NonNullable, UnwrapOption, UnwrapResult, PickVariants, OmitVariants, PayloadOf, and more |
| [Std.Types.Logic](/module/Std.Types.Logic) | conditionals and shape tests: Identity, IfExtends, OwnerOf, SamePair, Envelope, and more |
| [Std.Types.Web](/module/Std.Types.Web) | web routes: RouteRequest, RouteResponse, PagedResponse, RouteHandler, WithAuthContext, and more |
| [Std.Types.Ui](/module/Std.Types.Ui) | interface state: ComponentProps, FormState, AsyncViewState, EventHandler, and more |

Every template is documented in the [API reference](/modules).
