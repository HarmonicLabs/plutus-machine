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
pub fn const_value_bls_ml(bytes : Bytes) -> ConstValue {
  BlsMl(bytes)
}
