///|
test "describe integer result" {
  let term = @uplc.term_const(
    @uplc.constant(@uplc.const_t_int(), @uplc.const_value_int(7N)),
  )
  inspect(describe_value(term), content="integer 7")
}
