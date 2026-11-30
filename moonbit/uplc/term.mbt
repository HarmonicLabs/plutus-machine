///|
pub struct UPLCVersion {
  major : Int
  minor : Int
  patch : Int
}

///|
pub fn UPLCVersion::new(major : Int, minor : Int, patch : Int) -> UPLCVersion {
  { major: major, minor: minor, patch: patch }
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
  { major: 1, minor: 0, patch: 0 }
}

///|
/// A UPLC term in the machine's own representation.
pub enum Term {
  Var(Int)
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
