///|
/// Continuation frames, one variant per `MachineContext` in the TypeScript machine.
pub enum Context {
  NoFrame
  FrameAwaitArg(Value, Context)
  FrameAwaitFunTerm(@uplc.Term, Env, Context)
  FrameAwaitFunValue(Value, Context)
  FrameForce(Context)
  FrameConstr(BigInt, Array[@uplc.Term], Array[Value], Env, Context)
  FrameCases(Env, Array[@uplc.Term], Context)
}

///|
/// Push constructor fields as function-value frames, innermost first, so a
/// `case` branch sees them as arguments.
pub fn transfer_arg_stack(fields : Array[Value], ctx : Context) -> Context {
  let mut c = ctx
  let mut i = fields.length() - 1
  while i >= 0 {
    c = FrameAwaitFunValue(fields[i], c)
    i = i - 1
  }
  c
}

