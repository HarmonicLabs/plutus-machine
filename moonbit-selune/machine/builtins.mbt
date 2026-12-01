///|
fn v_const(ty : @uplc.ConstType, value : @uplc.ConstValue) -> Value {
  Value::Const(@uplc.constant(ty, value))
}

///|
fn v_int(n : BigInt) -> Value {
  v_const(@uplc.const_t_int(), @uplc.const_value_int(n))
}

///|
fn v_bytes(bytes : Bytes) -> Value {
  v_const(@uplc.const_t_bytestring(), @uplc.const_value_bytes(bytes))
}

///|
fn v_str(s : String) -> Value {
  v_const(@uplc.const_t_string(), @uplc.const_value_str(s))
}

///|
fn v_bool(b : Bool) -> Value {
  v_const(@uplc.const_t_bool(), @uplc.const_value_bool(b))
}

///|
fn v_data(d : @data.Data) -> Value {
  v_const(@uplc.const_t_data(), @uplc.const_value_data(d))
}

///|
fn v_err(message : String) -> Value {
  Value::Error(@core.cek_other(message))
}

///|
fn as_int(value : Value) -> BigInt? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Int(n) => Some(n)
        _ => None
      }
    _ => None
  }
}

///|
fn as_bytes(value : Value) -> Bytes? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::ByteStr(b) => Some(b)
        _ => None
      }
    _ => None
  }
}

///|
fn as_string(value : Value) -> String? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Str(s) => Some(s)
        _ => None
      }
    _ => None
  }
}

///|
fn as_array(value : Value) -> (@uplc.ConstType, Array[@uplc.ConstValue])? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Array(values) => Some((c.ty(), values))
        _ => None
      }
    _ => None
  }
}

///|
fn as_ledger(value : Value) -> @data.LedgerValue? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Value(v) => Some(v)
        _ => None
      }
    _ => None
  }
}

///|
fn as_bool(value : Value) -> Bool? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Bool(b) => Some(b)
        _ => None
      }
    _ => None
  }
}

///|
fn as_unit(value : Value) -> Bool {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Unit => true
        _ => false
      }
    _ => false
  }
}

///|
fn as_data(value : Value) -> @data.Data? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Data(d) => Some(d)
        _ => None
      }
    _ => None
  }
}

///|
fn as_list(value : Value) -> (@uplc.ConstType, Array[@uplc.ConstValue])? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::List(values) => Some((c.ty(), values))
        _ => None
      }
    _ => None
  }
}

///|
fn as_pair(
  value : Value,
) -> (@uplc.ConstType, @uplc.ConstType, @uplc.ConstValue, @uplc.ConstValue)? {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Pair(fst, snd) =>
          Some((
            @uplc.const_type_pair_first(c.ty()),
            @uplc.const_type_pair_second(c.ty()),
            fst,
            snd,
          ))
        _ => None
      }
    _ => None
  }
}

///|
fn builtin_data_eq(a : @data.Data, b : @data.Data) -> Bool {
  match (a, b) {
    (@data.Data::I(x), @data.Data::I(y)) => x == y
    (@data.Data::B(x), @data.Data::B(y)) => x == y
    (@data.Data::List(x), @data.Data::List(y)) => {
      if x.length() != y.length() {
        false
      } else {
        let mut same = true
        for i in 0..<x.length() {
          if !builtin_data_eq(x[i], y[i]) {
            same = false
            break
          }
        }
        same
      }
    }
    (@data.Data::Map(x), @data.Data::Map(y)) => {
      if x.length() != y.length() {
        false
      } else {
        let mut same = true
        for i in 0..<x.length() {
          if !builtin_data_eq(x[i].0, y[i].0) || !builtin_data_eq(x[i].1, y[i].1) {
            same = false
            break
          }
        }
        same
      }
    }
    (@data.Data::Constr(ix, xs), @data.Data::Constr(iy, ys)) => {
      if ix != iy || xs.length() != ys.length() {
        false
      } else {
        let mut same = true
        for i in 0..<xs.length() {
          if !builtin_data_eq(xs[i], ys[i]) {
            same = false
            break
          }
        }
        same
      }
    }
    _ => false
  }
}

///|
fn bytes_compare(a : Bytes, b : Bytes) -> Int {
  Bytes::compare(a, b).to_int()
}

///|
fn list_data(values : Array[@uplc.ConstValue]) -> Array[@data.Data] {
  let out : Array[@data.Data] = []
  for value in values {
    out.push(
      match value {
        @uplc.ConstValue::Data(d) => d
        _ => @data.data_i(0N)
      },
    )
  }
  out
}

///|
fn div_floor(a : BigInt, b : BigInt) -> BigInt {
  let q = a / b
  let r = a % b
  if r != 0N && ((a < 0N) != (b < 0N)) { q - 1N } else { q }
}

