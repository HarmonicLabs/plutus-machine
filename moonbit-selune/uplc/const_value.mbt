///|
/// A UPLC constant value. BLS values stay as their compressed/uncompressed
/// bytes until the BLS builtins land; `MlResult` is never encoded in flat.
pub enum ConstValue {
  Int(BigInt)
  ByteStr(Bytes)
  Str(String)
  Unit
  Bool(Bool)
  List(Array[ConstValue])
  Pair(ConstValue, ConstValue)
  Data(@data.Data)
  BlsG1(Bytes)
  BlsG2(Bytes)
  BlsMl(Bytes)
  Array(Array[ConstValue])
  Value(@data.LedgerValue)
}

///|
pub struct Constant {
  ty : ConstType
  value : ConstValue
}

///|
pub fn constant(ty : ConstType, value : ConstValue) -> Constant {
  { ty: ty, value: value }
}

///|
pub fn Constant::ty(self : Constant) -> ConstType {
  self.ty
}

///|
pub fn Constant::value(self : Constant) -> ConstValue {
  self.value
}

///|
pub fn const_value_list(values : Array[ConstValue]) -> ConstValue {
  List(values)
}

///|
pub fn const_value_pair(fst : ConstValue, snd : ConstValue) -> ConstValue {
  Pair(fst, snd)
}

///|
pub fn const_value_int(n : BigInt) -> ConstValue {
  Int(n)
}

///|
pub fn const_value_bool(b : Bool) -> ConstValue {
  Bool(b)
}

///|
pub fn const_value_unit() -> ConstValue {
  Unit
}

///|
pub fn const_value_bytes(bytes : Bytes) -> ConstValue {
  ByteStr(bytes)
}

///|
pub fn const_value_str(s : String) -> ConstValue {
  Str(s)
}

///|
pub fn const_value_data(data : @data.Data) -> ConstValue {
  Data(data)
}

///|
pub fn const_value_array(values : Array[ConstValue]) -> ConstValue {
  Array(values)
}

///|
pub fn const_value_ledger(value : @data.LedgerValue) -> ConstValue {
  Value(value)
}

///|
pub fn const_value_bls_ml(bytes : Bytes) -> ConstValue {
  BlsMl(bytes)
}

