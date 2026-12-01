///|
test "cbor encode vectors" {
  inspect(@hex.encode(data_to_cbor(data_i(0N))[:]), content="00")
  inspect(@hex.encode(data_to_cbor(data_i(23N))[:]), content="17")
  inspect(@hex.encode(data_to_cbor(data_i(24N))[:]), content="1818")
  inspect(@hex.encode(data_to_cbor(data_i(-1N))[:]), content="20")
  inspect(@hex.encode(data_to_cbor(data_b(b"\x01\x02"))[:]), content="420102")
  inspect(@hex.encode(data_to_cbor(data_constr(0N, []))[:]), content="d87980")
  inspect(
    @hex.encode(data_to_cbor(data_constr(1N, [data_i(1N)]))[:]),
    content="d87a9f01ff",
  )
  inspect(@hex.encode(data_to_cbor(data_list([]))[:]), content="80")
  inspect(
    @hex.encode(data_to_cbor(data_list([data_i(1N)]))[:]),
    content="9f01ff",
  )
  inspect(@hex.encode(data_to_cbor(data_map([]))[:]), content="a0")
  inspect(
    @hex.encode(data_to_cbor(data_map([(data_i(1N), data_b(b""))]))[:]),
    content="bf0140ff",
  )
  inspect(
    @hex.encode(data_to_cbor(data_i(18446744073709551616N))[:]),
    content="c249010000000000000000",
  )
}

///|
test "cbor roundtrip" {
  let values : Array[Data] = [
    data_i(0N),
    data_i(-1N),
    data_i(18446744073709551616N),
    data_i(-18446744073709551617N),
    data_b(b"abc"),
    data_list([data_i(1N), data_b(b"x")]),
    data_map([(data_i(1N), data_b(b""))]),
    data_constr(0N, []),
    data_constr(1N, [data_i(1N)]),
    data_constr(128N, [data_i(1N)]),
  ]
  for value in values {
    let encoded = data_to_cbor(value)
    let decoded = data_from_cbor(encoded)
    inspect(
      @hex.encode(data_to_cbor(decoded)[:]),
      content=@hex.encode(encoded[:]),
    )
  }
}
