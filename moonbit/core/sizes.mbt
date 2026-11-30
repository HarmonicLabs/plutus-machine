///|
/// A ledger `Value`: an array of policies, each with its token entries.
pub type LedgerValue = Array[(Bytes, Array[(Bytes, BigInt)])]

///|
/// Plutus sizes are counted in 64-bit words, not bytes.
/// `intToSize` in `BnCEK.ts`: 1 for zero, else floor(log2 |n|) / 64 + 1.
pub fn int_to_size(n : BigInt) -> BigInt {
  if n == 0N {
    return 1N
  }
  let abs = if n < 0N { -n } else { n }
  BigInt::from_int((abs.bit_length() - 1) / 64 + 1)
}

///|
/// Empty byte string counts one word, like every string of 1 to 8 bytes.
pub fn bytes_to_size(bs : Bytes) -> BigInt {
  let len = bs.length()
  if len == 0 {
    1N
  } else {
    BigInt::from_int((len - 1) / 8 + 1)
  }
}

///|
/// Strings are sized by character (code point), not by UTF-16 code unit.
pub fn string_to_size(s : String) -> BigInt {
  let mut chars = 0
  for _c in s {
    chars = chars + 1
  }
  BigInt::from_int(chars)
}

///|
/// The words the bytes of a width/length result fill, not the size of the
/// number that names the width (`integerToByteString`, `replicateByte`).
pub fn byte_count_to_size(n : BigInt) -> BigInt {
  if n <= 0N {
    0N
  } else {
    (n - 1N) / 8N + 1N
  }
}

///|
/// The size of an integer used as a literal count (elements to drop, bits to
/// shift): its absolute value, capped at `I64_MAX`.
pub fn int_to_literal_size(n : BigInt) -> BigInt {
  let abs = if n < 0N { -n } else { n }
  let max = i64_max()
  if abs > max { max } else { abs }
}

///|
pub fn saturated(cost : BigInt) -> BigInt {
  let max = i64_max()
  if cost > max { max } else { cost }
}

///|
/// Number of nodes in a `Data` tree. Map entries contribute their key and
/// value, not the pair wrapper.
pub fn data_node_count(data : @data.Data) -> BigInt {
  let stack : Array[@data.Data] = [data]
  let mut nodes = 0
  while stack.length() > 0 {
    let top = stack.pop().unwrap()
    nodes = nodes + 1
    match top {
      @data.Data::Constr(_, fields) => {
        for field in fields {
          stack.push(field)
        }
      }
      @data.Data::Map(entries) => {
        for (key, value) in entries {
          stack.push(key)
          stack.push(value)
        }
      }
      @data.Data::List(elements) => {
        for element in elements {
          stack.push(element)
        }
      }
      @data.Data::I(_) | @data.Data::B(_) => ()
    }
  }
  BigInt::from_int(nodes)
}

///|
/// `dataToSize`: 4 per node, plus the integer/byte size of a leaf.
pub fn data_to_size(data : @data.Data) -> BigInt {
  let stack : Array[@data.Data] = [data]
  let mut total = 0N
  while stack.length() > 0 {
    let top = stack.pop().unwrap()
    total = total + 4N
    match top {
      @data.Data::Constr(_, fields) => {
        for field in fields {
          stack.push(field)
        }
      }
      @data.Data::Map(entries) => {
        for (key, value) in entries {
          stack.push(key)
          stack.push(value)
        }
      }
      @data.Data::List(elements) => {
        for element in elements {
          stack.push(element)
        }
      }
      @data.Data::I(n) => total = total + int_to_size(n)
      @data.Data::B(bytes) => total = total + bytes_to_size(bytes)
    }
  }
  total
}

///|
pub fn[T] list_to_size(items : Array[T], item_size : (T) -> BigInt) -> BigInt {
  let mut total = 0N
  for item in items {
    total = total + item_size(item)
  }
  total
}

///|
pub fn pair_to_size(fst : BigInt, snd : BigInt) -> BigInt {
  1N + fst + snd
}

///|
/// Total token entries across all policies (`ledgerValueSizeExMem`).
pub fn ledger_value_size_ex_mem(value : LedgerValue) -> BigInt {
  let mut size = 0
  for (_, tokens) in value {
    size = size + tokens.length()
  }
  BigInt::from_int(size)
}

///|
/// `floor(log2(policies)) + 1 + floor(log2(max tokens per policy)) + 1`,
/// 0 for an empty value (`ledgerValueMaxDepth`).
pub fn ledger_value_max_depth(value : LedgerValue) -> BigInt {
  let outer_len = value.length()
  let mut max_inner = 0
  for (_, tokens) in value {
    if tokens.length() > max_inner {
      max_inner = tokens.length()
    }
  }
  let log_outer = if outer_len > 0 {
    BigInt::from_int(BigInt::from_int(outer_len).bit_length())
  } else {
    0N
  }
  let log_inner = if max_inner > 0 {
    BigInt::from_int(BigInt::from_int(max_inner).bit_length())
  } else {
    0N
  }
  log_outer + log_inner
}