///|
fn mod_floor(a : BigInt, b : BigInt) -> BigInt {
  let r = a % b
  if r != 0N && ((r < 0N) != (b < 0N)) { r + b } else { r }
}

///|
fn bytes_to_bigint_be(bytes : Bytes) -> BigInt {
  let mut n = 0N
  for b in bytes {
    n = (n << 8) | BigInt::from_int(b.to_int())
  }
  n
}

///|
fn reverse_bytes(bytes : Bytes) -> Bytes {
  let out = FixedArray::make(bytes.length(), b'\x00')
  for i in 0..<bytes.length() {
    out[i] = bytes[bytes.length() - 1 - i]
  }
  Bytes::from_array(out[:])
}

///|
fn integer_to_byte_string(big_endian : Bool, size : BigInt, n : BigInt) -> Value {
  if size < 0N {
    return v_err("integerToByteString :: size must be positive")
  }
  if size > 8192N {
    return v_err("integerToByteString :: size too large")
  }
  if n < 0N {
    return v_err("integerToByteString :: only positive integers accepted")
  }
  let width = size.to_int()
  if n == 0N {
    return v_bytes(Bytes::make(width, b'\x00'))
  }
  let required = (n.bit_length() + 7) / 8
  if width != 0 && required > width {
    return v_err("integerToByteString :: integer requires more bytes than specified")
  }
  let actual = if width == 0 { required } else { width }
  let out = FixedArray::make(actual, b'\x00')
  let mut v = n
  for i in 0..<actual {
    let idx = if big_endian { actual - 1 - i } else { i }
    out[idx] = (v % 256N).to_int().to_byte()
    v = v / 256N
  }
  v_bytes(Bytes::from_array(out[:]))
}

///|
fn byte_string_to_integer(big_endian : Bool, bytes : Bytes) -> Value {
  let ordered = if big_endian { bytes } else { reverse_bytes(bytes) }
  v_int(bytes_to_bigint_be(ordered))
}

///|
fn mod_inverse(a : BigInt, m : BigInt) -> BigInt? {
  let mut t = 0N
  let mut new_t = 1N
  let mut r = m
  let mut new_r = mod_floor(a, m)
  while new_r != 0N {
    let q = r / new_r
    let tmp_t = t - q * new_t
    t = new_t
    new_t = tmp_t
    let tmp_r = r - q * new_r
    r = new_r
    new_r = tmp_r
  }
  if r != 1N {
    None
  } else {
    if t < 0N {
      t = t + m
    }
    Some(t)
  }
}

///|
fn value_size(value : Value) -> BigInt {
  match value {
    Value::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Int(n) => @core.int_to_size(n)
        @uplc.ConstValue::ByteStr(bs) => @core.bytes_to_size(bs)
        @uplc.ConstValue::Str(s) => @core.string_to_size(s)
        @uplc.ConstValue::Unit => 1N
        @uplc.ConstValue::Bool(_) => 1N
        @uplc.ConstValue::Data(d) => @core.data_to_size(d)
        @uplc.ConstValue::BlsG1(_) => 18N
        @uplc.ConstValue::BlsG2(_) => 36N
        @uplc.ConstValue::BlsMl(_) => 72N
        @uplc.ConstValue::Pair(fst, snd) => {
          let fst_size = value_size(v_const(@uplc.const_type_pair_first(c.ty()), fst))
          let snd_size = value_size(v_const(@uplc.const_type_pair_second(c.ty()), snd))
          @core.pair_to_size(fst_size, snd_size)
        }
        @uplc.ConstValue::List(values) => {
          let mut total = 0N
          for item in values {
            total = total + value_size(v_const(@uplc.const_type_list_arg(c.ty()), item))
          }
          total
        }
        @uplc.ConstValue::Array(values) => {
          let mut total = 0N
          for item in values {
            total = total + value_size(v_const(@uplc.const_type_array_arg(c.ty()), item))
          }
          total
        }
        @uplc.ConstValue::Value(v) => @core.ledger_value_size_ex_mem(v)
      }
    _ => 1N
  }
}

