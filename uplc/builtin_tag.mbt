///|
/// UPLC builtin tags. Numeric values are the flat-encoding tags.
#derive(Eq)
pub enum BuiltinTag {
  AddInteger
  SubtractInteger
  MultiplyInteger
  DivideInteger
  QuotientInteger
  RemainderInteger
  ModInteger
  EqualsInteger
  LessThanInteger
  LessThanEqualInteger
  AppendByteString
  ConsByteString
  SliceByteString
  LengthOfByteString
  IndexByteString
  EqualsByteString
  LessThanByteString
  LessThanEqualsByteString
  Sha2256
  Sha3256
  Blake2b256
  VerifyEd25519Signature
  AppendString
  EqualsString
  EncodeUtf8
  DecodeUtf8
  IfThenElse
  ChooseUnit
  Trace
  FstPair
  SndPair
  ChooseList
  MkCons
  HeadList
  TailList
  NullList
  ChooseData
  ConstrData
  MapData
  ListData
  IData
  BData
  UnConstrData
  UnMapData
  UnListData
  UnIData
  UnBData
  EqualsData
  MkPairData
  MkNilData
  MkNilPairData
  SerialiseData
  VerifyEcdsaSecp256k1Signature
  VerifySchnorrSecp256k1Signature
  Bls12381G1Add
  Bls12381G1Neg
  Bls12381G1ScalarMul
  Bls12381G1Equal
  Bls12381G1Compress
  Bls12381G1Uncompress
  Bls12381G1HashToGroup
  Bls12381G2Add
  Bls12381G2Neg
  Bls12381G2ScalarMul
  Bls12381G2Equal
  Bls12381G2Compress
  Bls12381G2Uncompress
  Bls12381G2HashToGroup
  Bls12381MillerLoop
  Bls12381MulMlResult
  Bls12381FinalVerify
  Keccak256
  Blake2b224
  IntegerToByteString
  ByteStringToInteger
  AndByteString
  OrByteString
  XorByteString
  ComplementByteString
  ReadBit
  WriteBits
  ReplicateByte
  ShiftByteString
  RotateByteString
  CountSetBits
  FindFirstSetBit
  Ripemd160
  ExpModInteger
  DropList
  LengthOfArray
  ListToArray
  IndexArray
  Bls12381G1MultiScalarMul
  Bls12381G2MultiScalarMul
  InsertCoin
  LookupCoin
  UnionValue
  ValueContains
  ValueData
  UnValueData
  ScaleValue
}

