///|
/// Builtin cost specifications generated from the conformance cost model.
pub enum CostSpec {
  FixedCost(BigInt)
  Linear1(BigInt, BigInt)
  Linear2InX(BigInt, BigInt)
  Linear2InY(BigInt, BigInt)
  Linear2InBothAdd(BigInt, BigInt)
  Linear2InBothSub(BigInt, BigInt, BigInt)
  Linear2InBothMult(BigInt, BigInt)
  Linear2InMin(BigInt, BigInt)
  Linear2InMax(BigInt, BigInt)
  LinearOnEqualXY(BigInt, BigInt, BigInt)
  Linear3InX(BigInt, BigInt)
  Linear3InY(BigInt, BigInt)
  Linear3InZ(BigInt, BigInt)
  Linear3InYAndZ(BigInt, BigInt, BigInt)
  Linear3InMaxYZ(BigInt, BigInt)
  Quadratic3InZ(BigInt, BigInt, BigInt)
  Quadratic2InY(BigInt, BigInt, BigInt)
  ConstYOrLinearZ(BigInt, BigInt)
  ConstMinOrQuadratic2InXY(
    BigInt,
    BigInt,
    BigInt,
    BigInt,
    BigInt,
    BigInt,
    BigInt,
    BigInt,
  )
  Quadratic1(BigInt, BigInt, BigInt)
  WithInteraction(BigInt, BigInt, BigInt, BigInt)
  ExpModCost(BigInt, BigInt, BigInt)
}

///|
pub struct BuiltinCost {
  cpu : CostSpec
  mem : CostSpec
}

