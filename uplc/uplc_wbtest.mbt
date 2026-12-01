///|
test "builtin tag roundtrip" {
  match builtin_tag_from_string("addInteger") {
    Some(tag) => inspect(builtin_tag_number(tag), content="0")
    None => fail("addInteger not found")
  }
  match builtin_tag_from_number(100) {
    Some(tag) => inspect(builtin_tag_to_string(tag), content="scaleValue")
    None => fail("tag 100 not found")
  }
  inspect(builtin_n_args(AddInteger), content="2")
  inspect(builtin_tag_n_required_forces(IfThenElse), content="1")
}

///|
test "constant type shape" {
  let ty = const_t_pair_of(const_t_int(), const_t_bool())
  inspect(is_well_formed_const_type(ty), content="true")
  inspect(
    const_type_eq(const_type_pair_first(ty), const_t_int()),
    content="true",
  )
  inspect(
    const_type_eq(const_type_pair_second(ty), const_t_bool()),
    content="true",
  )
  inspect(is_well_formed_const_type([ConstTyTag::List]), content="false")
}
