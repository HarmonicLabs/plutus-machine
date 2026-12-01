///|
pub struct UPLCVersion {
  major : Int32
  minor : Int32
  patch : Int32
}

///|
pub fn UPLCVersion::new(
  major : Int32,
  minor : Int32,
  patch : Int32,
) -> UPLCVersion {
  { major, minor, patch, }
}

///|
pub fn UPLCVersion::to_string(self : UPLCVersion) -> String {
  "\{self.major}.\{self.minor}.\{self.patch}"
}

///|
pub fn UPLCVersion::is_v3_friendly(self : UPLCVersion) -> Bool {
  self.major > 1 || (self.major == 1 && self.minor >= 1)
}

///|
pub fn default_uplc_version() -> UPLCVersion {
  { major: 1, minor: 0, patch: 0, }
}

///|
/// A UPLC term in the machine's own representation.
pub enum Term {
  Var(Int32)
  Const(Constant)
  Lambda(Term)
  Apply(Term, Term)
  Delay(Term)
  Force(Term)
  Builtin(BuiltinTag)
  Constr(BigInt, Array[Term])
  Case(Term, Array[Term])
  Error
}

///|
pub fn term_var(dbn : Int32) -> Term {
  Var(dbn)
}

///|
pub fn term_const(c : Constant) -> Term {
  Const(c)
}

///|
pub fn term_lambda(body : Term) -> Term {
  Lambda(body)
}

///|
pub fn term_apply(func : Term, arg : Term) -> Term {
  Apply(func, arg)
}

///|
pub fn term_delay(term : Term) -> Term {
  Delay(term)
}

///|
pub fn term_force(term : Term) -> Term {
  Force(term)
}

///|
pub fn term_builtin(tag : BuiltinTag) -> Term {
  Builtin(tag)
}

///|
pub fn term_constr(index : BigInt, fields : Array[Term]) -> Term {
  Constr(index, fields)
}

///|
pub fn term_case(scrutinee : Term, continuations : Array[Term]) -> Term {
  Case(scrutinee, continuations)
}

///|
pub fn term_error() -> Term {
  Error
}
