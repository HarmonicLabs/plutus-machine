///|
priv struct BitReader {
  data : Bytes
  mut bit : Int32
}

///|
fn BitReader::new(data : Bytes) -> BitReader {
  { data, bit: 0, }
}

///|
fn BitReader::read_bit(self : BitReader) -> Int32 raise UplcError {
  if self.bit >= self.data.length() * 8 {
    raise UplcError("flat: unexpected end of input")
  }
  let byte = self.data[self.bit / 8].to_int()
  let shift = 7 - self.bit % 8
  self.bit = self.bit + 1
  (byte >> shift) & 1
}

///|
fn BitReader::read_bits(self : BitReader, n : Int32) -> Int32 raise UplcError {
  let mut out = 0
  for _ in 0..<n {
    out = (out << 1) | self.read_bit()
  }
  out
}

///|
fn BitReader::read_uint(self : BitReader) -> BigInt raise UplcError {
  let mut n = 0N
  let mut shift = 0
  while true {
    let byte = self.read_bits(8)
    n = n | (BigInt::from_int(byte & 0x7f) << shift)
    shift = shift + 7
    if (byte & 0x80) == 0 {
      break
    }
  }
  n
}

///|
fn BitReader::read_signed(self : BitReader) -> BigInt raise UplcError {
  let n = self.read_uint()
  if n % 2N == 0N {
    n / 2N
  } else {
    -(n / 2N) - 1N
  }
}

///|
fn BitReader::read_padding(self : BitReader) -> Unit raise UplcError {
  while self.read_bit() == 0 {
    ()
  }
  if self.bit % 8 != 0 {
    raise UplcError("flat: padding is not byte aligned")
  }
}

///|
fn BitReader::read_bytes(self : BitReader, n : Int32) -> Bytes raise UplcError {
  if n < 0 || self.bit + n * 8 > self.data.length() * 8 {
    raise UplcError("flat: unexpected end of input while reading bytes")
  }
  let out = FixedArray::make(n, b'\x00')
  for i in 0..<n {
    out[i] = self.read_bits(8).to_byte()
  }
  Bytes::from_array(out[:])
}

///|
fn read_const_type(reader : BitReader) -> ConstType raise UplcError {
  if reader.read_bit() == 0 {
    raise UplcError("flat: empty constant type")
  }
  let tags : Array[ConstTyTag] = []
  while true {
    let n = reader.read_bits(4)
    let more = reader.read_bit()
    if n != 7 {
      match const_ty_tag_from_number(n) {
        Some(tag) => tags.push(tag)
        None => raise UplcError("flat: unknown constant type tag \{n}")
      }
    }
    if more == 0 {
      break
    }
  }
  if !is_well_formed_const_type(tags) {
    raise UplcError("flat: malformed constant type")
  }
  tags
}