///|
pub fn builtin_tag_number(tag : BuiltinTag) -> Int32 {
  match tag {
    AddInteger => 0
    SubtractInteger => 1
    MultiplyInteger => 2
    DivideInteger => 3
    QuotientInteger => 4
    RemainderInteger => 5
    ModInteger => 6
    EqualsInteger => 7
    LessThanInteger => 8
    LessThanEqualInteger => 9
    AppendByteString => 10
    ConsByteString => 11
    SliceByteString => 12
    LengthOfByteString => 13
    IndexByteString => 14
    EqualsByteString => 15
    LessThanByteString => 16
    LessThanEqualsByteString => 17
    Sha2256 => 18
    Sha3256 => 19
    Blake2b256 => 20
    VerifyEd25519Signature => 21
    AppendString => 22
    EqualsString => 23
    EncodeUtf8 => 24
    DecodeUtf8 => 25
    IfThenElse => 26
    ChooseUnit => 27
    Trace => 28
    FstPair => 29
    SndPair => 30
    ChooseList => 31
    MkCons => 32
    HeadList => 33
    TailList => 34
    NullList => 35
    ChooseData => 36
    ConstrData => 37
    MapData => 38
    ListData => 39
    IData => 40
    BData => 41
    UnConstrData => 42
    UnMapData => 43
    UnListData => 44
    UnIData => 45
    UnBData => 46
    EqualsData => 47
    MkPairData => 48
    MkNilData => 49
    MkNilPairData => 50
    SerialiseData => 51
    VerifyEcdsaSecp256k1Signature => 52
    VerifySchnorrSecp256k1Signature => 53
    Bls12381G1Add => 54
    Bls12381G1Neg => 55
    Bls12381G1ScalarMul => 56
    Bls12381G1Equal => 57
    Bls12381G1Compress => 58
    Bls12381G1Uncompress => 59
    Bls12381G1HashToGroup => 60
    Bls12381G2Add => 61
    Bls12381G2Neg => 62
    Bls12381G2ScalarMul => 63
    Bls12381G2Equal => 64
    Bls12381G2Compress => 65
    Bls12381G2Uncompress => 66
    Bls12381G2HashToGroup => 67
    Bls12381MillerLoop => 68
    Bls12381MulMlResult => 69
    Bls12381FinalVerify => 70
    Keccak256 => 71
    Blake2b224 => 72
    IntegerToByteString => 73
    ByteStringToInteger => 74
    AndByteString => 75
    OrByteString => 76
    XorByteString => 77
    ComplementByteString => 78
    ReadBit => 79
    WriteBits => 80
    ReplicateByte => 81
    ShiftByteString => 82
    RotateByteString => 83
    CountSetBits => 84
    FindFirstSetBit => 85
    Ripemd160 => 86
    ExpModInteger => 87
    DropList => 88
    LengthOfArray => 89
    ListToArray => 90
    IndexArray => 91
    Bls12381G1MultiScalarMul => 92
    Bls12381G2MultiScalarMul => 93
    InsertCoin => 94
    LookupCoin => 95
    UnionValue => 96
    ValueContains => 97
    ValueData => 98
    UnValueData => 99
    ScaleValue => 100
  }
}

///|
pub fn builtin_tag_from_number(n : Int32) -> BuiltinTag? {
  match n {
    0 => Some(AddInteger)
    1 => Some(SubtractInteger)
    2 => Some(MultiplyInteger)
    3 => Some(DivideInteger)
    4 => Some(QuotientInteger)
    5 => Some(RemainderInteger)
    6 => Some(ModInteger)
    7 => Some(EqualsInteger)
    8 => Some(LessThanInteger)
    9 => Some(LessThanEqualInteger)
    10 => Some(AppendByteString)
    11 => Some(ConsByteString)
    12 => Some(SliceByteString)
    13 => Some(LengthOfByteString)
    14 => Some(IndexByteString)
    15 => Some(EqualsByteString)
    16 => Some(LessThanByteString)
    17 => Some(LessThanEqualsByteString)
    18 => Some(Sha2256)
    19 => Some(Sha3256)
    20 => Some(Blake2b256)
    21 => Some(VerifyEd25519Signature)
    22 => Some(AppendString)
    23 => Some(EqualsString)
    24 => Some(EncodeUtf8)
    25 => Some(DecodeUtf8)
    26 => Some(IfThenElse)
    27 => Some(ChooseUnit)
    28 => Some(Trace)
    29 => Some(FstPair)
    30 => Some(SndPair)
    31 => Some(ChooseList)
    32 => Some(MkCons)
    33 => Some(HeadList)
    34 => Some(TailList)
    35 => Some(NullList)
    36 => Some(ChooseData)
    37 => Some(ConstrData)
    38 => Some(MapData)
    39 => Some(ListData)
    40 => Some(IData)
    41 => Some(BData)
    42 => Some(UnConstrData)
    43 => Some(UnMapData)
    44 => Some(UnListData)
    45 => Some(UnIData)
    46 => Some(UnBData)
    47 => Some(EqualsData)
    48 => Some(MkPairData)
    49 => Some(MkNilData)
    50 => Some(MkNilPairData)
    51 => Some(SerialiseData)
    52 => Some(VerifyEcdsaSecp256k1Signature)
    53 => Some(VerifySchnorrSecp256k1Signature)
    54 => Some(Bls12381G1Add)
    55 => Some(Bls12381G1Neg)
    56 => Some(Bls12381G1ScalarMul)
    57 => Some(Bls12381G1Equal)
    58 => Some(Bls12381G1Compress)
    59 => Some(Bls12381G1Uncompress)
    60 => Some(Bls12381G1HashToGroup)
    61 => Some(Bls12381G2Add)
    62 => Some(Bls12381G2Neg)
    63 => Some(Bls12381G2ScalarMul)
    64 => Some(Bls12381G2Equal)
    65 => Some(Bls12381G2Compress)
    66 => Some(Bls12381G2Uncompress)
    67 => Some(Bls12381G2HashToGroup)
    68 => Some(Bls12381MillerLoop)
    69 => Some(Bls12381MulMlResult)
    70 => Some(Bls12381FinalVerify)
    71 => Some(Keccak256)
    72 => Some(Blake2b224)
    73 => Some(IntegerToByteString)
    74 => Some(ByteStringToInteger)
    75 => Some(AndByteString)
    76 => Some(OrByteString)
    77 => Some(XorByteString)
    78 => Some(ComplementByteString)
    79 => Some(ReadBit)
    80 => Some(WriteBits)
    81 => Some(ReplicateByte)
    82 => Some(ShiftByteString)
    83 => Some(RotateByteString)
    84 => Some(CountSetBits)
    85 => Some(FindFirstSetBit)
    86 => Some(Ripemd160)
    87 => Some(ExpModInteger)
    88 => Some(DropList)
    89 => Some(LengthOfArray)
    90 => Some(ListToArray)
    91 => Some(IndexArray)
    92 => Some(Bls12381G1MultiScalarMul)
    93 => Some(Bls12381G2MultiScalarMul)
    94 => Some(InsertCoin)
    95 => Some(LookupCoin)
    96 => Some(UnionValue)
    97 => Some(ValueContains)
    98 => Some(ValueData)
    99 => Some(UnValueData)
    100 => Some(ScaleValue)
    _ => None
  }
}

