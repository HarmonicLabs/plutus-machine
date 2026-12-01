///|
/// A ledger `Value`: an array of policies, each with its token entries.
pub type LedgerValue = Array[(Bytes, Array[(Bytes, BigInt)])]

///|
/// Plutus `Data` tree. The CBOR encoder/decoder lands in the data phase.
pub enum Data {
  Constr(BigInt, Array[Data])
  Map(Array[(Data, Data)])
  List(Array[Data])
  I(BigInt)
  B(Bytes)
}

///|
pub fn data_constr(index : BigInt, fields : Array[Data]) -> Data {
  Constr(index, fields)
}

///|
pub fn data_map(entries : Array[(Data, Data)]) -> Data {
  Map(entries)
}

///|
pub fn data_list(elements : Array[Data]) -> Data {
  List(elements)
}

///|
pub fn data_i(n : BigInt) -> Data {
  I(n)
}

///|
pub fn data_b(bytes : Bytes) -> Data {
  B(bytes)
}

///|
/// Constructor tag of a `Data` node (the order used by `chooseData`).
pub fn data_tag(data : Data) -> Int32 {
  match data {
    Constr(_, _) => 0
    Map(_) => 1
    List(_) => 2
    I(_) => 3
    B(_) => 4
  }
}
