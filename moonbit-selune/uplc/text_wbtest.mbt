///|
test "parse integer constant" {
  let (version, term) = parse_uplc_text("(program 1.0.0 (con integer 42))")
  inspect(version.to_string(), content="1.0.0")
  match term {
    Term::Const(c) =>
      match c.value() {
        ConstValue::Int(n) => inspect(n, content="42")
        _ => fail("expected integer constant")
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