///|
pub fn builtin_tag_to_string(tag : BuiltinTag) -> String {
  match tag {
    AddInteger => "addInteger"
    SubtractInteger => "subtractInteger"
    MultiplyInteger => "multiplyInteger"
    DivideInteger => "divideInteger"
    QuotientInteger => "quotientInteger"
    RemainderInteger => "remainderInteger"
    ModInteger => "modInteger"
    EqualsInteger => "equalsInteger"
    LessThanInteger => "lessThanInteger"
    LessThanEqualInteger => "lessThanEqualInteger"
    AppendByteString => "appendByteString"
    ConsByteString => "consByteString"
    SliceByteString => "sliceByteString"
    LengthOfByteString => "lengthOfByteString"
    IndexByteString => "indexByteString"
    EqualsByteString => "equalsByteString"
    LessThanByteString => "lessThanByteString"
    LessThanEqualsByteString => "lessThanEqualsByteString"
    Sha2256 => "sha2_256"
    Sha3256 => "sha3_256"
    Blake2b256 => "blake2b_256"
    VerifyEd25519Signature => "verifyEd25519Signature"
    AppendString => "appendString"
    EqualsString => "equalsString"
    EncodeUtf8 => "encodeUtf8"
    DecodeUtf8 => "decodeUtf8"
    IfThenElse => "ifThenElse"
    ChooseUnit => "chooseUnit"
    Trace => "trace"
    FstPair => "fstPair"
    SndPair => "sndPair"
    ChooseList => "chooseList"
    MkCons => "mkCons"
    HeadList => "headList"
    TailList => "tailList"
    NullList => "nullList"
    ChooseData => "chooseData"
    ConstrData => "constrData"
    MapData => "mapData"
    ListData => "listData"
    IData => "iData"
    BData => "bData"
    UnConstrData => "unConstrData"
    UnMapData => "unMapData"
    UnListData => "unListData"
    UnIData => "unIData"
    UnBData => "unBData"
    EqualsData => "equalsData"
    MkPairData => "mkPairData"
    MkNilData => "mkNilData"
    MkNilPairData => "mkNilPairData"
    SerialiseData => "serialiseData"
    VerifyEcdsaSecp256k1Signature => "verifyEcdsaSecp256k1Signature"
    VerifySchnorrSecp256k1Signature => "verifySchnorrSecp256k1Signature"
    Bls12381G1Add => "bls12_381_G1_add"
    Bls12381G1Neg => "bls12_381_G1_neg"
    Bls12381G1ScalarMul => "bls12_381_G1_scalarMul"
    Bls12381G1Equal => "bls12_381_G1_equal"
    Bls12381G1Compress => "bls12_381_G1_compress"
    Bls12381G1Uncompress => "bls12_381_G1_uncompress"
    Bls12381G1HashToGroup => "bls12_381_G1_hashToGroup"
    Bls12381G2Add => "bls12_381_G2_add"
    Bls12381G2Neg => "bls12_381_G2_neg"
    Bls12381G2ScalarMul => "bls12_381_G2_scalarMul"
    Bls12381G2Equal => "bls12_381_G2_equal"
    Bls12381G2Compress => "bls12_381_G2_compress"
    Bls12381G2Uncompress => "bls12_381_G2_uncompress"
    Bls12381G2HashToGroup => "bls12_381_G2_hashToGroup"
    Bls12381MillerLoop => "bls12_381_millerLoop"
    Bls12381MulMlResult => "bls12_381_mulMlResult"
    Bls12381FinalVerify => "bls12_381_finalVerify"
    Keccak256 => "keccak_256"
    Blake2b224 => "blake2b_224"
    IntegerToByteString => "integerToByteString"
    ByteStringToInteger => "byteStringToInteger"
    AndByteString => "andByteString"
    OrByteString => "orByteString"
    XorByteString => "xorByteString"
    ComplementByteString => "complementByteString"
    ReadBit => "readBit"
    WriteBits => "writeBits"
    ReplicateByte => "replicateByte"
    ShiftByteString => "shiftByteString"
    RotateByteString => "rotateByteString"
    CountSetBits => "countSetBits"
    FindFirstSetBit => "findFirstSetBit"
    Ripemd160 => "ripemd_160"
    ExpModInteger => "expModInteger"
    DropList => "dropList"
    LengthOfArray => "lengthOfArray"
    ListToArray => "listToArray"
    IndexArray => "indexArray"
    Bls12381G1MultiScalarMul => "bls12_381_G1_multiScalarMul"
    Bls12381G2MultiScalarMul => "bls12_381_G2_multiScalarMul"
    InsertCoin => "insertCoin"
    LookupCoin => "lookupCoin"
    UnionValue => "unionValue"
    ValueContains => "valueContains"
    ValueData => "valueData"
    UnValueData => "unValueData"
    ScaleValue => "scaleValue"
  }
}

