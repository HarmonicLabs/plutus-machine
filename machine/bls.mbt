///|
#borrow(a, b, out)
extern "c" fn bls_g1_add(a : Bytes, b : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_g1_add"

///|
#borrow(a, out)
extern "c" fn bls_g1_neg(a : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_g1_neg"

///|
#borrow(a, s, out)
extern "c" fn bls_g1_mul(a : Bytes, s : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_g1_mul"

///|
#borrow(a, b)
extern "c" fn bls_g1_equal(a : Bytes, b : Bytes) -> Int32 = "mb_bls_g1_equal"

///|
#borrow(msg, dst, out)
extern "c" fn bls_g1_hash(
  msg : Bytes,
  mlen : Int32,
  dst : Bytes,
  dlen : Int32,
  out : FixedArray[Byte],
) -> Int32 = "mb_bls_g1_hash"

///|
#borrow(a, out)
extern "c" fn bls_g1_canon(a : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_g1_canon"

///|
#borrow(data, out)
extern "c" fn bls_g1_msm(
  data : Bytes,
  n : Int32,
  out : FixedArray[Byte],
) -> Int32 = "mb_bls_g1_msm"

///|
#borrow(a, b, out)
extern "c" fn bls_g2_add(a : Bytes, b : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_g2_add"

///|
#borrow(a, out)
extern "c" fn bls_g2_neg(a : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_g2_neg"

///|
#borrow(a, s, out)
extern "c" fn bls_g2_mul(a : Bytes, s : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_g2_mul"

///|
#borrow(a, b)
extern "c" fn bls_g2_equal(a : Bytes, b : Bytes) -> Int32 = "mb_bls_g2_equal"

///|
#borrow(msg, dst, out)
extern "c" fn bls_g2_hash(
  msg : Bytes,
  mlen : Int32,
  dst : Bytes,
  dlen : Int32,
  out : FixedArray[Byte],
) -> Int32 = "mb_bls_g2_hash"

///|
#borrow(a, out)
extern "c" fn bls_g2_canon(a : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_g2_canon"

///|
#borrow(data, out)
extern "c" fn bls_g2_msm(
  data : Bytes,
  n : Int32,
  out : FixedArray[Byte],
) -> Int32 = "mb_bls_g2_msm"

///|
#borrow(g1, g2, out)
extern "c" fn bls_miller(
  g1 : Bytes,
  g2 : Bytes,
  out : FixedArray[Byte],
) -> Int32 = "mb_bls_miller"

///|
#borrow(a, b, out)
extern "c" fn bls_mul_ml(a : Bytes, b : Bytes, out : FixedArray[Byte]) -> Int32 = "mb_bls_mul_ml"

///|
#borrow(a, b)
extern "c" fn bls_final_verify(a : Bytes, b : Bytes) -> Int32 = "mb_bls_final_verify"

///|
fn bls_r() -> BigInt {
  52435875175126190479447740508185965837690552500527637822603658699938581184513N
}

///|
fn bls_scalar_bytes(n : BigInt) -> Bytes {
  let r = bls_r()
  let mut v = n % r
  if v < 0N {
    v = v + r
  }
  let out = FixedArray::make(32, b'\x00')
  let tmp = FixedArray::make(32, b'\x00')
  let mut len = 0
  let mut x = v
  while x > 0N && len < 32 {
    tmp[len] = (x % 256N).to_int().to_byte()
    x = x / 256N
    len = len + 1
  }
  for i in 0..<len {
    out[31 - i] = tmp[i]
  }
  Bytes::from_array(out[:])
}

///|
fn bls_out48() -> FixedArray[Byte] {
  FixedArray::make(48, b'\x00')
}

///|
fn bls_out96() -> FixedArray[Byte] {
  FixedArray::make(96, b'\x00')
}

///|
fn bls_out576() -> FixedArray[Byte] {
  FixedArray::make(576, b'\x00')
}
