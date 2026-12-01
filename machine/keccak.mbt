///|
fn keccak_rotl(x : UInt64, n : Int) -> UInt64 {
  if n == 0 {
    x
  } else {
    (x << n) | (x >> (64 - n))
  }
}

///|
fn keccak_f(a : FixedArray[UInt64]) -> Unit {
  let rc : Array[UInt64] = [
    0x0000000000000001UL, 0x0000000000008082UL, 0x800000000000808aUL,
    0x8000000080008000UL, 0x000000000000808bUL, 0x0000000080000001UL,
    0x8000000080008081UL, 0x8000000000008009UL, 0x000000000000008aUL,
    0x0000000000000088UL, 0x0000000080008009UL, 0x000000008000000aUL,
    0x000000008000808bUL, 0x800000000000008bUL, 0x8000000000008089UL,
    0x8000000000008003UL, 0x8000000000008002UL, 0x8000000000000080UL,
    0x000000000000800aUL, 0x800000008000000aUL, 0x8000000080008081UL,
    0x8000000000008080UL, 0x0000000080000001UL, 0x8000000080008008UL,
  ]
  let rho : Array[Int] = [
    0, 1, 62, 28, 27, 36, 44, 6, 55, 20, 3, 10, 43, 25, 39, 41, 45, 15, 21, 8, 18, 2, 61, 56, 14,
  ]
  let pi : Array[Int] = [
    0, 10, 20, 5, 15, 16, 1, 11, 21, 6, 7, 17, 2, 12, 22, 23, 8, 18, 3, 13, 14, 24, 9, 19, 4,
  ]
  let b = FixedArray::make(25, 0UL)
  for round in 0..<24 {
    // theta
    let c = FixedArray::make(5, 0UL)
    for x in 0..<5 {
      c[x] = a[x] ^ a[x + 5] ^ a[x + 10] ^ a[x + 15] ^ a[x + 20]
    }
    for x in 0..<5 {
      let d = c[(x + 4) % 5] ^ keccak_rotl(c[(x + 1) % 5], 1)
      for y in 0..<5 {
        a[x + 5 * y] = a[x + 5 * y] ^ d
      }
    }
    // rho + pi
    for x in 0..<5 {
      for y in 0..<5 {
        let idx = x + 5 * y
        b[pi[idx]] = keccak_rotl(a[idx], rho[idx])
      }
    }
    // chi
    for x in 0..<5 {
      for y in 0..<5 {
        let i0 = x + 5 * y
        let i1 = (x + 1) % 5 + 5 * y
        let i2 = (x + 2) % 5 + 5 * y
        a[i0] = b[i0] ^ ((b[i1] ^ 0xffffffffffffffffUL) & b[i2])
      }
    }
    // iota
    a[0] = a[0] ^ rc[round]
  }
}

///|
fn keccak_256(bytes : Bytes) -> Bytes {
  let rate = 136
  let a = FixedArray::make(25, 0UL)
  let padded_len = ((bytes.length() + rate) / rate) * rate
  let padded = FixedArray::make(padded_len, b'\x00')
  for i in 0..<bytes.length() {
    padded[i] = bytes[i]
  }
  padded[bytes.length()] = b'\x01'
  padded[padded_len - 1] = (padded[padded_len - 1].to_int() | 0x80).to_byte()
  let mut offset = 0
  while offset < padded_len {
    for i in 0..<rate {
      let lane = i / 8
      let shift = (i % 8) * 8
      a[lane] = a[lane] ^ (padded[offset + i].to_uint64() << shift)
    }
    keccak_f(a)
    offset = offset + rate
  }
  let out = FixedArray::make(32, b'\x00')
  for i in 0..<32 {
    let lane = i / 8
    let shift = (i % 8) * 8
    out[i] = ((a[lane] >> shift) & 0xffUL).to_int().to_byte()
  }
  Bytes::from_array(out[:])
}

