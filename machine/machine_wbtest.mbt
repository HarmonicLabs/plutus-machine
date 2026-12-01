///|
test "identity application" {
  let id = @uplc.term_lambda(@uplc.term_var(0))
  let term = @uplc.term_apply(
    id,
    @uplc.term_const(
      @uplc.constant(@uplc.const_t_int(), @uplc.const_value_int(42N)),
    ),
  )
  match eval(term) {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Int(n) => inspect(n, content="42")
        _ => fail("expected integer result")
      }
    _ => fail("expected constant result")
  }
}

///|
test "force delay" {
  let term = @uplc.term_force(
    @uplc.term_delay(
      @uplc.term_const(
        @uplc.constant(@uplc.const_t_int(), @uplc.const_value_int(5N)),
      ),
    ),
  )
  match eval(term) {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Int(n) => inspect(n, content="5")
        _ => fail("expected integer result")
      }
    _ => fail("expected constant result")
  }
}

///|
test "case over constructor" {
  let branch = @uplc.term_lambda(@uplc.term_var(0))
  let scrutinee = @uplc.term_constr(0N, [
    @uplc.term_const(
      @uplc.constant(@uplc.const_t_int(), @uplc.const_value_int(7N)),
    ),
  ])
  let term = @uplc.term_case(scrutinee, [branch])
  match eval(term) {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Int(n) => inspect(n, content="7")
        _ => fail("expected integer result")
      }
    _ => fail("expected constant result")
  }
}

///|
test "applying a non-function is an error value" {
  let term = @uplc.term_apply(
    @uplc.term_const(
      @uplc.constant(@uplc.const_t_int(), @uplc.const_value_int(1N)),
    ),
    @uplc.term_const(
      @uplc.constant(@uplc.const_t_int(), @uplc.const_value_int(2N)),
    ),
  )
  match eval(term) {
    Value::Error(_) => ()
    _ => fail("expected an error value")
  }
}

///|
test "unbound variable is an error value" {
  match eval(@uplc.term_var(0)) {
    Value::Error(_) => ()
    _ => fail("expected an error value")
  }
}

///|
test "serialiseData" {
  let tag = match @uplc.builtin_tag_from_string("serialiseData") {
    Some(tag) => tag
    None => fail("serialiseData tag missing")
  }
  let data = @uplc.term_const(
    @uplc.constant(
      @uplc.const_t_data(),
      @uplc.const_value_data(@data.data_i(1N)),
    ),
  )
  match eval(@uplc.term_apply(@uplc.term_builtin(tag), data)) {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::ByteStr(bytes) => inspect(bytes, content="b\"\\x01\"")
        _ => fail("expected bytestring result")
      }
    _ => fail("expected constant result")
  }
}
