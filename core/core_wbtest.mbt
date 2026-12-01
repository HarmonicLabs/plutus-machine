///|
test "budget add, sub, spent" {
  let b = ExBudget::new(10N, 20N)
  b.add(ExBudget::new(5N, 3N))
  inspect(b.cpu, content="15")
  inspect(b.mem, content="23")
  b.sub(ExBudget::new(5N, 3N))
  inspect(b.cpu, content="10")
  inspect(b.mem, content="20")

  let spent = ExBudget::spent(ExBudget::new(10N, 20N), ExBudget::new(3N, 5N))
  inspect(spent.cpu, content="7")
  inspect(spent.mem, content="15")
}

///|
test "budget saturation" {
  let max = i64_max()
  let spent = ExBudget::spent(ExBudget::new(max, max), ExBudget::new(0N, 0N))
  inspect(spent.cpu, content="9223372036854775807")
  inspect(spent.mem, content="9223372036854775807")
}

///|
test "integer sizes" {
  inspect(int_to_size(0N), content="1")
  inspect(int_to_size(1N), content="1")
  inspect(int_to_size(-1N), content="1")
  inspect(int_to_size(12345678901234567890N), content="1")
  inspect(int_to_size(18446744073709551616N), content="2")
}

///|
test "byte string sizes" {
  inspect(bytes_to_size(b""), content="1")
  inspect(bytes_to_size(b"\x01"), content="1")
  inspect(bytes_to_size(b"\x01\x02\x03\x04\x05\x06\x07\x08"), content="1")
  inspect(bytes_to_size(b"\x01\x02\x03\x04\x05\x06\x07\x08\x09"), content="2")
}

///|
test "string sizes count code points" {
  inspect(string_to_size(""), content="0")
  inspect(string_to_size("a"), content="1")
  inspect(string_to_size("a😀b"), content="3")
}

///|
test "byte count and literal sizes" {
  inspect(byte_count_to_size(0N), content="0")
  inspect(byte_count_to_size(-1N), content="0")
  inspect(byte_count_to_size(8N), content="1")
  inspect(byte_count_to_size(9N), content="2")
  inspect(int_to_literal_size(-5N), content="5")
  inspect(int_to_literal_size(i64_max() + 1N), content="9223372036854775807")
}

///|
test "data sizes and node counts" {
  inspect(data_to_size(@data.data_i(0N)), content="5")
  inspect(data_to_size(@data.data_b(b"")), content="5")
  inspect(
    data_to_size(@data.data_constr(0N, [@data.data_i(1N), @data.data_b(b"")])),
    content="14",
  )
  inspect(
    data_to_size(@data.data_list([@data.data_i(1N), @data.data_i(2N)])),
    content="14",
  )
  inspect(
    data_to_size(@data.data_map([(@data.data_i(1N), @data.data_b(b""))])),
    content="14",
  )

  inspect(
    data_node_count(
      @data.data_constr(0N, [@data.data_i(1N), @data.data_b(b"")]),
    ),
    content="3",
  )
  inspect(
    data_node_count(@data.data_map([(@data.data_i(1N), @data.data_b(b""))])),
    content="3",
  )
}

///|
test "list and pair sizes" {
  inspect(list_to_size([1N, 2N, 3N], fn(n) { int_to_size(n) }), content="3")
  inspect(pair_to_size(1N, 2N), content="4")
}

///|
test "ledger value sizes" {
  let value : @data.LedgerValue = [
    (b"policy-a", [(b"a", 1N), (b"b", 2N)]),
    (b"policy-b", [(b"c", 3N)]),
  ]
  inspect(ledger_value_size_ex_mem(value), content="3")
  inspect(ledger_value_max_depth(value), content="4")
}
