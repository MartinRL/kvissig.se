/-!
# The model of an emlang document, as far as the C# surface needs it

Pass 1 of the compiler ends here: every `c:`/`e:`/`x:`/`v:`/`s:` step of the document as one
`Element`, its lane and bare name resolved, its prop annotations parsed into types, and the
occurrences of one element merged (`resolve`). This file ports `CodeGen/SpecModel.cs` minus
the YAML walk (`Read.lean`) and minus line tracking. It imports nothing: the proofs in
`Proofs.lean` are about these definitions.
-/

namespace EmEmit

inductive Kind where
  | command | event | exception | view | state
  deriving DecidableEq, Repr

/-- A prop's type: `Lot[]` is `⟨"Lot", true⟩`, rendered `IReadOnlyList<Lot>`. One level only, as in C#. -/
structure Ty where
  base : String
  isList : Bool
  deriving DecidableEq, Repr

/-- One prop: name PascalCased, annotation parsed. `isEnum` records an enum note `(a|b)`. -/
structure Field where
  name : String
  type : Ty
  isEnum : Bool
  deriving DecidableEq, Repr

/-- One element. `lane` is the text before the first slash ("" for bare names and for states). -/
structure Element where
  kind : Kind
  lane : String
  name : String
  props : List Field
  deriving Repr

/-- What makes two step occurrences the same element (the C# dictionary key). -/
abbrev Key := Kind × String × String

def Element.key (e : Element) : Key := (e.kind, e.lane, e.name)

/-! ## Names and annotations (C# `Lane`, `BareName`, `MapType`, `IsEnumNote`, `PascalCase`) -/

/-- The text before and after the first `c`, when there is one (`IndexOf` and `Substring`). -/
def splitFirst (c : Char) : List Char → Option (List Char × List Char)
  | [] => none
  | x :: xs => if x = c then some ([], xs) else (splitFirst c xs).map fun (a, b) => (x :: a, b)

def trim (cs : List Char) : List Char :=
  ((cs.dropWhile Char.isWhitespace).reverse.dropWhile Char.isWhitespace).reverse

/-- The prefix before the first slash; a state's swimlane carries no meaning. -/
def lane (kind : Kind) (raw : String) : String :=
  match kind, splitFirst '/' raw.toList with
  | .state, _ => ""
  | _, none => ""
  | _, some (before, _) => String.ofList (trim before)

/-- The name after the first slash, or the whole text. -/
def bareName (raw : String) : String :=
  match splitFirst '/' raw.toList with
  | some (_, after) => String.ofList (trim after)
  | none => String.ofList (trim raw.toList)

/-- A parenthesized note listing cases with `|` marks an enum type. -/
def isEnumNote (annotation : String) : Bool :=
  match splitFirst '(' annotation.toList with
  | some (_, after) => after.contains '|'
  | none => false

/-- `Direction (mer|mindre)` is `Direction`; `X[]` is a list of `X`. -/
def Ty.parse (annotation : String) : Ty :=
  let trimmed := trim annotation.toList
  let bare := match splitFirst '(' trimmed with
    | some (before, _) => trim before
    | none => trimmed
  match bare.reverse with
  | ']' :: '[' :: rest => ⟨String.ofList rest.reverse, true⟩
  | _ => ⟨String.ofList bare, false⟩

/-- Spec props are camelCase, C# positional parameters PascalCase. -/
def pascalCase (name : String) : String :=
  match name.toList with
  | [] => name
  | c :: cs => String.ofList (c.toUpper :: cs)

def Field.parse (name annotation : String) : Field :=
  { name := pascalCase name, type := Ty.parse annotation, isEnum := isEnumNote annotation }

/-! ## Merging occurrences (the C# `byKey` dictionary) -/

/-- The props-richest occurrence defines the surface; a tie keeps the earlier one. -/
def richer (seen next : Element) : Element :=
  if next.props.length > seen.props.length then next else seen

/-- One more occurrence: replace in place when the key is known, append when it is new. -/
def upsert : List Element → Element → List Element
  | [], e => [e]
  | x :: xs, e => if x.key = e.key then richer x e :: xs else x :: upsert xs e

/-- All step occurrences in document order, merged into the document's elements. -/
def resolve (raw : List Element) : List Element := raw.foldl upsert []

end EmEmit
