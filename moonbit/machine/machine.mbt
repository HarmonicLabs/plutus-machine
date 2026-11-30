///|
pub fn eval(term : @uplc.Term) -> Value {
  let mut state : State = State::Compute(Context::NoFrame, Env::Nil, term)
  while true {
    match state {
      State::Compute(ctx, env, t) => state = compute(ctx, env, t)
      State::Return(ctx, value) => {
        match value {
          Value::Error(_) => return value
          _ => state = return_compute(ctx, value)
        }
      }
      State::Done(value) => return value
    }
  }
  Value::Error(@core.cek_other("machine: unreachable"))
}

///|
fn compute(ctx : Context, env : Env, term : @uplc.Term) -> State {
  match term {
    @uplc.Term::Var(dbn) => {
      match lookup_env(env, dbn) {
        Some(value) => State::Return(ctx, value)
        None => State::Done(Value::Error(@core.cek_unbound_variable()))
      }
    }
    @uplc.Term::Const(c) => State::Return(ctx, Value::Const(c))
    @uplc.Term::Lambda(body) => State::Return(ctx, Value::Lambda(body, env))
    @uplc.Term::Delay(delayed) => State::Return(ctx, Value::Delay(delayed, env))
    @uplc.Term::Force(forced) => {
      State::Compute(Context::FrameForce(ctx), env, forced)
    }
    @uplc.Term::Apply(func, arg) => {
      State::Compute(Context::FrameAwaitFunTerm(arg, env, ctx), env, func)
    }
    @uplc.Term::Builtin(tag) => {
      State::Return(ctx, Value::PartialBuiltin(tag, [], 0))
    }
    @uplc.Term::Constr(index, fields) => {
      if fields.length() == 0 {
        State::Return(ctx, Value::Constr(index, []))
      } else {
        let rest : Array[@uplc.Term] = fields[1:].to_owned()
        State::Compute(
          Context::FrameConstr(index, rest, [], env, ctx),
          env,
          fields[0],
        )
      }
    }
    @uplc.Term::Case(scrutinee, continuations) => {
      State::Compute(
        Context::FrameCases(env, continuations, ctx),
        env,
        scrutinee,
      )
    }
    @uplc.Term::Error => {
      State::Done(Value::Error(@core.cek_other("uplc error")))
    }
  }
}

///|
fn return_compute(ctx : Context, value : Value) -> State {
  match ctx {
    Context::NoFrame => State::Done(value)
    Context::FrameAwaitFunTerm(arg_term, env, parent) => {
      State::Compute(Context::FrameAwaitArg(value, parent), env, arg_term)
    }
    Context::FrameAwaitArg(arg_value, parent) => {
      apply_evaluate(parent, arg_value, value)
    }
    Context::FrameAwaitFunValue(arg_value, parent) => {
      apply_evaluate(parent, value, arg_value)
    }
    Context::FrameForce(parent) => force_evaluate(parent, value)
    Context::FrameConstr(index, branches, resolved, env, parent) => {
      resolved.push(value)
      if branches.length() == 0 {
        State::Return(parent, Value::Constr(index, resolved))
      } else {
        let next = branches[0]
        let rest : Array[@uplc.Term] = branches[1:].to_owned()
        State::Compute(
          Context::FrameConstr(index, rest, resolved, env, parent),
          env,
          next,
        )
      }
    }
    Context::FrameCases(env, branches, parent) => {
      let (index, fields) = match value {
        Value::Constr(index, fields) => (index, fields)
        Value::Const(c) => {
          try constant_to_untagged_constr(c, branches.length()) catch {
            e => return State::Done(Value::Error(e))
          } noraise {
            pair => pair
          }
        }
        Value::Error(e) => return State::Done(Value::Error(e))
        _ => {
          return State::Done(
            Value::Error(@core.cek_other("case: expected constr or constant")),
          )
        }
      }
      let index_num = index.to_int()
      if index_num < 0 || index_num >= branches.length() {
        return State::Done(
          Value::Error(@core.cek_other("case: constructor index out of range")),
        )
      }
      State::Compute(transfer_arg_stack(fields, parent), env, branches[index_num])
    }
  }
}

///|
fn apply_evaluate(ctx : Context, fun : Value, arg : Value) -> State {
  match fun {
    Value::Lambda(body, env) => {
      State::Compute(ctx, extend_env(env, arg), body)
    }
    Value::PartialBuiltin(tag, _, _) => {
      State::Done(
        Value::Error(
          @core.cek_unsupported_builtin(@uplc.builtin_tag_to_string(tag)),
        ),
      )
    }
    _ => {
      State::Done(Value::Error(@core.cek_other("apply: non-function value")))
    }
  }
}

///|
fn force_evaluate(ctx : Context, value : Value) -> State {
  match value {
    Value::Delay(term, env) => State::Compute(ctx, env, term)
    Value::PartialBuiltin(tag, _, _) => {
      State::Done(
        Value::Error(
          @core.cek_unsupported_builtin(@uplc.builtin_tag_to_string(tag)),
        ),
      )
    }
    _ => State::Done(Value::Error(@core.cek_other("force: non-delay value")))
  }
}
