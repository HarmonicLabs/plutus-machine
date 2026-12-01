///|
/// Convert a constant to the constructor form a `case` can dispatch on.
/// Mirrors `constantToUntaggedConstr` in the TypeScript machine.
fn constant_to_untagged_constr(
  c : @uplc.Constant,
  num_branches : Int,
) -> (BigInt, Array[Value]) raise @core.CekError {
  match c.value() {
    @uplc.ConstValue::Int(n) => {
      if n < 0N {
        raise @core.cek_other("case: negative integer cannot be a constructor")
      }
      (n, [])
    }
    @uplc.ConstValue::Bool(b) => {
      if num_branches > 2 {
        raise @core.cek_other("case: boolean needs at most 2 branches")
      }
      (if b { 1N } else { 0N }, [])
    }
    @uplc.ConstValue::Unit => {
      if num_branches > 1 {
        raise @core.cek_other("case: unit needs at most 1 branch")
      }
      (0N, [])
    }
    @uplc.ConstValue::Pair(fst, snd) => {
      if num_branches > 1 {
        raise @core.cek_other("case: pair needs at most 1 branch")
      }
      (
        0N,
        [
          Value::Const(@uplc.constant(@uplc.const_type_pair_first(c.ty()), fst)),
          Value::Const(@uplc.constant(@uplc.const_type_pair_second(c.ty()), snd)),
        ],
      )
    }
    @uplc.ConstValue::List(values) => {
      if num_branches > 2 {
        raise @core.cek_other("case: list needs at most 2 branches")
      }
      if values.length() == 0 {
        (1N, [])
      } else {
        let tail : Array[@uplc.ConstValue] = values[1:].to_owned()
        (
          0N,
          [
            Value::Const(
              @uplc.constant(
                @uplc.const_type_list_arg(c.ty()),
                values[0],
              ),
            ),
            Value::Const(
              @uplc.constant(c.ty(), @uplc.const_value_list(tail)),
            ),
          ],
        )
      }
    }
    _ => raise @core.cek_other("case: cannot case on this constant type")
  }
}

