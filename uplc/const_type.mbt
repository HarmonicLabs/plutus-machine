///|
/// Constant type tags. `7` is the internal type-application tag and is never
/// stored in a well-formed `ConstType`.
#derive(Eq)
pub enum ConstTyTag {
  Int
  ByteStr
  Str
  Unit
  Bool
  List
  Pair
  Data
  BlsG1
  BlsG2
  BlsMl
  Value
  Array
}

///|
/// A constant type is the flat tag sequence used by the TypeScript package:
/// `list` and `array` take one following type, `pair` takes two.
pub type ConstType = Array[ConstTyTag]

///|
pub fn const_ty_tag_number(tag : ConstTyTag) -> Int32 {
  match tag {
    Int => 0
    ByteStr => 1
    Str => 2
    Unit => 3
    Bool => 4
    List => 5
    Pair => 6
    Data => 8
    BlsG1 => 9
    BlsG2 => 10
    BlsMl => 11
    Value => 12
    Array => 13
  }
}

///|
pub fn const_ty_tag_from_number(n : Int32) -> ConstTyTag? {
  match n {
    0 => Some(Int)
    1 => Some(ByteStr)
    2 => Some(Str)
    3 => Some(Unit)
    4 => Some(Bool)
    5 => Some(List)
    6 => Some(Pair)
    8 => Some(Data)
    9 => Some(BlsG1)
    10 => Some(BlsG2)
    11 => Some(BlsMl)
    12 => Some(Value)
    13 => Some(Array)
    _ => None
  }
}

///|
pub fn const_t_int() -> ConstType {
  [Int]
}

///|
pub fn const_t_bytestring() -> ConstType {
  [ByteStr]
}

///|
pub fn const_t_string() -> ConstType {
  [Str]
}

///|
pub fn const_t_unit() -> ConstType {
  [Unit]
}

///|
pub fn const_t_bool() -> ConstType {
  [Bool]
}

///|
pub fn const_t_data() -> ConstType {
  [Data]
}

///|
pub fn const_t_bls_g1() -> ConstType {
  [BlsG1]
}

///|
pub fn const_t_bls_g2() -> ConstType {
  [BlsG2]
}

///|
pub fn const_t_bls_ml() -> ConstType {
  [BlsMl]
}

///|
pub fn const_t_value() -> ConstType {
  [Value]
}

///|
pub fn const_t_list_of(ty_arg : ConstType) -> ConstType {
  let out : Array[ConstTyTag] = [List]
  out.push_iter(ty_arg.iter())
  out
}

///|
pub fn const_t_array_of(ty_arg : ConstType) -> ConstType {
  let out : Array[ConstTyTag] = [Array]
  out.push_iter(ty_arg.iter())
  out
}

///|
pub fn const_t_pair_of(fst : ConstType, snd : ConstType) -> ConstType {
  let out : Array[ConstTyTag] = [Pair]
  out.push_iter(fst.iter())
  out.push_iter(snd.iter())
  out
}

///|
pub fn const_type_eq(a : ConstType, b : ConstType) -> Bool {
  a.length() == b.length() &&
  ({
    let mut same = true
    let mut i = 0
    while i < a.length() {
      if a[i] != b[i] {
        same = false
        break
      }
      i = i + 1
    }
    same
  })
}

///|
/// End index of the type starting at `start`, or `-1` when malformed.
fn const_type_end(t : ConstType, start : Int32) -> Int32 {
  if start >= t.length() {
    return -1
  }
  match t[start] {
    List | Array => const_type_end(t, start + 1)
    Pair => {
      let fst_end = const_type_end(t, start + 1)
      if fst_end < 0 {
        -1
      } else {
        const_type_end(t, fst_end)
      }
    }
    _ => start + 1
  }
}

///|
pub fn is_well_formed_const_type(t : ConstType) -> Bool {
  t.length() > 0 && const_type_end(t, 0) == t.length()
}

///|
pub fn const_type_arg(t : ConstType, start : Int32) -> ConstType {
  let end = const_type_end(t, start)
  t[start:end].to_owned()
}

///|
pub fn const_type_list_arg(t : ConstType) -> ConstType {
  const_type_arg(t, 1)
}

///|
pub fn const_type_array_arg(t : ConstType) -> ConstType {
  const_type_arg(t, 1)
}

///|
pub fn const_type_pair_first(t : ConstType) -> ConstType {
  const_type_arg(t, 1)
}

///|
pub fn const_type_pair_second(t : ConstType) -> ConstType {
  let fst_end = const_type_end(t, 1)
  const_type_arg(t, fst_end)
}
