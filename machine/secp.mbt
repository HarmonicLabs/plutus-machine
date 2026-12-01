///|
fn secp_mod(a : BigInt, m : BigInt) -> BigInt {
  let r = a % m
  if r < 0N {
    r + m
  } else {
    r
  }
}

///|
fn secp_p() -> BigInt {
  try! @string.parse_bigint(
    "FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEFFFFFC2F",
    radix=16,
  )
}

///|
fn secp_n() -> BigInt {
  try! @string.parse_bigint(
    "FFFFFFFFFFFFFFFFFFFFFFFFFFFFFFFEBAAEDCE6AF48A03BBFD25E8CD0364141",
    radix=16,
  )
}

///|
fn secp_g() -> (BigInt, BigInt) {
  (
    try! @string.parse_bigint(
      "79BE667EF9DCBBAC55A06295CE870B07029BFCDB2DCE28D959F2815B16F81798",
      radix=16,
    ),
    try! @string.parse_bigint(
      "483ADA7726A3C4655DA4FBFC0E1108A8FD17B448A68554199C47D08FFB10D4B8",
      radix=16,
    ),
  )
}

///|
fn secp_inv(a : BigInt, m : BigInt) -> BigInt {
  let mut t = 0N
  let mut new_t = 1N
  let mut r = m
  let mut new_r = secp_mod(a, m)
  while new_r != 0N {
    let q = r / new_r
    let tmp_t = t - q * new_t
    t = new_t
    new_t = tmp_t
    let tmp_r = r - q * new_r
    r = new_r
    new_r = tmp_r
  }
  if t < 0N {
    t + m
  } else {
    t
  }
}

///|
fn secp_add(
  p1 : (BigInt, BigInt)?,
  p2 : (BigInt, BigInt)?,
) -> (BigInt, BigInt)? {
  let p = secp_p()
  match (p1, p2) {
    (None, _) => p2
    (_, None) => p1
    (Some((x1, y1)), Some((x2, y2))) =>
      if x1 == x2 && (y1 + y2) % p == 0N {
        None
      } else {
        let lambda = if x1 == x2 {
          3N * x1 * x1 * secp_inv(2N * y1, p) % p
        } else {
          (y2 - y1) * secp_inv(x2 - x1, p) % p
        }
        let x3 = secp_mod(lambda * lambda - x1 - x2, p)
        Some((x3, secp_mod(lambda * (x1 - x3) - y1, p)))
      }
  }
}

///|
fn secp_mul(k : BigInt, point : (BigInt, BigInt)?) -> (BigInt, BigInt)? {
  let mut result : (BigInt, BigInt)? = None
  let mut addend = point
  let mut n = k
  while n > 0N {
    if n % 2N == 1N {
      result = secp_add(result, addend)
    }
    addend = secp_add(addend, addend)
    n = n / 2N
  }
  result
}

///|
fn secp_lift_x(x : BigInt, odd : Bool) -> (BigInt, BigInt)? {
  let p = secp_p()
  let rhs = secp_mod(x * x * x + 7N, p)
  let y = rhs.pow((p + 1N) / 4N, modulus=p)
  if secp_mod(y * y, p) != rhs {
    None
  } else {
    let chosen = if (y % 2N == 1N) == odd { y } else { p - y }
    Some((x, chosen))
  }
}

///|
fn secp_bytes_be(bytes : Bytes) -> BigInt {
  let mut n = 0N
  for b in bytes {
    n = (n << 8) | BigInt::from_int(b.to_int())
  }
  n
}

///|
fn secp_verify_ecdsa(
  pub_key : Bytes,
  message : Bytes,
  signature : Bytes,
) -> Bool {
  if pub_key.length() != 33 ||
    message.length() != 32 ||
    signature.length() != 64 {
    return false
  }
  let prefix = pub_key[0].to_int()
  if prefix != 2 && prefix != 3 {
    return false
  }
  let x = secp_bytes_be(pub_key[1:].to_owned())
  let q = match secp_lift_x(x, prefix == 3) {
    Some(q) => q
    None => return false
  }
  let n = secp_n()
  let r = secp_bytes_be(signature[0:32].to_owned())
  let s = secp_bytes_be(signature[32:64].to_owned())
  if r <= 0N || r >= n || s <= 0N || s >= n {
    return false
  }
  // Plutus accepts only low-s signatures (BIP-62 / EIP-2).
  if s > n / 2N {
    return false
  }
  let e = secp_bytes_be(message)
  let w = secp_inv(s, n)
  let u1 = e * w % n
  let u2 = r * w % n
  let p1 = secp_mul(u1, Some(secp_g()))
  let p2 = secp_mul(u2, Some(q))
  match secp_add(p1, p2) {
    None => false
    Some((px, _)) => secp_mod(px, n) == r
  }
}

///|
fn schnorr_tagged_hash(tag : String, data : Bytes) -> Bytes {
  let tag_bytes = @utf8.encode(tag)
  let th = Bytes::from_array(@crypto.sha256(tag_bytes)[:])
  let input = th + th + data
  Bytes::from_array(@crypto.sha256(input)[:])
}

///|
fn secp_verify_schnorr(
  pub_key : Bytes,
  message : Bytes,
  signature : Bytes,
) -> Bool {
  if pub_key.length() != 32 || signature.length() != 64 {
    return false
  }
  let n = secp_n()
  let px = secp_bytes_be(pub_key)
  let q = match secp_lift_x(px, false) {
    Some(q) => q
    None => return false
  }
  let r = secp_bytes_be(signature[0:32].to_owned())
  let s = secp_bytes_be(signature[32:64].to_owned())
  if r >= secp_p() || s >= n {
    return false
  }
  let e_bytes = schnorr_tagged_hash(
    "BIP0340/challenge",
    signature[0:32].to_owned() + pub_key + message,
  )
  let e = secp_bytes_be(e_bytes) % n
  let neg_e = if e == 0N { 0N } else { n - e }
  let p1 = secp_mul(s, Some(secp_g()))
  let p2 = secp_mul(neg_e, Some(q))
  match secp_add(p1, p2) {
    None => false
    Some((rx, ry)) => rx == r && ry % 2N == 0N
  }
}
