///|
test "parse integer constant" {
  let (version, term) = parse_uplc_text("(program 1.0.0 (con integer 42))")
  inspect(version.to_string(), content="1.0.0")
  match term {
    Term::Const(c) => {
      inspect(const_type_eq(c.ty, const_t_int()), content="true")
      match c.value {
        ConstValue::Int(n) => inspect(n, content="42")
        _ => fail("expected integer constant")
      }
    }
    _ => fail("expected constant term")
  }
}

///|
test "parse lambda and application" {
  let (_, term) = parse_uplc_text("(program 1.0.0 [(lam x x) (con integer 1)])")
  match term {
    Term::Apply(Term::Lambda(Term::Var(0)), _) => ()
    _ => fail("expected application of identity")
  }
}

///|
test "parse builtin and force" {
  let (_, term) = parse_uplc_text(
    "(program 1.0.0 (force (builtin ifThenElse)))",
  )
  match term {
    Term::Force(Term::Builtin(IfThenElse)) => ()
    _ => fail("expected forced ifThenElse builtin")
  }
}

///|
test "parse data constants" {
  let (_, term) = parse_uplc_text(
    "(program 1.0.0 (con data (Constr 1 [I 1, B #ABCDEF])))",
  )
  match term {
    Term::Const(c) =>
      match c.value {
        ConstValue::Data(@data.Data::Constr(index, fields)) => {
          inspect(index, content="1")
          inspect(fields.length(), content="2")
        }
        _ => fail("expected data constant")
      }
    _ => fail("expected constant term")
  }
}

///|
test "parse list and pair constants" {
  let (_, term) = parse_uplc_text(
    "(program 1.0.0 (con (pair integer bool) (12345, True)))",
  )
  match term {
    Term::Const(c) =>
      match c.value {
        ConstValue::Pair(ConstValue::Int(_), ConstValue::Bool(true)) => ()
        _ => fail("expected pair constant")
      }
    _ => fail("expected constant term")
  }
}

///|
test "parse value constant" {
  let (_, term) = parse_uplc_text(
    "(program 1.0.0 (con value [(#43, [(#54, 123)])]))",
  )
  match term {
    Term::Const(c) =>
      match c.value {
        ConstValue::Value(v) => inspect(v.length(), content="1")
        _ => fail("expected value constant")
      }
    _ => fail("expected constant term")
  }
}

///|
test "parse BLS constants" {
  let (_, term) = parse_uplc_text(
    "(program 1.0.0 (con bls12_381_G1_element 0xa00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000005))",
  )
  match term {
    Term::Const(c) =>
      match c.value {
        ConstValue::BlsG1(bytes) => inspect(bytes.length(), content="48")
        _ => fail("expected G1 constant")
      }
    _ => fail("expected constant term")
  }
}