///|
fn read_const_value_of_type(
  reader : BitReader,
  ty : ConstType,
) -> ConstValue raise UplcError {
  if const_type_eq(ty, const_t_int()) {
    return ConstValue::Int(reader.read_signed())
  }
  if const_type_eq(ty, const_t_bytestring()) {
    reader.read_padding()
    let chunks : Array[Bytes] = []
    while true {
      let len = reader.read_bits(8)
      if len == 0 {
        break
      }
      chunks.push(reader.read_bytes(len))
    }
    let mut out = Bytes::make(0, b'\x00')
    if chunks.length() > 0 {
      out = chunks[0]
      for i in 1..<chunks.length() {
        out = out + chunks[i]
      }
    }
    return ConstValue::ByteStr(out)
  }
  if const_type_eq(ty, const_t_string()) {
    let bytes = match read_const_value_of_type(reader, const_t_bytestring()) {
      ConstValue::ByteStr(b) => b
      _ => raise UplcError("flat: string value was not bytes")
    }
    let decoded = try @utf8.decode(bytes[:]) catch {
      _ => raise UplcError("flat: invalid UTF-8 string constant")
    } noraise {
      s => s
    }
    return ConstValue::Str(decoded)
  }
  if const_type_eq(ty, const_t_data()) {
    let bytes = match read_const_value_of_type(reader, const_t_bytestring()) {
      ConstValue::ByteStr(b) => b
      _ => raise UplcError("flat: data value was not bytes")
    }
    let parsed = try @data.data_from_cbor(bytes) catch {
      _ => raise UplcError("flat: invalid data")
    } noraise {
      d => d
    }
    return ConstValue::Data(parsed)
  }
  if const_type_eq(ty, const_t_bool()) {
    return ConstValue::Bool(reader.read_bit() == 1)
  }
  if const_type_eq(ty, const_t_unit()) {
    return ConstValue::Unit
  }
  if ty[0] == List {
    let elem_ty = const_type_list_arg(ty)
    let values : Array[ConstValue] = []
    while reader.read_bit() == 1 {
      values.push(read_const_value_of_type(reader, elem_ty))
    }
    return ConstValue::List(values)
  }
  if ty[0] == Array {
    let elem_ty = const_type_array_arg(ty)
    let values : Array[ConstValue] = []
    while reader.read_bit() == 1 {
      values.push(read_const_value_of_type(reader, elem_ty))
    }
    return ConstValue::Array(values)
  }
  if ty[0] == Pair {
    let fst = read_const_value_of_type(reader, const_type_pair_first(ty))
    let snd = read_const_value_of_type(reader, const_type_pair_second(ty))
    return ConstValue::Pair(fst, snd)
  }
  raise UplcError("flat: unsupported constant type")
}

///|
fn read_term_list(reader : BitReader) -> Array[Term] raise UplcError {
  let terms : Array[Term] = []
  while reader.read_bit() == 1 {
    terms.push(read_term(reader))
  }
  terms
}

///|
fn read_term(reader : BitReader) -> Term raise UplcError {
  let tag = reader.read_bits(4)
  match tag {
    0 => {
      let n = reader.read_uint()
      if n < 1N {
        raise UplcError("flat: variable index 0")
      }
      Term::Var((n - 1N).to_int())
    }
    1 => Term::Delay(read_term(reader))
    2 => Term::Lambda(read_term(reader))
    3 => {
      let func = read_term(reader)
      let arg = read_term(reader)
      Term::Apply(func, arg)
    }
    4 => {
      let ty = read_const_type(reader)
      if const_type_eq(ty, const_t_bls_g1()) ||
        const_type_eq(ty, const_t_bls_g2()) ||
        const_type_eq(ty, const_t_bls_ml()) {
        raise UplcError("flat: BLS constants are not serialized")
      }
      Term::Const({ ty, value: read_const_value_of_type(reader, ty), })
    }
    5 => Term::Force(read_term(reader))
    6 => Term::Error
    7 => {
      let n = reader.read_bits(7)
      match builtin_tag_from_number(n) {
        Some(tag) => Term::Builtin(tag)
        None => raise UplcError("flat: unknown builtin tag \{n}")
      }
    }
    8 => {
      let index = reader.read_uint()
      let terms = read_term_list(reader)
      Term::Constr(index, terms)
    }
    9 => {
      let scrutinee = read_term(reader)
      let continuations = read_term_list(reader)
      Term::Case(scrutinee, continuations)
    }
    _ => raise UplcError("flat: unknown term tag \{tag}")
  }
}

///|
/// Decode a flat-encoded UPLC program (no CBOR wrapper).
pub fn parse_uplc_flat(bytes : Bytes) -> (UPLCVersion, Term) raise UplcError {
  let reader = BitReader::new(bytes)
  let major = reader.read_uint().to_int()
  let minor = reader.read_uint().to_int()
  let patch = reader.read_uint().to_int()
  let version = UPLCVersion::new(major, minor, patch)
  let term = read_term(reader)
  (version, term)
}
