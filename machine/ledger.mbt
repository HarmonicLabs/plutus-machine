///|
fn bytes_eq(a : Bytes, b : Bytes) -> Bool {
  a == b
}

///|
fn bytes_cmp(a : Bytes, b : Bytes) -> Int32 {
  Bytes::compare(a, b).to_int()
}

///|
fn ledger_lookup(v : @data.LedgerValue, ccy : Bytes, token : Bytes) -> BigInt {
  for (policy, tokens) in v {
    if bytes_eq(policy, ccy) {
      for (name, quantity) in tokens {
        if bytes_eq(name, token) {
          return quantity
        }
      }
    }
  }
  0N
}

///|
fn ledger_delete_token(
  v : @data.LedgerValue,
  ccy : Bytes,
  token : Bytes,
) -> @data.LedgerValue {
  let out : @data.LedgerValue = []
  for (policy, tokens) in v {
    if bytes_eq(policy, ccy) {
      let kept : Array[(Bytes, BigInt)] = []
      for (name, quantity) in tokens {
        if !bytes_eq(name, token) {
          kept.push((name, quantity))
        }
      }
      if kept.length() > 0 {
        out.push((policy, kept))
      }
    } else {
      out.push((policy, tokens))
    }
  }
  out
}

///|
fn ledger_insert_token(
  v : @data.LedgerValue,
  ccy : Bytes,
  token : Bytes,
  qty : BigInt,
) -> @data.LedgerValue {
  let out : @data.LedgerValue = []
  let mut inserted = false
  for (policy, tokens) in v {
    let cmp = bytes_cmp(policy, ccy)
    if cmp < 0 {
      out.push((policy, tokens))
      continue
    }
    if cmp == 0 {
      let new_tokens : Array[(Bytes, BigInt)] = []
      let mut tok_inserted = false
      for (name, quantity) in tokens {
        let tcmp = bytes_cmp(name, token)
        if tcmp < 0 {
          new_tokens.push((name, quantity))
          continue
        }
        if tcmp == 0 {
          new_tokens.push((token, qty))
          tok_inserted = true
          continue
        }
        if !tok_inserted {
          new_tokens.push((token, qty))
          tok_inserted = true
        }
        new_tokens.push((name, quantity))
      }
      if !tok_inserted {
        new_tokens.push((token, qty))
      }
      out.push((policy, new_tokens))
      inserted = true
      continue
    }
    if !inserted {
      out.push((ccy, [(token, qty)]))
      inserted = true
    }
    out.push((policy, tokens))
  }
  if !inserted {
    out.push((ccy, [(token, qty)]))
  }
  out
}

///|
fn ledger_union(
  a : @data.LedgerValue,
  b : @data.LedgerValue,
) -> @data.LedgerValue raise {
  let qmax = (1N << 127) - 1N
  let qmin = -(1N << 127)
  let merge_tokens = fn(
    x : Array[(Bytes, BigInt)],
    y : Array[(Bytes, BigInt)],
  ) -> Array[(Bytes, BigInt)] raise {
    let out : Array[(Bytes, BigInt)] = []
    let mut i = 0
    let mut j = 0
    while i < x.length() && j < y.length() {
      let cmp = bytes_cmp(x[i].0, y[j].0)
      if cmp < 0 {
        out.push(x[i])
        i = i + 1
      } else if cmp > 0 {
        out.push(y[j])
        j = j + 1
      } else {
        let sum = x[i].1 + y[j].1
        if sum < qmin || sum > qmax {
          raise @core.cek_other("unionValue :: quantity overflow")
        }
        if sum != 0N {
          out.push((x[i].0, sum))
        }
        i = i + 1
        j = j + 1
      }
    }
    while i < x.length() {
      out.push(x[i])
      i = i + 1
    }
    while j < y.length() {
      out.push(y[j])
      j = j + 1
    }
    out
  }
  let out : @data.LedgerValue = []
  let mut i = 0
  let mut j = 0
  while i < a.length() && j < b.length() {
    let cmp = bytes_cmp(a[i].0, b[j].0)
    if cmp < 0 {
      out.push(a[i])
      i = i + 1
    } else if cmp > 0 {
      out.push(b[j])
      j = j + 1
    } else {
      let merged = merge_tokens(a[i].1, b[j].1)
      if merged.length() > 0 {
        out.push((a[i].0, merged))
      }
      i = i + 1
      j = j + 1
    }
  }
  while i < a.length() {
    out.push(a[i])
    i = i + 1
  }
  while j < b.length() {
    out.push(b[j])
    j = j + 1
  }
  out
}

