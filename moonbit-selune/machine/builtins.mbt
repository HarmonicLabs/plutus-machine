///|
fn eval_builtin(
  tag : @uplc.BuiltinTag,
  _args : Array[Value],
  _spent : @core.ExBudget,
) -> Value {
  Value::Error(@core.cek_unsupported_builtin(@uplc.builtin_tag_to_string(tag)))
}