///|
pub fn builtin_tag_from_string(s : String) -> BuiltinTag? {
  match s.trim() {
    "addInteger" => Some(AddInteger)
    "subtractInteger" => Some(SubtractInteger)
    "multiplyInteger" => Some(MultiplyInteger)
    "divideInteger" => Some(DivideInteger)
    "quotientInteger" => Some(QuotientInteger)
    "remainderInteger" => Some(RemainderInteger)
    "modInteger" => Some(ModInteger)
    "equalsInteger" => Some(EqualsInteger)
    "lessThanInteger" => Some(LessThanInteger)
    "lessThanEqualInteger" => Some(LessThanEqualInteger)
    "appendByteString" => Some(AppendByteString)
    "consByteString" => Some(ConsByteString)
    "sliceByteString" => Some(SliceByteString)
    "lengthOfByteString" => Some(LengthOfByteString)
    "indexByteString" => Some(IndexByteString)
    "equalsByteString" => Some(EqualsByteString)
    "lessThanByteString" => Some(LessThanByteString)
    "lessThanEqualsByteString" => Some(LessThanEqualsByteString)
    "sha2_256" => Some(Sha2256)
    "sha3_256" => Some(Sha3256)
    "blake2b_256" => Some(Blake2b256)
    "verifyEd25519Signature" => Some(VerifyEd25519Signature)
    "appendString" => Some(AppendString)
    "equalsString" => Some(EqualsString)
    "encodeUtf8" => Some(EncodeUtf8)
    "decodeUtf8" => Some(DecodeUtf8)
    "ifThenElse" => Some(IfThenElse)
    "chooseUnit" => Some(ChooseUnit)
    "trace" => Some(Trace)
    "fstPair" => Some(FstPair)
    "sndPair" => Some(SndPair)
    "chooseList" => Some(ChooseList)
    "mkCons" => Some(MkCons)
    "headList" => Some(HeadList)
    "tailList" => Some(TailList)
    "nullList" => Some(NullList)
    "chooseData" => Some(ChooseData)
    "constrData" => Some(ConstrData)
    "mapData" => Some(MapData)
    "listData" => Some(ListData)
    "iData" => Some(IData)
    "bData" => Some(BData)
    "unConstrData" => Some(UnConstrData)
    "unMapData" => Some(UnMapData)
    "unListData" => Some(UnListData)
    "unIData" => Some(UnIData)
    "unBData" => Some(UnBData)
    "equalsData" => Some(EqualsData)
    "mkPairData" => Some(MkPairData)
    "mkNilData" => Some(MkNilData)
    "mkNilPairData" => Some(MkNilPairData)
    "serialiseData" => Some(SerialiseData)
    "verifyEcdsaSecp256k1Signature" => Some(VerifyEcdsaSecp256k1Signature)
    "verifySchnorrSecp256k1Signature" => Some(VerifySchnorrSecp256k1Signature)
    "bls12_381_G1_add" => Some(Bls12381G1Add)
    "bls12_381_G1_neg" => Some(Bls12381G1Neg)
    "bls12_381_G1_scalarMul" => Some(Bls12381G1ScalarMul)
    "bls12_381_G1_equal" => Some(Bls12381G1Equal)
    "bls12_381_G1_compress" => Some(Bls12381G1Compress)
    "bls12_381_G1_uncompress" => Some(Bls12381G1Uncompress)
    "bls12_381_G1_hashToGroup" => Some(Bls12381G1HashToGroup)
    "bls12_381_G2_add" => Some(Bls12381G2Add)
    "bls12_381_G2_neg" => Some(Bls12381G2Neg)
    "bls12_381_G2_scalarMul" => Some(Bls12381G2ScalarMul)
    "bls12_381_G2_equal" => Some(Bls12381G2Equal)
    "bls12_381_G2_compress" => Some(Bls12381G2Compress)
    "bls12_381_G2_uncompress" => Some(Bls12381G2Uncompress)
    "bls12_381_G2_hashToGroup" => Some(Bls12381G2HashToGroup)
    "bls12_381_millerLoop" => Some(Bls12381MillerLoop)
    "bls12_381_mulMlResult" => Some(Bls12381MulMlResult)
    "bls12_381_finalVerify" => Some(Bls12381FinalVerify)
    "keccak_256" => Some(Keccak256)
    "blake2b_224" => Some(Blake2b224)
    "integerToByteString" => Some(IntegerToByteString)
    "byteStringToInteger" => Some(ByteStringToInteger)
    "andByteString" => Some(AndByteString)
    "orByteString" => Some(OrByteString)
    "xorByteString" => Some(XorByteString)
    "complementByteString" => Some(ComplementByteString)
    "readBit" => Some(ReadBit)
    "writeBits" => Some(WriteBits)
    "replicateByte" => Some(ReplicateByte)
    "shiftByteString" => Some(ShiftByteString)
    "rotateByteString" => Some(RotateByteString)
    "countSetBits" => Some(CountSetBits)
    "findFirstSetBit" => Some(FindFirstSetBit)
    "ripemd_160" => Some(Ripemd160)
    "expModInteger" => Some(ExpModInteger)
    "dropList" => Some(DropList)
    "lengthOfArray" => Some(LengthOfArray)
    "listToArray" => Some(ListToArray)
    "indexArray" => Some(IndexArray)
    "bls12_381_G1_multiScalarMul" => Some(Bls12381G1MultiScalarMul)
    "bls12_381_G2_multiScalarMul" => Some(Bls12381G2MultiScalarMul)
    "insertCoin" => Some(InsertCoin)
    "lookupCoin" => Some(LookupCoin)
    "unionValue" => Some(UnionValue)
    "valueContains" => Some(ValueContains)
    "valueData" => Some(ValueData)
    "unValueData" => Some(UnValueData)
    "scaleValue" => Some(ScaleValue)
    "lessThanEqualsInteger" => Some(LessThanEqualInteger)
    _ => None
  }
}

