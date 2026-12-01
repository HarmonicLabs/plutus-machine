///|
fn bytes_from_fixed(out : FixedArray[Byte]) -> Bytes {
  Bytes::from_array(out[:])
}

///|
fn extend_bytes(bs : Bytes, len : Int32, fill : Bool) -> Bytes {
  if bs.length() >= len {
    return bs
  }
  let out = FixedArray::make(len, b'\x00')
  for i in 0..<bs.length() {
    out[i] = bs[i]
  }
  if fill {
    for i in bs.length()..<len {
      out[i] = b'\xff'
    }
  }
  bytes_from_fixed(out)
}

///|
fn bitwise_bytes(fill : Bool, a : Bytes, b : Bytes, mode : Int32) -> Bytes {
  let len = if fill {
    if a.length() > b.length() {
      a.length()
    } else {
      b.length()
    }
  } else if a.length() < b.length() {
    a.length()
  } else {
    b.length()
  }
  let pad = if mode == 0 { true } else { false }
  let left = extend_bytes(a, len, pad)
  let right = extend_bytes(b, len, pad)
  let out = FixedArray::make(len, b'\x00')
  for i in 0..<len {
    let x = left[i].to_int()
    let y = right[i].to_int()
    let v = match mode {
      0 => x & y
      1 => x | y
      _ => x ^ y
    }
    out[i] = v.to_byte()
  }
  bytes_from_fixed(out)
}

///|
fn read_bit_at(bs : Bytes, i : Int32) -> Bool? {
  let n_bits = bs.length() * 8
  if i < 0 || i >= n_bits {
    return None
  }
  let i_byte = i / 8
  let i_bit = i % 8
  let byte = bs[bs.length() - 1 - i_byte].to_int()
  Some(((byte >> i_bit) & 1) == 1)
}

///|
fn write_bit_at(bs : FixedArray[Byte], i : Int32, bit : Bool) -> Bool {
  let n_bits = bs.length() * 8
  if i < 0 || i >= n_bits {
    return false
  }
  let i_byte = i / 8
  let i_bit = i % 8
  let byte_index = bs.length() - 1 - i_byte
  let byte = bs[byte_index].to_int()
  let next = if bit {
    byte | (1 << i_bit)
  } else {
    byte & ((1 << i_bit) ^ 0xff)
  }
  bs[byte_index] = next.to_byte()
  true
}

///|
fn shift_bytes(bs : Bytes, k : BigInt) -> Bytes {
  let len = bs.length()
  let out = FixedArray::make(len, b'\x00')
  for i in 0..<len {
    out[i] = bs[i]
  }
  if k == 0N {
    return bytes_from_fixed(out)
  }
  let abs_shift = if k < 0N { -k } else { k }
  if abs_shift >= BigInt::from_int(len * 8) {
    let zero = FixedArray::make(len, b'\x00')
    return bytes_from_fixed(zero)
  }
  let byte_shifts = (abs_shift / 8N).to_int()
  let bit_shifts = (abs_shift % 8N).to_int()
  if k > 0 {
    for i in 0..<(len - byte_shifts) {
      out[i] = out[i + byte_shifts]
    }
    if bit_shifts > 0 {
      for i in 0..<(len - byte_shifts - 1) {
        out[i] = (((out[i].to_int() << bit_shifts) & 0xff) |
        (out[i + 1].to_int() >> (8 - bit_shifts))).to_byte()
      }
      if len - byte_shifts > 0 {
        out[len - byte_shifts - 1] = ((
          out[len - byte_shifts - 1].to_int() << bit_shifts
        ) &
        0xff).to_byte()
      }
    }
    for i in (len - byte_shifts)..<len {
      out[i] = b'\x00'
    }
  } else {
    let mut i = len - 1
    while i >= byte_shifts {
      out[i] = out[i - byte_shifts]
      i = i - 1
    }
    if bit_shifts > 0 {
      let mut i = len - 1
      while i > byte_shifts {
        out[i] = ((out[i].to_int() >> bit_shifts) |
        ((out[i - 1].to_int() & ((1 << bit_shifts) - 1)) << (8 - bit_shifts))).to_byte()
        i = i - 1
      }
      if byte_shifts < len {
        out[byte_shifts] = (out[byte_shifts].to_int() >> bit_shifts).to_byte()
      }
    }
    for i in 0..<byte_shifts {
      out[i] = b'\x00'
    }
  }
  bytes_from_fixed(out)
}

///|
fn rotate_bytes(bs : Bytes, k : BigInt) -> Bytes {
  let len = bs.length()
  let out = FixedArray::make(len, b'\x00')
  if len == 0 {
    return bytes_from_fixed(out)
  }
  let total = BigInt::from_int(len * 8)
  let mut shift = k % total
  if shift < 0N {
    shift = shift + total
  }
  let byte_shift = (shift / 8N).to_int()
  let bit_shift = (shift % 8N).to_int()
  for i in 0..<len {
    let here = bs[(i + byte_shift) % len].to_int()
    if bit_shift == 0 {
      out[i] = here.to_byte()
    } else {
      let next = bs[(i + byte_shift + 1) % len].to_int()
      out[i] = (((here << bit_shift) & 0xff) | (next >> (8 - bit_shift))).to_byte()
    }
  }
  bytes_from_fixed(out)
}

///|
fn count_set_bits(bs : Bytes) -> Int32 {
  let mut total = 0
  for byte in bs {
    let mut b = byte.to_int()
    while b != 0 {
      total = total + (b & 1)
      b = b >> 1
    }
  }
  total
}

///|
fn find_first_set_bit(bs : Bytes) -> Int32 {
  let last = bs.length() - 1
  let mut i = last
  while i >= 0 {
    let byte = bs[i].to_int()
    if byte != 0 {
      let mut j = 0
      let mut b = byte
      while j < 8 {
        if (b & 1) == 1 {
          return (last - i) * 8 + j
        }
        b = b >> 1
        j = j + 1
      }
    }
    i = i - 1
  }
  -1
}