///|
pub fn builtin_costs(tag : @uplc.BuiltinTag) -> BuiltinCost {
  match tag {
    @uplc.BuiltinTag::AddInteger =>
      { cpu: Linear2InMax(100788N, 420N), mem: Linear2InMax(1N, 1N), }
    @uplc.BuiltinTag::SubtractInteger =>
      { cpu: Linear2InMax(100788N, 420N), mem: Linear2InMax(1N, 1N), }
    @uplc.BuiltinTag::MultiplyInteger =>
      { cpu: Linear2InBothMult(90434N, 519N), mem: Linear2InBothAdd(0N, 1N), }
    @uplc.BuiltinTag::DivideInteger =>
      {
        cpu: ConstMinOrQuadratic2InXY(
          85848N,
          85848N,
          123203N,
          7305N,
          -900N,
          1716N,
          549N,
          57N,
        ),
        mem: Linear2InBothSub(0N, 1N, 1N),
      }
    @uplc.BuiltinTag::QuotientInteger =>
      {
        cpu: ConstMinOrQuadratic2InXY(
          85848N,
          85848N,
          123203N,
          7305N,
          -900N,
          1716N,
          549N,
          57N,
        ),
        mem: Linear2InBothSub(0N, 1N, 1N),
      }
    @uplc.BuiltinTag::RemainderInteger =>
      {
        cpu: ConstMinOrQuadratic2InXY(
          85848N,
          85848N,
          123203N,
          7305N,
          -900N,
          1716N,
          549N,
          57N,
        ),
        mem: Linear2InY(0N, 1N),
      }
    @uplc.BuiltinTag::ModInteger =>
      {
        cpu: ConstMinOrQuadratic2InXY(
          85848N,
          85848N,
          123203N,
          7305N,
          -900N,
          1716N,
          549N,
          57N,
        ),
        mem: Linear2InY(0N, 1N),
      }
    @uplc.BuiltinTag::EqualsInteger =>
      { cpu: Linear2InMin(51775N, 558N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::LessThanInteger =>
      { cpu: Linear2InMin(44749N, 541N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::LessThanEqualInteger =>
      { cpu: Linear2InMin(43285N, 552N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::AppendByteString =>
      { cpu: Linear2InBothAdd(1000N, 173N), mem: Linear2InBothAdd(0N, 1N), }
    @uplc.BuiltinTag::ConsByteString =>
      { cpu: Linear2InY(72010N, 178N), mem: Linear2InBothAdd(0N, 1N), }
    @uplc.BuiltinTag::SliceByteString =>
      { cpu: Linear3InZ(20467N, 1N), mem: Linear3InZ(4N, 0N), }
    @uplc.BuiltinTag::LengthOfByteString =>
      { cpu: FixedCost(22100N), mem: FixedCost(10N), }
    @uplc.BuiltinTag::IndexByteString =>
      { cpu: FixedCost(13169N), mem: FixedCost(4N), }
    @uplc.BuiltinTag::EqualsByteString =>
      { cpu: LinearOnEqualXY(29498N, 38N, 24548N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::LessThanByteString =>
      { cpu: Linear2InMin(28999N, 74N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::LessThanEqualsByteString =>
      { cpu: Linear2InMin(28999N, 74N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::Sha2256 =>
      { cpu: Linear1(270652N, 22588N), mem: FixedCost(4N), }
    @uplc.BuiltinTag::Sha3256 =>
      { cpu: Linear1(1457325N, 64566N), mem: FixedCost(4N), }
    @uplc.BuiltinTag::Blake2b256 =>
      { cpu: Linear1(201305N, 8356N), mem: FixedCost(4N), }
    @uplc.BuiltinTag::VerifyEd25519Signature =>
      { cpu: Linear3InY(53384111N, 14333N), mem: FixedCost(10N), }
    @uplc.BuiltinTag::AppendString =>
      { cpu: Linear2InBothAdd(1000N, 59957N), mem: Linear2InBothAdd(4N, 1N), }
    @uplc.BuiltinTag::EqualsString =>
      { cpu: LinearOnEqualXY(1000N, 60594N, 39184N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::EncodeUtf8 =>
      { cpu: Linear1(1000N, 42921N), mem: Linear1(4N, 2N), }
    @uplc.BuiltinTag::DecodeUtf8 =>
      { cpu: Linear1(91189N, 769N), mem: Linear1(4N, 2N), }
    @uplc.BuiltinTag::IfThenElse =>
      { cpu: FixedCost(76049N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::ChooseUnit =>
      { cpu: FixedCost(61462N), mem: FixedCost(4N), }
    @uplc.BuiltinTag::Trace => { cpu: FixedCost(59498N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::FstPair =>
      { cpu: FixedCost(141895N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::SndPair =>
      { cpu: FixedCost(141992N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::ChooseList =>
      { cpu: FixedCost(132994N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::MkCons => { cpu: FixedCost(72362N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::HeadList =>
      { cpu: FixedCost(83150N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::TailList =>
      { cpu: FixedCost(81663N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::NullList =>
      { cpu: FixedCost(74433N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::ChooseData =>
      { cpu: FixedCost(94375N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::ConstrData =>
      { cpu: FixedCost(22151N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::MapData =>
      { cpu: FixedCost(68246N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::ListData =>
      { cpu: FixedCost(33852N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::IData => { cpu: FixedCost(15299N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::BData => { cpu: FixedCost(11183N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::UnConstrData =>
      { cpu: FixedCost(24588N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::UnMapData =>
      { cpu: FixedCost(24623N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::UnListData =>
      { cpu: FixedCost(25933N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::UnIData =>
      { cpu: FixedCost(20744N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::UnBData =>
      { cpu: FixedCost(20142N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::EqualsData =>
      { cpu: Linear2InMin(898148N, 27279N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::MkPairData =>
      { cpu: FixedCost(11546N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::MkNilData =>
      { cpu: FixedCost(7243N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::MkNilPairData =>
      { cpu: FixedCost(7391N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::SerialiseData =>
      { cpu: Linear1(955506N, 213312N), mem: Linear1(0N, 2N), }
    @uplc.BuiltinTag::VerifyEcdsaSecp256k1Signature =>
      { cpu: FixedCost(43053543N), mem: FixedCost(10N), }
    @uplc.BuiltinTag::VerifySchnorrSecp256k1Signature =>
      { cpu: Linear3InY(43574283N, 26308N), mem: FixedCost(10N), }
    @uplc.BuiltinTag::Bls12381G1Add =>
      { cpu: FixedCost(962335N), mem: FixedCost(18N), }
    @uplc.BuiltinTag::Bls12381G1Neg =>
      { cpu: FixedCost(267929N), mem: FixedCost(18N), }
    @uplc.BuiltinTag::Bls12381G1ScalarMul =>
      { cpu: Linear2InX(76433006N, 8868N), mem: FixedCost(18N), }
    @uplc.BuiltinTag::Bls12381G1Equal =>
      { cpu: FixedCost(442008N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::Bls12381G1Compress =>
      { cpu: FixedCost(2780678N), mem: FixedCost(6N), }
    @uplc.BuiltinTag::Bls12381G1Uncompress =>
      { cpu: FixedCost(52948122N), mem: FixedCost(18N), }
    @uplc.BuiltinTag::Bls12381G1HashToGroup =>
      { cpu: Linear2InX(52538055N, 3756N), mem: FixedCost(18N), }
    @uplc.BuiltinTag::Bls12381G2Add =>
      { cpu: FixedCost(1995836N), mem: FixedCost(36N), }
    @uplc.BuiltinTag::Bls12381G2Neg =>
      { cpu: FixedCost(284546N), mem: FixedCost(36N), }
    @uplc.BuiltinTag::Bls12381G2ScalarMul =>
      { cpu: Linear2InX(158221314N, 26549N), mem: FixedCost(36N), }
    @uplc.BuiltinTag::Bls12381G2Equal =>
      { cpu: FixedCost(901022N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::Bls12381G2Compress =>
      { cpu: FixedCost(3227919N), mem: FixedCost(12N), }
    @uplc.BuiltinTag::Bls12381G2Uncompress =>
      { cpu: FixedCost(74698472N), mem: FixedCost(36N), }
    @uplc.BuiltinTag::Bls12381G2HashToGroup =>
      { cpu: Linear2InX(166917843N, 4307N), mem: FixedCost(36N), }
    @uplc.BuiltinTag::Bls12381MillerLoop =>
      { cpu: FixedCost(254006273N), mem: FixedCost(72N), }
    @uplc.BuiltinTag::Bls12381MulMlResult =>
      { cpu: FixedCost(2174038N), mem: FixedCost(72N), }
    @uplc.BuiltinTag::Bls12381FinalVerify =>
      { cpu: FixedCost(333849714N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::Keccak256 =>
      { cpu: Linear1(2261318N, 64571N), mem: FixedCost(4N), }
    @uplc.BuiltinTag::Blake2b224 =>
      { cpu: Linear1(207616N, 8310N), mem: FixedCost(4N), }
    @uplc.BuiltinTag::IntegerToByteString =>
      {
        cpu: Quadratic3InZ(1293828N, 28716N, 63N),
        mem: ConstYOrLinearZ(0N, 1N),
      }
    @uplc.BuiltinTag::ByteStringToInteger =>
      { cpu: Quadratic2InY(1006041N, 43623N, 251N), mem: Linear2InY(0N, 1N), }
    @uplc.BuiltinTag::AndByteString =>
      { cpu: Linear3InYAndZ(100181N, 726N, 719N), mem: Linear3InMaxYZ(0N, 1N), }
    @uplc.BuiltinTag::OrByteString =>
      { cpu: Linear3InYAndZ(100181N, 726N, 719N), mem: Linear3InMaxYZ(0N, 1N), }
    @uplc.BuiltinTag::XorByteString =>
      { cpu: Linear3InYAndZ(100181N, 726N, 719N), mem: Linear3InMaxYZ(0N, 1N), }
    @uplc.BuiltinTag::ComplementByteString =>
      { cpu: Linear1(107878N, 680N), mem: Linear1(0N, 1N), }
    @uplc.BuiltinTag::ReadBit => { cpu: FixedCost(95336N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::WriteBits =>
      { cpu: Linear3InY(281145N, 18848N), mem: Linear3InX(0N, 1N), }
    @uplc.BuiltinTag::ReplicateByte =>
      { cpu: Linear2InX(180194N, 159N), mem: Linear2InX(1N, 1N), }
    @uplc.BuiltinTag::ShiftByteString =>
      { cpu: Linear2InX(158519N, 8942N), mem: Linear2InX(0N, 1N), }
    @uplc.BuiltinTag::RotateByteString =>
      { cpu: Linear2InX(159378N, 8813N), mem: Linear2InX(0N, 1N), }
    @uplc.BuiltinTag::CountSetBits =>
      { cpu: Linear1(107490N, 3298N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::FindFirstSetBit =>
      { cpu: Linear1(106057N, 655N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::Ripemd160 =>
      { cpu: Linear1(1964219N, 24520N), mem: FixedCost(3N), }
    @uplc.BuiltinTag::ExpModInteger =>
      { cpu: ExpModCost(607153N, 231697N, 53144N), mem: Linear3InZ(0N, 1N), }
    @uplc.BuiltinTag::DropList =>
      { cpu: Linear2InX(116711N, 1957N), mem: FixedCost(4N), }
    @uplc.BuiltinTag::LengthOfArray =>
      { cpu: FixedCost(231883N), mem: FixedCost(10N), }
    @uplc.BuiltinTag::ListToArray =>
      { cpu: Linear1(1000N, 24838N), mem: Linear1(7N, 1N), }
    @uplc.BuiltinTag::IndexArray =>
      { cpu: FixedCost(232010N), mem: FixedCost(32N), }
    @uplc.BuiltinTag::Bls12381G1MultiScalarMul =>
      { cpu: Linear2InX(321837444N, 25087669N), mem: FixedCost(18N), }
    @uplc.BuiltinTag::Bls12381G2MultiScalarMul =>
      { cpu: Linear2InX(617887431N, 67302824N), mem: FixedCost(36N), }
    @uplc.BuiltinTag::InsertCoin =>
      { cpu: Linear1(356924N, 18413N), mem: Linear1(45N, 21N), }
    @uplc.BuiltinTag::LookupCoin =>
      { cpu: Linear3InZ(219951N, 9444N), mem: FixedCost(1N), }
    @uplc.BuiltinTag::UnionValue =>
      {
        cpu: WithInteraction(1000N, 172116N, 183150N, 6N),
        mem: Linear2InBothAdd(24N, 21N),
      }
    @uplc.BuiltinTag::ValueContains =>
      {
        cpu: ConstMinOrQuadratic2InXY(
          213283N, 0N, 618401N, 28258N, 0N, 1998N, 0N, 0N,
        ),
        mem: FixedCost(1N),
      }
    @uplc.BuiltinTag::ValueData =>
      { cpu: Linear1(199604N, 39211N), mem: Linear1(2N, 22N), }
    @uplc.BuiltinTag::UnValueData =>
      { cpu: Quadratic1(1000N, 204904N, 1N), mem: Linear1(11N, 1N), }
    @uplc.BuiltinTag::ScaleValue =>
      { cpu: Linear2InY(1000N, 277577N), mem: Linear2InY(12N, 21N), }
  }
}