///|
fn ledger_scale(v : @data.LedgerValue, n : BigInt) -> @data.LedgerValue raise {
  let qmax = (1N << 127) - 1N
  let qmin = -(1N << 127)
  if n == 0N {
    return []
  }
  let out : @data.LedgerValue = []
  for (policy, tokens) in v {
    let kept : Array[(Bytes, BigInt)] = []
    for (name, quantity) in tokens {
      let product = quantity * n
      if product < qmin || product > qmax {
        raise @core.cek_other("scaleValue :: quantity overflow")
      }
      if product != 0N {
        kept.push((name, product))
      }
    }
    if kept.length() > 0 {
      out.push((policy, kept))
    }
  }
  out
}

///|
fn ledger_contains(a : @data.LedgerValue, b : @data.LedgerValue) -> Bool raise {
  for (_, tokens) in a {
    for (_, quantity) in tokens {
      if quantity < 0N {
        raise @core.cek_other("valueContains :: negative quantity")
      }
    }
  }
  for (_, tokens) in b {
    for (_, quantity) in tokens {
      if quantity < 0N {
        raise @core.cek_other("valueContains :: negative quantity")
      }
    }
  }
  for (policy, tokens) in b {
    for (name, quantity) in tokens {
      if ledger_lookup(a, policy, name) < quantity {
        return false
      }
    }
  }
  true
}

///|
fn ledger_to_data(v : @data.LedgerValue) -> @data.Data {
  let entries : Array[(@data.Data, @data.Data)] = []
  for (policy, tokens) in v {
    let inner : Array[(@data.Data, @data.Data)] = []
    for (name, quantity) in tokens {
      inner.push((@data.data_b(name), @data.data_i(quantity)))
    }
    entries.push((@data.data_b(policy), @data.data_map(inner)))
  }
  @data.data_map(entries)
}

///|
fn ledger_of_data(data : @data.Data) -> @data.LedgerValue raise {
  let qmax = (1N << 127) - 1N
  let qmin = -(1N << 127)
  match data {
    @data.Data::Map(entries) => {
      let out : @data.LedgerValue = []
      let mut prev_ccy : Bytes? = None
      for (key, value) in entries {
        let ccy = match key {
          @data.Data::B(bs) => bs
          _ => raise @core.cek_other("unValueData :: currency not bytes")
        }
        if ccy.length() > 32 {
          raise @core.cek_other("unValueData :: currency too long")
        }
        match prev_ccy {
          Some(prev) =>
            if bytes_cmp(prev, ccy) >= 0 {
              raise @core.cek_other("unValueData :: currencies not sorted")
            }
          None => ()
        }
        prev_ccy = Some(ccy)
        let token_map = match value {
          @data.Data::Map(tokens) => tokens
          _ => raise @core.cek_other("unValueData :: tokens not a map")
        }
        if token_map.length() == 0 {
          raise @core.cek_other("unValueData :: empty token map")
        }
        let tokens : Array[(Bytes, BigInt)] = []
        let mut prev_token : Bytes? = None
        for (tkey, tvalue) in token_map {
          let name = match tkey {
            @data.Data::B(bs) => bs
            _ => raise @core.cek_other("unValueData :: token not bytes")
          }
          if name.length() > 32 {
            raise @core.cek_other("unValueData :: token too long")
          }
          match prev_token {
            Some(prev) =>
              if bytes_cmp(prev, name) >= 0 {
                raise @core.cek_other("unValueData :: tokens not sorted")
              }
            None => ()
          }
          prev_token = Some(name)
          let quantity = match tvalue {
            @data.Data::I(n) => n
            _ => raise @core.cek_other("unValueData :: quantity not int")
          }
          if quantity == 0N {
            raise @core.cek_other("unValueData :: zero quantity")
          }
          if quantity < qmin || quantity > qmax {
            raise @core.cek_other("unValueData :: quantity out of range")
          }
          tokens.push((name, quantity))
        }
        out.push((ccy, tokens))
      }
      out
    }
    _ => raise @core.cek_other("unValueData :: expected map")
  }
}
