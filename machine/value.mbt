///|
/// A persistent CEK environment: the newest binding is at the head.
pub enum Env {
  Nil
  Cons(Value, Env)
}

///|
pub enum Value {
  Const(@uplc.Constant)
  Lambda(@uplc.Term, Env)
  Delay(@uplc.Term, Env)
  Constr(BigInt, Array[Value])
  PartialBuiltin(@uplc.BuiltinTag, Array[Value], Int32)
  Error(@core.CekError)
}

///|
pub fn extend_env(env : Env, value : Value) -> Env {
  Cons(value, env)
}

///|
pub fn lookup_env(env : Env, dbn : Int32) -> Value? {
  let mut current = env
  let mut i = dbn
  while true {
    match current {
      Nil => return None
      Cons(value, next) => {
        if i == 0 {
          return Some(value)
        }
        i = i - 1
        current = next
      }
    }
  }
  return None
}
