///|
fn as_bls_g1(v : Value) -> Bytes? {
  match v {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::BlsG1(b) => Some(b)
        _ => None
      }
    _ => None
  }
}

///|
fn as_bls_g2(v : Value) -> Bytes? {
  match v {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::BlsG2(b) => Some(b)
        _ => None
      }
    _ => None
  }
}

///|
fn as_bls_ml(v : Value) -> Bytes? {
  match v {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::BlsMl(b) => Some(b)
        _ => None
      }
    _ => None
  }
}

///|
fn v_bls_g1(bytes : Bytes) -> Value {
  v_const(@uplc.const_t_bls_g1(), @uplc.const_value_bls_g1(bytes))
}

///|
fn v_bls_g2(bytes : Bytes) -> Value {
  v_const(@uplc.const_t_bls_g2(), @uplc.const_value_bls_g2(bytes))
}

///|
fn v_bls_ml(bytes : Bytes) -> Value {
  v_const(@uplc.const_t_bls_ml(), @uplc.const_value_bls_ml(bytes))
}

///|
fn as_int_list(v : Value) -> Array[BigInt]? {
  match as_list(v) {
    Some((_, values)) => {
      let out : Array[BigInt] = []
      for item in values {
        match item {
          @uplc.ConstValue::Int(n) => out.push(n)
          _ => return None
        }
      }
      Some(out)
    }
    None => None
  }
}

///|
fn as_g1_list(v : Value) -> Array[Bytes]? {
  match as_list(v) {
    Some((_, values)) => {
      let out : Array[Bytes] = []
      for item in values {
        match item {
          @uplc.ConstValue::BlsG1(b) => out.push(b)
          _ => return None
        }
      }
      Some(out)
    }
    None => None
  }
}

///|
fn as_g2_list(v : Value) -> Array[Bytes]? {
  match as_list(v) {
    Some((_, values)) => {
      let out : Array[Bytes] = []
      for item in values {
        match item {
          @uplc.ConstValue::BlsG2(b) => out.push(b)
          _ => return None
        }
      }
      Some(out)
    }
    None => None
  }
}

///|
fn msm_g1(scalars : Array[BigInt], points : Array[Bytes]) -> Value {
  let n = if scalars.length() < points.length() {
    scalars.length()
  } else {
    points.length()
  }
  let data : Array[Byte] = []
  let limit = (1N << 4095) - 1N
  for i in 0..<n {
    if scalars[i] > limit || scalars[i] < -limit {
      return v_err("multiScalarMul :: scalar out of bounds")
    }
    for b in points[i] {
      data.push(b)
    }
    for b in bls_scalar_bytes(scalars[i]) {
      data.push(b)
    }
  }
  let out = bls_out48()
  if bls_g1_msm(Bytes::from_array(data[:]), n, out) == 0 {
    v_bls_g1(Bytes::from_array(out[:]))
  } else {
    v_err("multiScalarMul :: invalid point")
  }
}

///|
fn msm_g2(scalars : Array[BigInt], points : Array[Bytes]) -> Value {
  let n = if scalars.length() < points.length() {
    scalars.length()
  } else {
    points.length()
  }
  let data : Array[Byte] = []
  let limit = (1N << 4095) - 1N
  for i in 0..<n {
    if scalars[i] > limit || scalars[i] < -limit {
      return v_err("multiScalarMul :: scalar out of bounds")
    }
    for b in points[i] {
      data.push(b)
    }
    for b in bls_scalar_bytes(scalars[i]) {
      data.push(b)
    }
  }
  let out = bls_out96()
  if bls_g2_msm(Bytes::from_array(data[:]), n, out) == 0 {
    v_bls_g2(Bytes::from_array(out[:]))
  } else {
    v_err("multiScalarMul :: invalid point")
  }
}

