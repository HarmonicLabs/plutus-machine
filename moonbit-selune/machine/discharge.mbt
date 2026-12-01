///|
/// Turn a machine value back into a term, substituting captured environments.
/// This is the reference machine's `discharge`; it makes results comparable.
pub fn discharge_value(value : Value) -> @uplc.Term {
  match value {
    Value::Const(c) => @uplc.term_const(c)
    Value::Error(_) => @uplc.term_error()
    Value::Lambda(body, env) => {
      @uplc.term_lambda(discharge_term(body, env, 1))
    }
    Value::Delay(term, env) => {
      @uplc.term_delay(discharge_term(term, env, 0))
    }
    Value::Constr(index, values) => {
      @uplc.term_constr(index, discharge_values(values))
    }
    Value::PartialBuiltin(tag, args, forces) => {
      let mut term : @uplc.Term = @uplc.term_builtin(tag)
      for _ in 0..<forces {
        term = @uplc.term_force(term)
      }
      for arg in args {
        term = @uplc.term_apply(term, discharge_value(arg))
      }
      term
    }
  }
}

///|
fn discharge_values(values : Array[Value]) -> Array[@uplc.Term] {
  let out : Array[@uplc.Term] = []
  for value in values {
    out.push(discharge_value(value))
  }
  out
}

///|
fn discharge_term(term : @uplc.Term, env : Env, depth : Int) -> @uplc.Term {
  match term {
    @uplc.Term::Var(dbn) => {
      if dbn < depth {
        term
      } else {
        match lookup_env(env, dbn - depth) {
          Some(value) => discharge_value(value)
          None => term
        }
      }
    }
    @uplc.Term::Delay(delayed) => {
      @uplc.term_delay(discharge_term(delayed, env, depth))
    }
    @uplc.Term::Lambda(body) => {
      @uplc.term_lambda(discharge_term(body, env, depth + 1))
    }
    @uplc.Term::Apply(func, arg) => {
      @uplc.term_apply(
        discharge_term(func, env, depth),
        discharge_term(arg, env, depth),
      )
    }
    @uplc.Term::Force(forced) => {
      @uplc.term_force(discharge_term(forced, env, depth))
    }
    @uplc.Term::Constr(index, fields) => {
      let out : Array[@uplc.Term] = []
      for field in fields {
        out.push(discharge_term(field, env, depth))
      }
      @uplc.term_constr(index, out)
    }
    @uplc.Term::Case(scrutinee, continuations) => {
      let out : Array[@uplc.Term] = []
      for continuation in continuations {
        out.push(discharge_term(continuation, env, depth))
      }
      @uplc.term_case(
        discharge_term(scrutinee, env, depth),
        out,
      )
    }
    _ => term
  }
}