///|
pub fn builtin_tag_n_required_forces(tag : BuiltinTag) -> Int32 {
  match tag {
    AddInteger => 0
    SubtractInteger => 0
    MultiplyInteger => 0
    DivideInteger => 0
    QuotientInteger => 0
    RemainderInteger => 0
    ModInteger => 0
    EqualsInteger => 0
    LessThanInteger => 0
    LessThanEqualInteger => 0
    AppendByteString => 0
    ConsByteString => 0
    SliceByteString => 0
    LengthOfByteString => 0
    IndexByteString => 0
    EqualsByteString => 0
    LessThanByteString => 0
    LessThanEqualsByteString => 0
    Sha2256 => 0
    Sha3256 => 0
    Blake2b256 => 0
    VerifyEd25519Signature => 0
    AppendString => 0
    EqualsString => 0
    EncodeUtf8 => 0
    DecodeUtf8 => 0
    IfThenElse => 1
    ChooseUnit => 1
    Trace => 1
    FstPair => 2
    SndPair => 2
    ChooseList => 2
    MkCons => 1
    HeadList => 1
    TailList => 1
    NullList => 1
    ChooseData => 1
    ConstrData => 0
    MapData => 0
    ListData => 0
    IData => 0
    BData => 0
    UnConstrData => 0
    UnMapData => 0
    UnListData => 0
    UnIData => 0
    UnBData => 0
    EqualsData => 0
    MkPairData => 0
    MkNilData => 0
    MkNilPairData => 0
    SerialiseData => 0
    VerifyEcdsaSecp256k1Signature => 0
    VerifySchnorrSecp256k1Signature => 0
    Bls12381G1Add => 0
    Bls12381G1Neg => 0
    Bls12381G1ScalarMul => 0
    Bls12381G1Equal => 0
    Bls12381G1Compress => 0
    Bls12381G1Uncompress => 0
    Bls12381G1HashToGroup => 0
    Bls12381G2Add => 0
    Bls12381G2Neg => 0
    Bls12381G2ScalarMul => 0
    Bls12381G2Equal => 0
    Bls12381G2Compress => 0
    Bls12381G2Uncompress => 0
    Bls12381G2HashToGroup => 0
    Bls12381MillerLoop => 0
    Bls12381MulMlResult => 0
    Bls12381FinalVerify => 0
    Keccak256 => 0
    Blake2b224 => 0
    IntegerToByteString => 0
    ByteStringToInteger => 0
    AndByteString => 0
    OrByteString => 0
    XorByteString => 0
    ComplementByteString => 0
    ReadBit => 0
    WriteBits => 0
    ReplicateByte => 0
    ShiftByteString => 0
    RotateByteString => 0
    CountSetBits => 0
    FindFirstSetBit => 0
    Ripemd160 => 0
    ExpModInteger => 0
    DropList => 1
    LengthOfArray => 1
    ListToArray => 1
    IndexArray => 1
    Bls12381G1MultiScalarMul => 0
    Bls12381G2MultiScalarMul => 0
    InsertCoin => 0
    LookupCoin => 0
    UnionValue => 0
    ValueContains => 0
    ValueData => 0
    UnValueData => 0
    ScaleValue => 0
  }
}