///|
fn eval_bls(tag : @uplc.BuiltinTag, args : Array[Value]) -> Value? {
  match tag {
    @uplc.BuiltinTag::Bls12381G1Add =>
      match (as_bls_g1(args[0]), as_bls_g1(args[1])) {
        (Some(a), Some(b)) => {
          let out = bls_out48()
          if bls_g1_add(a, b, out) == 0 {
            Some(v_bls_g1(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G1_add :: invalid point"))
          }
        }
        _ => Some(v_err("bls12_381_G1_add :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G1Neg =>
      match as_bls_g1(args[0]) {
        Some(a) => {
          let out = bls_out48()
          if bls_g1_neg(a, out) == 0 {
            Some(v_bls_g1(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G1_neg :: invalid point"))
          }
        }
        None => Some(v_err("bls12_381_G1_neg :: invalid argument"))
      }
    @uplc.BuiltinTag::Bls12381G1ScalarMul =>
      match (as_int(args[0]), as_bls_g1(args[1])) {
        (Some(n), Some(p)) => {
          let out = bls_out48()
          if bls_g1_mul(p, bls_scalar_bytes(n), out) == 0 {
            Some(v_bls_g1(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G1_scalarMul :: invalid point"))
          }
        }
        _ => Some(v_err("bls12_381_G1_scalarMul :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G1Equal =>
      match (as_bls_g1(args[0]), as_bls_g1(args[1])) {
        (Some(a), Some(b)) => {
          let r = bls_g1_equal(a, b)
          if r < 0 {
            Some(v_err("bls12_381_G1_equal :: invalid point"))
          } else {
            Some(v_bool(r == 1))
          }
        }
        _ => Some(v_err("bls12_381_G1_equal :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G1Compress =>
      match as_bls_g1(args[0]) {
        Some(a) => {
          let out = bls_out48()
          if bls_g1_canon(a, out) == 0 {
            Some(v_bytes(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G1_compress :: invalid point"))
          }
        }
        None => Some(v_err("bls12_381_G1_compress :: invalid argument"))
      }
    @uplc.BuiltinTag::Bls12381G1Uncompress =>
      match as_bytes(args[0]) {
        Some(a) => {
          let out = bls_out48()
          if bls_g1_canon(a, out) == 0 {
            Some(v_bls_g1(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G1_uncompress :: invalid point"))
          }
        }
        None => Some(v_err("bls12_381_G1_uncompress :: invalid argument"))
      }
    @uplc.BuiltinTag::Bls12381G1HashToGroup =>
      match (as_bytes(args[0]), as_bytes(args[1])) {
        (Some(msg), Some(dst)) => {
          let out = bls_out48()
          if bls_g1_hash(msg, msg.length(), dst, dst.length(), out) == 0 {
            Some(v_bls_g1(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G1_hashToGroup :: failed"))
          }
        }
        _ => Some(v_err("bls12_381_G1_hashToGroup :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G2Add =>
      match (as_bls_g2(args[0]), as_bls_g2(args[1])) {
        (Some(a), Some(b)) => {
          let out = bls_out96()
          if bls_g2_add(a, b, out) == 0 {
            Some(v_bls_g2(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G2_add :: invalid point"))
          }
        }
        _ => Some(v_err("bls12_381_G2_add :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G2Neg =>
      match as_bls_g2(args[0]) {
        Some(a) => {
          let out = bls_out96()
          if bls_g2_neg(a, out) == 0 {
            Some(v_bls_g2(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G2_neg :: invalid point"))
          }
        }
        None => Some(v_err("bls12_381_G2_neg :: invalid argument"))
      }
    @uplc.BuiltinTag::Bls12381G2ScalarMul =>
      match (as_int(args[0]), as_bls_g2(args[1])) {
        (Some(n), Some(p)) => {
          let out = bls_out96()
          if bls_g2_mul(p, bls_scalar_bytes(n), out) == 0 {
            Some(v_bls_g2(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G2_scalarMul :: invalid point"))
          }
        }
        _ => Some(v_err("bls12_381_G2_scalarMul :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G2Equal =>
      match (as_bls_g2(args[0]), as_bls_g2(args[1])) {
        (Some(a), Some(b)) => {
          let r = bls_g2_equal(a, b)
          if r < 0 {
            Some(v_err("bls12_381_G2_equal :: invalid point"))
          } else {
            Some(v_bool(r == 1))
          }
        }
        _ => Some(v_err("bls12_381_G2_equal :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G2Compress =>
      match as_bls_g2(args[0]) {
        Some(a) => {
          let out = bls_out96()
          if bls_g2_canon(a, out) == 0 {
            Some(v_bytes(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G2_compress :: invalid point"))
          }
        }
        None => Some(v_err("bls12_381_G2_compress :: invalid argument"))
      }
    @uplc.BuiltinTag::Bls12381G2Uncompress =>
      match as_bytes(args[0]) {
        Some(a) => {
          let out = bls_out96()
          if bls_g2_canon(a, out) == 0 {
            Some(v_bls_g2(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G2_uncompress :: invalid point"))
          }
        }
        None => Some(v_err("bls12_381_G2_uncompress :: invalid argument"))
      }
    @uplc.BuiltinTag::Bls12381G2HashToGroup =>
      match (as_bytes(args[0]), as_bytes(args[1])) {
        (Some(msg), Some(dst)) => {
          let out = bls_out96()
          if bls_g2_hash(msg, msg.length(), dst, dst.length(), out) == 0 {
            Some(v_bls_g2(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_G2_hashToGroup :: failed"))
          }
        }
        _ => Some(v_err("bls12_381_G2_hashToGroup :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381MillerLoop =>
      match (as_bls_g1(args[0]), as_bls_g2(args[1])) {
        (Some(a), Some(b)) => {
          let out = bls_out576()
          if bls_miller(a, b, out) == 0 {
            Some(v_bls_ml(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_millerLoop :: invalid point"))
          }
        }
        _ => Some(v_err("bls12_381_millerLoop :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381MulMlResult =>
      match (as_bls_ml(args[0]), as_bls_ml(args[1])) {
        (Some(a), Some(b)) => {
          let out = bls_out576()
          if bls_mul_ml(a, b, out) == 0 {
            Some(v_bls_ml(Bytes::from_array(out[:])))
          } else {
            Some(v_err("bls12_381_mulMlResult :: failed"))
          }
        }
        _ => Some(v_err("bls12_381_mulMlResult :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381FinalVerify =>
      match (as_bls_ml(args[0]), as_bls_ml(args[1])) {
        (Some(a), Some(b)) => Some(v_bool(bls_final_verify(a, b) == 1))
        _ => Some(v_err("bls12_381_finalVerify :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G1MultiScalarMul =>
      match (as_int_list(args[0]), as_g1_list(args[1])) {
        (Some(scalars), Some(points)) => Some(msm_g1(scalars, points))
        _ => Some(v_err("bls12_381_G1_multiScalarMul :: invalid arguments"))
      }
    @uplc.BuiltinTag::Bls12381G2MultiScalarMul =>
      match (as_int_list(args[0]), as_g2_list(args[1])) {
        (Some(scalars), Some(points)) => Some(msm_g2(scalars, points))
        _ => Some(v_err("bls12_381_G2_multiScalarMul :: invalid arguments"))
      }
    _ => None
  }
}