///|
fn charge_builtin(
  tag : @uplc.BuiltinTag,
  args : Array[Value],
  spent : @core.ExBudget,
) -> Unit {
  let costs = @costs.builtin_costs(tag)
  let mut x = if args.length() > 0 { value_size(args[0]) } else { 0N }
  let mut y = if args.length() > 1 { value_size(args[1]) } else { 0N }
  let mut z = if args.length() > 2 { value_size(args[2]) } else { 0N }
  match tag {
    @uplc.BuiltinTag::IntegerToByteString => {
      if args.length() == 3 {
        x = 1N
        match as_int(args[1]) {
          Some(size) => y = @core.byte_count_to_size(size)
          None => ()
        }
        match as_int(args[2]) {
          Some(n) => z = @core.int_to_size(n)
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::ByteStringToInteger => {
      if args.length() == 2 {
        x = 1N
        match as_bytes(args[1]) {
          Some(bs) => y = @core.bytes_to_size(bs)
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::DropList => {
      if args.length() == 2 {
        match as_int(args[0]) {
          Some(n) => x = @core.int_to_literal_size(n)
          None => ()
        }
        match as_list(args[1]) {
          Some((ty, values)) => {
            let elem_ty = @uplc.const_type_list_arg(ty)
            let mut total = 0N
            for item in values {
              total = total + value_size(v_const(elem_ty, item))
            }
            y = total
          }
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::ReplicateByte => {
      if args.length() == 2 {
        match as_int(args[0]) {
          Some(len) => x = @core.byte_count_to_size(len)
          None => ()
        }
        match as_int(args[1]) {
          Some(byte) => y = @core.int_to_size(byte)
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::InsertCoin => {
      if args.length() == 4 {
        match as_ledger(args[3]) {
          Some(v) => x = @core.ledger_value_max_depth(v)
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::LookupCoin => {
      if args.length() == 3 {
        match as_bytes(args[0]) {
          Some(bs) => x = @core.bytes_to_size(bs)
          None => ()
        }
        match as_bytes(args[1]) {
          Some(bs) => y = @core.bytes_to_size(bs)
          None => ()
        }
        match as_ledger(args[2]) {
          Some(v) => z = @core.ledger_value_max_depth(v)
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::UnionValue | @uplc.BuiltinTag::ValueContains => {
      if args.length() == 2 {
        match as_ledger(args[0]) {
          Some(v) => x = @core.ledger_value_size_ex_mem(v)
          None => ()
        }
        match as_ledger(args[1]) {
          Some(v) => y = @core.ledger_value_size_ex_mem(v)
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::ValueData => {
      if args.length() == 1 {
        match as_ledger(args[0]) {
          Some(v) => x = @core.ledger_value_size_ex_mem(v)
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::UnValueData => {
      if args.length() == 1 {
        match as_data(args[0]) {
          Some(d) => x = @core.data_node_count(d)
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::Bls12381G1MultiScalarMul | @uplc.BuiltinTag::Bls12381G2MultiScalarMul => {
      if args.length() == 2 {
        match as_list(args[0]) {
          Some((_, scalars)) => x = BigInt::from_int(scalars.length())
          None => ()
        }
        match as_list(args[1]) {
          Some((_, points)) => y = BigInt::from_int(points.length())
          None => ()
        }
      }
    }
    @uplc.BuiltinTag::ScaleValue => {
      if args.length() == 2 {
        match as_int(args[0]) {
          Some(n) => x = @core.int_to_size(n)
          None => ()
        }
        match as_ledger(args[1]) {
          Some(v) => y = @core.ledger_value_size_ex_mem(v)
          None => ()
        }
      }
    }
    _ => ()
  }
  spent.add(
    @core.ExBudget::new(
      @costs.cost_at(costs.cpu, x, y, z),
      @costs.cost_at(costs.mem, x, y, z),
    ),
  )
}

///|
fn eval_builtin(
  tag : @uplc.BuiltinTag,
  args : Array[Value],
  spent : @core.ExBudget,
) -> Value {
  charge_builtin(tag, args, spent)
  match tag {
    @uplc.BuiltinTag::AddInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(a), Some(b)) => v_int(a + b)
        _ => v_err("addInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::SubtractInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(a), Some(b)) => v_int(a - b)
        _ => v_err("subtractInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::MultiplyInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(a), Some(b)) => v_int(a * b)
        _ => v_err("multiplyInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::DivideInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(_), Some(0N)) => v_err("divideInteger :: division by zero")
        (Some(a), Some(b)) => v_int(div_floor(a, b))
        _ => v_err("divideInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::QuotientInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(_), Some(0N)) => v_err("quotientInteger :: division by zero")
        (Some(a), Some(b)) => v_int(a / b)
        _ => v_err("quotientInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::RemainderInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(_), Some(0N)) => v_err("remainderInteger :: division by zero")
        (Some(a), Some(b)) => v_int(a % b)
        _ => v_err("remainderInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::ModInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(_), Some(0N)) => v_err("modInteger :: division by zero")
        (Some(a), Some(b)) => v_int(mod_floor(a, b))
        _ => v_err("modInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::EqualsInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(a), Some(b)) => v_bool(a == b)
        _ => v_err("equalsInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::LessThanInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(a), Some(b)) => v_bool(a < b)
        _ => v_err("lessThanInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::LessThanEqualInteger => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(a), Some(b)) => v_bool(a <= b)
        _ => v_err("lessThanEqualInteger :: expected integers")
      }
    }
    @uplc.BuiltinTag::AppendByteString => {
      match (as_bytes(args[0]), as_bytes(args[1])) {
        (Some(a), Some(b)) => v_bytes(a + b)
        _ => v_err("appendByteString :: expected bytes")
      }
    }
    @uplc.BuiltinTag::ConsByteString => {
      match (as_int(args[0]), as_bytes(args[1])) {
        (Some(n), Some(bs)) => {
          if n < 0N || n > 255N {
            v_err("consByteString :: byte out of range")
          } else {
            let out = FixedArray::make(bs.length() + 1, b'\x00')
            out[0] = n.to_int().to_byte()
            for i in 0..<(bs.length()) {
              out[i + 1] = bs[i]
            }
            v_bytes(Bytes::from_array(out[:]))
          }
        }
        _ => v_err("consByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::SliceByteString => {
      match (as_int(args[0]), as_int(args[1]), as_bytes(args[2])) {
        (Some(from), Some(len), Some(bs)) => {
          let total = BigInt::from_int(bs.length())
          let start_big = if from < 0N { 0N } else if from > total { total } else { from }
          let start = start_big.to_int()
          let available = total - start_big
          let count_big = if len < 0N { 0N } else if len > available { available } else { len }
          let count = count_big.to_int()
          v_bytes(bs[start:start + count].to_owned())
        }
        _ => v_err("sliceByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::LengthOfByteString => {
      match as_bytes(args[0]) {
        Some(bs) => v_int(BigInt::from_int(bs.length()))
        None => v_err("lengthOfByteString :: expected bytes")
      }
    }
    @uplc.BuiltinTag::IndexByteString => {
      match (as_bytes(args[0]), as_int(args[1])) {
        (Some(bs), Some(i)) => {
          if i < 0N || i >= BigInt::from_int(bs.length()) {
            v_err("indexByteString :: index out of bounds")
          } else {
            v_int(BigInt::from_int(bs[i.to_int()].to_int()))
          }
        }
        _ => v_err("indexByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::EqualsByteString => {
      match (as_bytes(args[0]), as_bytes(args[1])) {
        (Some(a), Some(b)) => v_bool(a == b)
        _ => v_err("equalsByteString :: expected bytes")
      }
    }
    @uplc.BuiltinTag::LessThanByteString => {
      match (as_bytes(args[0]), as_bytes(args[1])) {
        (Some(a), Some(b)) => v_bool(bytes_compare(a, b) < 0)
        _ => v_err("lessThanByteString :: expected bytes")
      }
    }
    @uplc.BuiltinTag::LessThanEqualsByteString => {
      match (as_bytes(args[0]), as_bytes(args[1])) {
        (Some(a), Some(b)) => v_bool(bytes_compare(a, b) <= 0)
        _ => v_err("lessThanEqualsByteString :: expected bytes")
      }
    }
    @uplc.BuiltinTag::AppendString => {
      match (as_string(args[0]), as_string(args[1])) {
        (Some(a), Some(b)) => v_str(a + b)
        _ => v_err("appendString :: expected strings")
      }
    }
    @uplc.BuiltinTag::EqualsString => {
      match (as_string(args[0]), as_string(args[1])) {
        (Some(a), Some(b)) => v_bool(a == b)
        _ => v_err("equalsString :: expected strings")
      }
    }
    @uplc.BuiltinTag::EncodeUtf8 => {
      match as_string(args[0]) {
        Some(s) => v_bytes(@utf8.encode(s))
        None => v_err("encodeUtf8 :: expected string")
      }
    }
    @uplc.BuiltinTag::DecodeUtf8 => {
      match as_bytes(args[0]) {
        Some(bs) =>
          try {
            v_str(@utf8.decode(bs[:]))
          } catch {
            _ => v_err("decodeUtf8 :: invalid UTF-8")
          } noraise {
            v => v
          }
        None => v_err("decodeUtf8 :: expected bytes")
      }
    }
    @uplc.BuiltinTag::IfThenElse => {
      match as_bool(args[0]) {
        Some(true) => args[1]
        Some(false) => args[2]
        None => v_err("ifThenElse :: expected bool")
      }
    }
    @uplc.BuiltinTag::ChooseUnit => {
      if as_unit(args[0]) {
        args[1]
      } else {
        v_err("chooseUnit :: expected unit")
      }
    }
    @uplc.BuiltinTag::Trace => args[1]
    @uplc.BuiltinTag::FstPair => {
      match as_pair(args[0]) {
        Some((fst_ty, _, fst, _)) => v_const(fst_ty, fst)
        None => v_err("fstPair :: expected pair")
      }
    }
    @uplc.BuiltinTag::SndPair => {
      match as_pair(args[0]) {
        Some((_, snd_ty, _, snd)) => v_const(snd_ty, snd)
        None => v_err("sndPair :: expected pair")
      }
    }
    @uplc.BuiltinTag::ChooseList => {
      match as_list(args[0]) {
        Some((_, values)) => if values.length() == 0 { args[1] } else { args[2] }
        None => v_err("chooseList :: expected list")
      }
    }
    @uplc.BuiltinTag::MkCons => {
      match as_list(args[1]) {
        Some((ty, values)) => {
          let out : Array[@uplc.ConstValue] = [match args[0] {
            Value::Const(c) => c.value()
            _ => return v_err("mkCons :: expected constant element")
          }]
          for value in values {
            out.push(value)
          }
          v_const(ty, @uplc.const_value_list(out))
        }
        None => v_err("mkCons :: expected list")
      }
    }
    @uplc.BuiltinTag::HeadList => {
      match as_list(args[0]) {
        Some((ty, values)) =>
          if values.length() == 0 {
            v_err("headList :: empty list")
          } else {
            v_const(@uplc.const_type_list_arg(ty), values[0])
          }
        None => v_err("headList :: expected list")
      }
    }
    @uplc.BuiltinTag::TailList => {
      match as_list(args[0]) {
        Some((ty, values)) =>
          if values.length() == 0 {
            v_err("tailList :: empty list")
          } else {
            v_const(ty, @uplc.const_value_list(values[1:].to_owned()))
          }
        None => v_err("tailList :: expected list")
      }
    }
    @uplc.BuiltinTag::NullList => {
      match as_list(args[0]) {
        Some((_, values)) => v_bool(values.length() == 0)
        None => v_err("nullList :: expected list")
      }
    }
    @uplc.BuiltinTag::ChooseData => {
      match as_data(args[0]) {
        Some(@data.Data::Constr(_, _)) => args[1]
        Some(@data.Data::Map(_)) => args[2]
        Some(@data.Data::List(_)) => args[3]
        Some(@data.Data::I(_)) => args[4]
        Some(@data.Data::B(_)) => args[5]
        None => v_err("chooseData :: expected data")
      }
    }
    @uplc.BuiltinTag::ConstrData => {
      match (as_int(args[0]), as_list(args[1])) {
        (Some(index), Some((_, fields))) => {
          v_data(@data.data_constr(index, list_data(fields)))
        }
        _ => v_err("constrData :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::MapData => {
      match as_list(args[0]) {
        Some((_, entries)) => {
          let pairs : Array[(@data.Data, @data.Data)] = []
          for entry in entries {
            match entry {
              @uplc.ConstValue::Pair(fst, snd) =>
                match (fst, snd) {
                  (@uplc.ConstValue::Data(k), @uplc.ConstValue::Data(v)) => {
                    pairs.push((k, v))
                  }
                  _ => return v_err("mapData :: entries must be data pairs")
                }
              _ => return v_err("mapData :: entries must be pairs")
            }
          }
          v_data(@data.data_map(pairs))
        }
        None => v_err("mapData :: expected list")
      }
    }
    @uplc.BuiltinTag::ListData => {
      match as_list(args[0]) {
        Some((_, values)) => v_data(@data.data_list(list_data(values)))
        None => v_err("listData :: expected list")
      }
    }
    @uplc.BuiltinTag::IData => {
      match as_int(args[0]) {
        Some(n) => v_data(@data.data_i(n))
        None => v_err("iData :: expected integer")
      }
    }
    @uplc.BuiltinTag::BData => {
      match as_bytes(args[0]) {
        Some(bs) => v_data(@data.data_b(bs))
        None => v_err("bData :: expected bytes")
      }
    }
    @uplc.BuiltinTag::UnConstrData => {
      match as_data(args[0]) {
        Some(@data.Data::Constr(index, fields)) => {
          let list_ty = @uplc.const_t_list_of(@uplc.const_t_data())
          let pair_ty = @uplc.const_t_pair_of(@uplc.const_t_int(), list_ty)
          let data_values : Array[@uplc.ConstValue] = []
          for field in fields {
            data_values.push(@uplc.const_value_data(field))
          }
          v_const(
            pair_ty,
            @uplc.const_value_pair(
              @uplc.const_value_int(index),
              @uplc.const_value_list(data_values),
            ),
          )
        }
        _ => v_err("unConstrData :: expected constr data")
      }
    }
    @uplc.BuiltinTag::UnMapData => {
      match as_data(args[0]) {
        Some(@data.Data::Map(entries)) => {
          let entry_ty = @uplc.const_t_pair_of(
            @uplc.const_t_data(),
            @uplc.const_t_data(),
          )
          let values : Array[@uplc.ConstValue] = []
          for (key, value) in entries {
            values.push(
              @uplc.const_value_pair(
                @uplc.const_value_data(key),
                @uplc.const_value_data(value),
              ),
            )
          }
          v_const(
            @uplc.const_t_list_of(entry_ty),
            @uplc.const_value_list(values),
          )
        }
        _ => v_err("unMapData :: expected map data")
      }
    }
    @uplc.BuiltinTag::UnListData => {
      match as_data(args[0]) {
        Some(@data.Data::List(values)) => {
          let out : Array[@uplc.ConstValue] = []
          for value in values {
            out.push(@uplc.const_value_data(value))
          }
          v_const(
            @uplc.const_t_list_of(@uplc.const_t_data()),
            @uplc.const_value_list(out),
          )
        }
        _ => v_err("unListData :: expected list data")
      }
    }
    @uplc.BuiltinTag::UnIData => {
      match as_data(args[0]) {
        Some(@data.Data::I(n)) => v_int(n)
        _ => v_err("unIData :: expected integer data")
      }
    }
    @uplc.BuiltinTag::UnBData => {
      match as_data(args[0]) {
        Some(@data.Data::B(bs)) => v_bytes(bs)
        _ => v_err("unBData :: expected bytes data")
      }
    }
    @uplc.BuiltinTag::EqualsData => {
      match (as_data(args[0]), as_data(args[1])) {
        (Some(a), Some(b)) => v_bool(builtin_data_eq(a, b))
        _ => v_err("equalsData :: expected data")
      }
    }
    @uplc.BuiltinTag::MkPairData => {
      match (as_data(args[0]), as_data(args[1])) {
        (Some(a), Some(b)) => {
          let ty = @uplc.const_t_pair_of(@uplc.const_t_data(), @uplc.const_t_data())
          v_const(
            ty,
            @uplc.const_value_pair(
              @uplc.const_value_data(a),
              @uplc.const_value_data(b),
            ),
          )
        }
        _ => v_err("mkPairData :: expected data")
      }
    }
    @uplc.BuiltinTag::MkNilData => v_const(
      @uplc.const_t_list_of(@uplc.const_t_data()),
      @uplc.const_value_list([]),
    )
    @uplc.BuiltinTag::MkNilPairData => {
      let ty = @uplc.const_t_list_of(
        @uplc.const_t_pair_of(@uplc.const_t_data(), @uplc.const_t_data()),
      )
      v_const(ty, @uplc.const_value_list([]))
    }
    @uplc.BuiltinTag::IntegerToByteString => {
      match (as_bool(args[0]), as_int(args[1]), as_int(args[2])) {
        (Some(big), Some(size), Some(n)) => integer_to_byte_string(big, size, n)
        _ => v_err("integerToByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::ByteStringToInteger => {
      match (as_bool(args[0]), as_bytes(args[1])) {
        (Some(big), Some(bs)) => byte_string_to_integer(big, bs)
        _ => v_err("byteStringToInteger :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::AndByteString => {
      match (as_bool(args[0]), as_bytes(args[1]), as_bytes(args[2])) {
        (Some(should_extend), Some(a), Some(b)) => v_bytes(bitwise_bytes(should_extend, a, b, 0))
        _ => v_err("andByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::OrByteString => {
      match (as_bool(args[0]), as_bytes(args[1]), as_bytes(args[2])) {
        (Some(should_extend), Some(a), Some(b)) => v_bytes(bitwise_bytes(should_extend, a, b, 1))
        _ => v_err("orByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::XorByteString => {
      match (as_bool(args[0]), as_bytes(args[1]), as_bytes(args[2])) {
        (Some(should_extend), Some(a), Some(b)) => v_bytes(bitwise_bytes(should_extend, a, b, 2))
        _ => v_err("xorByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::ComplementByteString => {
      match as_bytes(args[0]) {
        Some(bs) => {
          let out = FixedArray::make(bs.length(), b'\x00')
          for i in 0..<(bs.length()) {
            out[i] = ((bs[i].to_int() ^ 0xff)).to_byte()
          }
          v_bytes(bytes_from_fixed(out))
        }
        None => v_err("complementByteString :: expected bytes")
      }
    }
    @uplc.BuiltinTag::ReadBit => {
      match (as_bytes(args[0]), as_int(args[1])) {
        (Some(bs), Some(i)) => {
          match read_bit_at(bs, i.to_int()) {
            Some(bit) => v_bool(bit)
            None => v_err("readBit :: index out of bounds")
          }
        }
        _ => v_err("readBit :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::WriteBits => {
      match (as_bytes(args[0]), as_list(args[1]), as_bool(args[2])) {
        (Some(bs), Some((_, idxs)), Some(bit)) => {
          let out = FixedArray::make(bs.length(), b'\x00')
          for i in 0..<(bs.length()) {
            out[i] = bs[i]
          }
          for elem in idxs {
            let idx : Int = match elem {
              @uplc.ConstValue::Int(n) => n.to_int()
              _ => return v_err("writeBits :: index not integer")
            }
            if !write_bit_at(out, idx, bit) {
              return v_err("writeBits :: index out of bounds")
            }
          }
          v_bytes(bytes_from_fixed(out))
        }
        _ => v_err("writeBits :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::ReplicateByte => {
      match (as_int(args[0]), as_int(args[1])) {
        (Some(len), Some(byte)) => {
          if len < 0N || len > 8192N {
            v_err("replicateByte :: invalid length")
          } else if byte < 0N || byte > 255N {
            v_err("replicateByte :: invalid byte")
          } else {
            v_bytes(Bytes::make(len.to_int(), byte.to_int().to_byte()))
          }
        }
        _ => v_err("replicateByte :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::ShiftByteString => {
      match (as_bytes(args[0]), as_int(args[1])) {
        (Some(bs), Some(k)) => v_bytes(shift_bytes(bs, k))
        _ => v_err("shiftByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::RotateByteString => {
      match (as_bytes(args[0]), as_int(args[1])) {
        (Some(bs), Some(k)) => v_bytes(rotate_bytes(bs, k))
        _ => v_err("rotateByteString :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::CountSetBits => {
      match as_bytes(args[0]) {
        Some(bs) => v_int(BigInt::from_int(count_set_bits(bs)))
        None => v_err("countSetBits :: expected bytes")
      }
    }
    @uplc.BuiltinTag::FindFirstSetBit => {
      match as_bytes(args[0]) {
        Some(bs) => v_int(BigInt::from_int(find_first_set_bit(bs)))
        None => v_err("findFirstSetBit :: expected bytes")
      }
    }
    @uplc.BuiltinTag::Ripemd160 => {
      match as_bytes(args[0]) {
        Some(bs) => v_bytes(Bytes::from_array(@crypto.ripemd160(bs)[:]))
        None => v_err("ripemd_160 :: expected bytes")
      }
    }
    @uplc.BuiltinTag::Sha2256 => {
      match as_bytes(args[0]) {
        Some(bs) => v_bytes(Bytes::from_array(@crypto.sha256(bs)[:]))
        None => v_err("sha2_256 :: expected bytes")
      }
    }
    @uplc.BuiltinTag::Sha3256 => {
      match as_bytes(args[0]) {
        Some(bs) => v_bytes(@sha3.sha3_256(bs))
        None => v_err("sha3_256 :: expected bytes")
      }
    }
    @uplc.BuiltinTag::Blake2b256 => {
      match as_bytes(args[0]) {
        Some(bs) => v_bytes(@hash.blake2b_256(bs))
        None => v_err("blake2b_256 :: expected bytes")
      }
    }
    @uplc.BuiltinTag::Blake2b224 => {
      match as_bytes(args[0]) {
        Some(bs) => {
          let digest = try @hash.blake2b(bs, 28) catch {
            _ => return v_err("blake2b_224 :: invalid input")
          } noraise {
            d => d
          }
          v_bytes(digest)
        }
        None => v_err("blake2b_224 :: expected bytes")
      }
    }
    @uplc.BuiltinTag::VerifyEcdsaSecp256k1Signature => {
      match (as_bytes(args[0]), as_bytes(args[1]), as_bytes(args[2])) {
        (Some(key), Some(message), Some(signature)) => {
          v_bool(secp_verify_ecdsa(key, message, signature))
        }
        _ => v_err("verifyEcdsaSecp256k1Signature :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::VerifySchnorrSecp256k1Signature => {
      match (as_bytes(args[0]), as_bytes(args[1]), as_bytes(args[2])) {
        (Some(key), Some(message), Some(signature)) => {
          v_bool(secp_verify_schnorr(key, message, signature))
        }
        _ => v_err("verifySchnorrSecp256k1Signature :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::Keccak256 => {
      match as_bytes(args[0]) {
        Some(bs) => v_bytes(keccak_256(bs))
        None => v_err("keccak_256 :: expected bytes")
      }
    }
    @uplc.BuiltinTag::VerifyEd25519Signature => {
      match (as_bytes(args[0]), as_bytes(args[1]), as_bytes(args[2])) {
        (Some(key), Some(message), Some(signature)) => {
          let pk = try @ed25519.PublicKey::from_bytes(key) catch {
            _ => return v_err("verifyEd25519Signature :: bad public key")
          } noraise {
            pk => pk
          }
          v_bool(pk.verify(message, signature))
        }
        _ => v_err("verifyEd25519Signature :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::DropList => {
      match (as_int(args[0]), as_list(args[1])) {
        (Some(n), Some((ty, values))) => {
          if n <= 0N {
            v_const(ty, @uplc.const_value_list(values))
          } else if n >= BigInt::from_int(values.length()) {
            v_const(ty, @uplc.const_value_list([]))
          } else {
            v_const(ty, @uplc.const_value_list(values[n.to_int():].to_owned()))
          }
        }
        _ => v_err("dropList :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::LengthOfArray => {
      match as_array(args[0]) {
        Some((_, values)) => v_int(BigInt::from_int(values.length()))
        None => v_err("lengthOfArray :: expected array")
      }
    }
    @uplc.BuiltinTag::ListToArray => {
      match as_list(args[0]) {
        Some((ty, values)) => {
          v_const(
            @uplc.const_t_array_of(@uplc.const_type_list_arg(ty)),
            @uplc.const_value_array(values),
          )
        }
        None => v_err("listToArray :: expected list")
      }
    }
    @uplc.BuiltinTag::IndexArray => {
      match (as_array(args[0]), as_int(args[1])) {
        (Some((ty, values)), Some(i)) => {
          if i < 0N || i >= BigInt::from_int(values.length()) {
            v_err("indexArray :: index out of bounds")
          } else {
            v_const(@uplc.const_type_array_arg(ty), values[i.to_int()])
          }
        }
        _ => v_err("indexArray :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::ExpModInteger => {
      match (as_int(args[0]), as_int(args[1]), as_int(args[2])) {
        (Some(base), Some(exp), Some(modulus)) => {
          if modulus <= 0N {
            v_err("expModInteger :: modulus must be positive")
          } else if modulus == 1N {
            v_int(0N)
          } else if exp == 0N {
            v_int(1N)
          } else if exp > 0N {
            v_int(base.pow(exp, modulus~))
          } else {
            let reduced = mod_floor(base, modulus)
            if reduced == 0N {
              v_err("expModInteger :: zero base with negative exponent")
            } else {
              match mod_inverse(reduced, modulus) {
                Some(inv) => v_int(inv.pow(-exp, modulus~))
                None => v_err("expModInteger :: base and modulus are not coprime")
              }
            }
          }
        }
        _ => v_err("expModInteger :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::InsertCoin => {
      match (as_bytes(args[0]), as_bytes(args[1]), as_int(args[2]), as_ledger(args[3])) {
        (Some(ccy), Some(token), Some(qty), Some(v)) => {
          if qty == 0N {
            if ccy.length() > 32 || token.length() > 32 {
              v_const(@uplc.const_t_value(), @uplc.const_value_ledger(v))
            } else {
              v_const(
                @uplc.const_t_value(),
                @uplc.const_value_ledger(ledger_delete_token(v, ccy, token)),
              )
            }
          } else if ccy.length() > 32 {
            v_err("insertCoin :: currency too long")
          } else if token.length() > 32 {
            v_err("insertCoin :: token too long")
          } else if qty < -(1N << 127) || qty > (1N << 127) - 1N {
            v_err("insertCoin :: quantity out of range")
          } else {
            v_const(
              @uplc.const_t_value(),
              @uplc.const_value_ledger(ledger_insert_token(v, ccy, token, qty)),
            )
          }
        }
        _ => v_err("insertCoin :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::LookupCoin => {
      match (as_bytes(args[0]), as_bytes(args[1]), as_ledger(args[2])) {
        (Some(ccy), Some(token), Some(v)) => v_int(ledger_lookup(v, ccy, token))
        _ => v_err("lookupCoin :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::UnionValue => {
      match (as_ledger(args[0]), as_ledger(args[1])) {
        (Some(a), Some(b)) => {
          try {
            v_const(
              @uplc.const_t_value(),
              @uplc.const_value_ledger(ledger_union(a, b)),
            )
          } catch {
            _ => v_err("unionValue :: quantity overflow")
          } noraise {
            v => v
          }
        }
        _ => v_err("unionValue :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::ValueContains => {
      match (as_ledger(args[0]), as_ledger(args[1])) {
        (Some(a), Some(b)) => {
          try {
            v_bool(ledger_contains(a, b))
          } catch {
            _ => v_err("valueContains :: invalid arguments")
          } noraise {
            v => v
          }
        }
        _ => v_err("valueContains :: invalid arguments")
      }
    }
    @uplc.BuiltinTag::ValueData => {
      match as_ledger(args[0]) {
        Some(v) => v_data(ledger_to_data(v))
        None => v_err("valueData :: expected value")
      }
    }
    @uplc.BuiltinTag::UnValueData => {
      match as_data(args[0]) {
        Some(d) => {
          try {
            v_const(
              @uplc.const_t_value(),
              @uplc.const_value_ledger(ledger_of_data(d)),
            )
          } catch {
            _ => v_err("unValueData :: invalid data")
          } noraise {
            v => v
          }
        }
        None => v_err("unValueData :: expected data")
      }
    }
    @uplc.BuiltinTag::ScaleValue => {
      match (as_int(args[0]), as_ledger(args[1])) {
        (Some(n), Some(v)) => {
          try {
            v_const(
              @uplc.const_t_value(),
              @uplc.const_value_ledger(ledger_scale(v, n)),
            )
          } catch {
            _ => v_err("scaleValue :: quantity overflow")
          } noraise {
            v => v
          }
        }
        _ => v_err("scaleValue :: invalid arguments")
      }
    }
    _ => match eval_bls(tag, args) {
      Some(value) => value
      None => v_err("builtin not implemented")
    }
  }
}
