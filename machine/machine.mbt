///|
pub struct EvalResult {
  value : Value
  budget : @core.ExBudget
}

///|
pub fn EvalResult::value(self : EvalResult) -> Value {
  self.value
}

///|
pub fn EvalResult::budget(self : EvalResult) -> @core.ExBudget {
  self.budget
}

///|
fn term_tag(term : @uplc.Term) -> Int {
  match term {
    @uplc.Term::Var(_) => 0
    @uplc.Term::Delay(_) => 1
    @uplc.Term::Lambda(_) => 2
    @uplc.Term::Apply(_, _) => 3
    @uplc.Term::Const(_) => 4
    @uplc.Term::Force(_) => 5
    @uplc.Term::Error => 6
    @uplc.Term::Builtin(_) => 7
    @uplc.Term::Constr(_, _) => 8
    @uplc.Term::Case(_, _) => 9
  }
}

///|
fn spent_budget(
  counts : Array[Int],
  costs : @costs.MachineCosts,
  spent : @core.ExBudget,
) -> @core.ExBudget {
  let startup = costs.startup()
  let step_costs = costs.steps()
  let mut cpu = startup.cpu() + spent.cpu()
  let mut mem = startup.mem() + spent.mem()
  for i in 0..<counts.length() {
    let n = BigInt::from_int(counts[i])
    cpu = cpu + n * step_costs[i].cpu()
    mem = mem + n * step_costs[i].mem()
  }
  let max = @core.i64_max()
  @core.ExBudget::new(
    if cpu > max { max } else { cpu },
    if mem > max { max } else { mem },
  )
}

///|
pub fn eval(term : @uplc.Term) -> Value {
  eval_with_budget(term).value()
}

///|
pub fn eval_with_budget(term : @uplc.Term) -> EvalResult {
  let costs = @costs.default_machine_costs()
  let counts : Array[Int] = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
  let spent = @core.ExBudget::zero()
  let mut state : State = State::Compute(Context::NoFrame, Env::Nil, term)
  while true {
    match state {
      State::Compute(ctx, env, t) => {
        let tag = term_tag(t)
        counts[tag] = counts[tag] + 1
        state = compute(ctx, env, t)
      }
      State::Return(ctx, value) => {
        match value {
          Value::Error(_) => {
            return { value: value, budget: spent_budget(counts, costs, spent) }
          }
          _ => state = return_compute(ctx, value, spent)
        }
      }
      State::Done(value) => {
        return { value: value, budget: spent_budget(counts, costs, spent) }
      }
    }
  }
  {
    value: Value::Error(@core.cek_other("machine: unreachable")),
    budget: @core.ExBudget::zero(),
  }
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
fn return_compute(ctx : Context, value : Value, spent : @core.ExBudget) -> State {
  match ctx {
    Context::NoFrame => State::Done(value)
    Context::FrameAwaitFunTerm(arg_term, env, parent) => {
      State::Compute(Context::FrameAwaitArg(value, parent), env, arg_term)
    }
    Context::FrameAwaitArg(arg_value, parent) => {
      apply_evaluate(parent, arg_value, value, spent)
    }
    Context::FrameAwaitFunValue(arg_value, parent) => {
      apply_evaluate(parent, value, arg_value, spent)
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
fn apply_evaluate(ctx : Context, fun : Value, arg : Value, spent : @core.ExBudget) -> State {
  match fun {
    Value::Lambda(body, env) => {
      State::Compute(ctx, extend_env(env, arg), body)
    }
    Value::PartialBuiltin(tag, args, forces) => {
      let expected_forces = @uplc.builtin_tag_n_required_forces(tag)
      if forces < expected_forces {
        return State::Done(
          Value::Error(@core.cek_other("builtin: not enough forces")),
        )
      }
      let new_args : Array[Value] = args[:].to_owned()
      new_args.push(arg)
      if new_args.length() == @uplc.builtin_n_args(tag) {
        State::Return(ctx, eval_builtin(tag, new_args, spent))
      } else {
        State::Return(ctx, Value::PartialBuiltin(tag, new_args, forces))
      }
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
    Value::PartialBuiltin(tag, args, forces) => {
      let expected_forces = @uplc.builtin_tag_n_required_forces(tag)
      if forces >= expected_forces {
        State::Done(
          Value::Error(@core.cek_other("force: builtin already has all forces")),
        )
      } else {
        State::Return(ctx, Value::PartialBuiltin(tag, args, forces + 1))
      }
    }
    _ => State::Done(Value::Error(@core.cek_other("force: non-delay value")))
  }
}

