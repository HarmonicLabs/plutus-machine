///|
/// Fatal CEK-machine outcomes. Builtins return these as values; host code must
/// convert them at the boundary and never let them escape as MoonBit exceptions.
pub suberror CekError {
  OutOfBudget
  UnboundVariable
  BadArgument(String)
  UnsupportedBuiltin(String)
  Other(String)
}

///|
pub fn cek_out_of_budget() -> CekError {
  OutOfBudget
}

///|
pub fn cek_unbound_variable() -> CekError {
  UnboundVariable
}

///|
pub fn cek_bad_argument(message : String) -> CekError {
  BadArgument(message)
}

///|
pub fn cek_unsupported_builtin(name : String) -> CekError {
  UnsupportedBuiltin(name)
}

///|
pub fn cek_other(message : String) -> CekError {
  Other(message)
}

// replay candidate b1d

