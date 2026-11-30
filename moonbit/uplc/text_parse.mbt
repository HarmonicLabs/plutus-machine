///|
fn builtin_tag_n_required_forces(tag : BuiltinTag) -> Int {
  match tag {
    IfThenElse | ChooseUnit | Trace | MkCons | HeadList | TailList | NullList | ChooseData => 1
    FstPair | SndPair | ChooseList => 2
    _ => 0
  }
}

///|
fn decode_utf8(bytes : BytesView) -> String raise UplcError {
  try @utf8.decode(bytes) catch {
    _ => raise UplcError("text: invalid UTF-8")
  } noraise {
    s => s
  }
}

///|
priv struct TextParser {
  src : Bytes
  mut pos : Int
}

///|
fn TextParser::new(src : Bytes) -> TextParser {
  { src: src, pos: 0 }
}

///|
fn TextParser::peek(self : TextParser) -> Int {
  if self.pos >= self.src.length() {
    -1
  } else {
    self.src[self.pos].to_int()
  }
}

///|
fn TextParser::peek_at(self : TextParser, offset : Int) -> Int {
  let i = self.pos + offset
  if i >= self.src.length() {
    -1
  } else {
    self.src[i].to_int()
  }
}

///|
fn TextParser::skip_ws(self : TextParser) -> Unit {
  while true {
    let c = self.peek()
    if c == 32 || c == 9 || c == 10 || c == 13 {
      self.pos = self.pos + 1
    } else if c == 45 && self.peek_at(1) == 45 {
      self.pos = self.pos + 2
      while self.peek() != -1 && self.peek() != 10 {
        self.pos = self.pos + 1
      }
    } else {
      break
    }
  }
}

///|
fn TextParser::expect(self : TextParser, c : Int) -> Unit raise UplcError {
  self.skip_ws()
  if self.peek() != c {
    raise UplcError("text: expected a delimiter")
  }
  self.pos = self.pos + 1
}

///|
fn TextParser::read_word(self : TextParser) -> String raise UplcError {
  self.skip_ws()
  let start = self.pos
  while true {
    let c = self.peek()
    if c == -1 || c == 32 || c == 9 || c == 10 || c == 13 ||
      c == 40 || c == 41 || c == 91 || c == 93 || c == 44 {
      break
    }
    self.pos = self.pos + 1
  }
  if self.pos == start {
    raise UplcError("text: expected a word")
  }
  decode_utf8(self.src[start:self.pos])
}

///|
fn TextParser::read_uint_literal(self : TextParser) -> BigInt raise UplcError {
  self.skip_ws()
  let negative = self.peek() == 45
  if negative {
    self.pos = self.pos + 1
  } else if self.peek() == 43 {
    self.pos = self.pos + 1
  }
  let start = self.pos
  let mut n = 0N
  while true {
    let c = self.peek()
    if c < 48 || c > 57 {
      break
    }
    n = n * 10N + BigInt::from_int(c - 48)
    self.pos = self.pos + 1
  }
  if self.pos == start {
    raise UplcError("text: expected an integer")
  }
  if negative { -n } else { n }
}

///|
fn TextParser::read_raw_string(self : TextParser) -> String raise UplcError {
  self.skip_ws()
  if self.peek() != 34 {
    raise UplcError("text: expected a string literal")
  }
  self.pos = self.pos + 1
  let start = self.pos
  while true {
    let c = self.peek()
    if c == -1 {
      raise UplcError("text: unterminated string literal")
    }
    if c == 92 {
      self.pos = self.pos + 2
      continue
    }
    if c == 34 {
      let text = decode_utf8(self.src[start:self.pos])
      self.pos = self.pos + 1
      return text
    }
    self.pos = self.pos + 1
  }
  raise UplcError("text: unterminated string literal")
}

///|
fn TextParser::read_hex(self : TextParser) -> Bytes raise UplcError {
  self.skip_ws()
  if self.peek() != 35 {
    raise UplcError("text: expected '#' before hexadecimal bytes")
  }
  self.pos = self.pos + 1
  let start = self.pos
  while true {
    let c = self.peek()
    if (c >= 48 && c <= 57) || (c >= 65 && c <= 70) || (c >= 97 && c <= 102) {
      self.pos = self.pos + 1
    } else {
      break
    }
  }
  let text = decode_utf8(self.src[start:self.pos])
  if text.length() % 2 != 0 {
    raise UplcError("text: odd-length hexadecimal bytestring")
  }
  try @hex.decode(text) catch {
    _ => raise UplcError("text: invalid hexadecimal bytestring")
  } noraise {
    bytes => bytes
  }
}

///|
fn TextParser::read_version(self : TextParser) -> UPLCVersion raise UplcError {
  let major = self.read_uint_literal().to_int()
  self.expect(46)
  let minor = self.read_uint_literal().to_int()
  self.expect(46)
  let patch = self.read_uint_literal().to_int()
  UPLCVersion::new(major, minor, patch)
}

///|
fn TextParser::parse_type(self : TextParser) -> ConstType raise UplcError {
  self.skip_ws()
  if self.peek() == 40 {
    self.pos = self.pos + 1
    let word = self.read_word()
    let ty = match word {
      "list" => {
        let arg = self.parse_type()
        const_t_list_of(arg)
      }
      "array" => {
        let arg = self.parse_type()
        const_t_array_of(arg)
      }
      "pair" => {
        let fst = self.parse_type()
        let snd = self.parse_type()
        const_t_pair_of(fst, snd)
      }
      _ => raise UplcError("text: unknown compound constant type '\{word}'")
    }
    self.expect(41)
    return ty
  }

  let word = self.read_word()
  match word {
    "integer" => const_t_int()
    "bytestring" => const_t_bytestring()
    "string" => const_t_string()
    "unit" => const_t_unit()
    "bool" => const_t_bool()
    "boolean" => const_t_bool()
    "data" => const_t_data()
    "value" => const_t_value()
    "bls12_381_G1_element" => const_t_bls_g1()
    "bls12_381_G2_element" => const_t_bls_g2()
    "bls12_381_MlResult" => const_t_bls_ml()
    "list" | "array" | "pair" => {
      if self.peek() != 40 {
        raise UplcError("text: compound constant type needs an argument")
      }
      self.pos = self.pos + 1
      let ty = match word {
        "list" => const_t_list_of(self.parse_type())
        "array" => const_t_array_of(self.parse_type())
        _ => {
          let fst = self.parse_type()
          let snd = self.parse_type()
          const_t_pair_of(fst, snd)
        }
      }
      self.expect(41)
      ty
    }
    _ => raise UplcError("text: unknown constant type '\{word}'")
  }
}

///|
fn TextParser::parse_data_node(self : TextParser) -> @data.Data raise UplcError {
  let word = self.read_word()
  match word {
    "I" => @data.data_i(self.read_uint_literal())
    "B" => @data.data_b(self.read_hex())
    "Constr" => {
      let index = self.read_uint_literal()
      let fields = self.parse_data_list()
      @data.data_constr(index, fields)
    }
    "List" => @data.data_list(self.parse_data_list())
    "Map" => {
      self.expect(91)
      let entries : Array[(@data.Data, @data.Data)] = []
      self.skip_ws()
      while self.peek() != 93 {
        self.expect(40)
        let key = self.parse_data_node()
        self.expect(44)
        let value = self.parse_data_node()
        self.expect(41)
        entries.push((key, value))
        self.skip_ws()
        if self.peek() == 44 {
          self.pos = self.pos + 1
        }
      }
      self.expect(93)
      @data.data_map(entries)
    }
    _ => raise UplcError("text: unknown Data constructor '\{word}'")
  }
}

///|
fn TextParser::parse_data_list(self : TextParser) -> Array[@data.Data] raise UplcError {
  self.expect(91)
  let values : Array[@data.Data] = []
  self.skip_ws()
  while self.peek() != 93 {
    values.push(self.parse_data_node())
    self.skip_ws()
    if self.peek() == 44 {
      self.pos = self.pos + 1
    }
  }
  self.expect(93)
  values
}

///|
fn codepoint(n : Int) -> Char raise UplcError {
  match n.to_char() {
    Some(c) => c
    None => raise UplcError("text: invalid code point in string escape")
  }
}

///|
fn interpret_string_escapes(raw : String) -> String raise UplcError {
  let chars = raw.to_array()
  let out = StringBuilder()
  let mut i = 0
  while i < chars.length() {
    let c = chars[i]
    if c != '\\' {
      out.write_char(c)
      i = i + 1
      continue
    }
    i = i + 1
    if i >= chars.length() {
      break
    }
    let e = chars[i]
    match e {
      '\\' => out.write_char('\\')
      '"' => out.write_char('"')
      'n' => out.write_char('\n')
      't' => out.write_char('\t')
      'r' => out.write_char('\r')
      'a' => out.write_char(codepoint(7))
      'b' => out.write_char(codepoint(8))
      'f' => out.write_char(codepoint(12))
      'v' => out.write_char(codepoint(11))
      'x' | 'X' => {
        let mut n = 0
        while i + 1 < chars.length() && chars[i + 1].is_ascii_hexdigit() {
          i = i + 1
          let d = chars[i].to_int()
          let v = if d >= 97 { d - 87 } else if d >= 65 { d - 55 } else { d - 48 }
          n = n * 16 + v
        }
        out.write_char(codepoint(n))
      }
      'o' | 'O' => {
        let mut n = 0
        while i + 1 < chars.length() && chars[i + 1].is_ascii_octdigit() {
          i = i + 1
          n = n * 8 + (chars[i].to_int() - 48)
        }
        out.write_char(codepoint(n))
      }
      '0'..='9' => {
        let mut n = e.to_int() - 48
        while i + 1 < chars.length() && chars[i + 1].is_ascii_digit() {
          i = i + 1
          n = n * 10 + (chars[i].to_int() - 48)
        }
        out.write_char(codepoint(n))
      }
      _ => {
        out.write_char('\\')
        out.write_char(e)
      }
    }
    i = i + 1
  }
  out.to_string()
}

///|
/// The value a list of `(currency, [(token, quantity)])` entries denotes: duplicate
/// keys are added up, zero quantities and empty policies are dropped, and the
/// result is in byte order. Mirrors the TypeScript parser.
fn ledger_value_of_entries(
  entries : Array[(Bytes, Array[(Bytes, BigInt)])],
) -> @data.LedgerValue raise UplcError {
  let max_key = 32
  let q_max = (1N << 127) - 1N
  let q_min = -(1N << 127)
  let policies : Array[(Bytes, Array[(Bytes, BigInt)])] = []
  for (currency, tokens) in entries {
    if currency.length() > max_key {
      raise UplcError("value constant: key longer than 32 bytes")
    }
    let mut policy_index = -1
    for i in 0..<policies.length() {
      if policies[i].0 == currency {
        policy_index = i
        break
      }
    }
    if policy_index < 0 {
      policies.push((currency, []))
      policy_index = policies.length() - 1
    }
    let held = policies[policy_index].1
    for (token, quantity) in tokens {
      if token.length() > max_key {
        raise UplcError("value constant: key longer than 32 bytes")
      }
      let mut token_index = -1
      for i in 0..<held.length() {
        if held[i].0 == token {
          token_index = i
          break
        }
      }
      let next = if token_index < 0 {
        quantity
      } else {
        held[token_index].1 + quantity
      }
      if next > q_max || next < q_min {
        raise UplcError("value constant: quantity out of the 128-bit range")
      }
      if token_index < 0 {
        held.push((token, next))
      } else {
        held[token_index] = (token, next)
      }
    }
  }
  // drop zero tokens and empty policies, then sort bytewise
  let kept : Array[(Bytes, Array[(Bytes, BigInt)])] = []
  for (currency, tokens) in policies {
    let held : Array[(Bytes, BigInt)] = []
    for (token, quantity) in tokens {
      if quantity != 0N {
        held.push((token, quantity))
      }
    }
    if held.length() > 0 {
      // insertion sort tokens
      let mut i = 1
      while i < held.length() {
        let item = held[i]
        let mut j = i
        while j > 0 && Bytes::compare(held[j - 1].0, item.0) > 0 {
          held[j] = held[j - 1]
          j = j - 1
        }
        held[j] = item
        i = i + 1
      }
      kept.push((currency, held))
    }
  }
  let mut i = 1
  while i < kept.length() {
    let item = kept[i]
    let mut j = i
    while j > 0 && Bytes::compare(kept[j - 1].0, item.0) > 0 {
      kept[j] = kept[j - 1]
      j = j - 1
    }
    kept[j] = item
    i = i + 1
  }
  kept
}

///|
fn TextParser::parse_ledger_value(self : TextParser) -> @data.LedgerValue raise UplcError {
  self.expect(91)
  let policies : Array[(Bytes, Array[(Bytes, BigInt)])] = []
  self.skip_ws()
  while self.peek() != 93 {
    self.expect(40)
    let policy = self.read_hex()
    self.expect(44)
    self.expect(91)
    let tokens : Array[(Bytes, BigInt)] = []
    self.skip_ws()
    while self.peek() != 93 {
      self.expect(40)
      let token = self.read_hex()
      self.expect(44)
      let amount = self.read_uint_literal()
      self.expect(41)
      tokens.push((token, amount))
      self.skip_ws()
      if self.peek() == 44 {
        self.pos = self.pos + 1
      }
    }
    self.expect(93)
    self.expect(41)
    policies.push((policy, tokens))
    self.skip_ws()
    if self.peek() == 44 {
      self.pos = self.pos + 1
    }
  }
  self.expect(93)
  ledger_value_of_entries(policies)
}

///|
fn TextParser::parse_value(self : TextParser, ty : ConstType) -> ConstValue raise UplcError {
  self.skip_ws()
  if const_type_eq(ty, const_t_unit()) {
    self.expect(40)
    self.expect(41)
    return ConstValue::Unit
  }
  if const_type_eq(ty, const_t_int()) {
    return ConstValue::Int(self.read_uint_literal())
  }
  if const_type_eq(ty, const_t_bool()) {
    let word = self.read_word()
    return match word {
      "True" => ConstValue::Bool(true)
      "False" => ConstValue::Bool(false)
      _ => raise UplcError("text: expected True or False, got '\{word}'")
    }
  }
  if const_type_eq(ty, const_t_bytestring()) {
    return ConstValue::ByteStr(self.read_hex())
  }
  if const_type_eq(ty, const_t_string()) {
    return ConstValue::Str(interpret_string_escapes(self.read_raw_string()))
  }
  if const_type_eq(ty, const_t_data()) {
    self.expect(40)
    let data = self.parse_data_node()
    self.expect(41)
    return ConstValue::Data(data)
  }
  if const_type_eq(ty, const_t_bls_g1()) ||
    const_type_eq(ty, const_t_bls_g2()) {
    let word = self.read_word()
    if !word.has_prefix("0x") {
      raise UplcError("text: BLS element must start with 0x")
    }
    let hex = word[2:]
    let expected = if const_type_eq(ty, const_t_bls_g1()) { 96 } else { 192 }
    if hex.length() != expected {
      raise UplcError("text: wrong BLS element length")
    }
    let bytes = try @hex.decode(hex) catch {
      _ => raise UplcError("text: invalid BLS element hex")
    } noraise {
      b => b
    }
    if const_type_eq(ty, const_t_bls_g1()) {
      return ConstValue::BlsG1(bytes)
    }
    return ConstValue::BlsG2(bytes)
  }
  if const_type_eq(ty, const_t_bls_ml()) {
    raise UplcError("text: MlResult constants are not supported")
  }
  if const_type_eq(ty, const_t_value()) {
    return ConstValue::Value(self.parse_ledger_value())
  }
  if ty[0] == List || ty[0] == Array {
    let elem_ty = if ty[0] == List {
      const_type_list_arg(ty)
    } else {
      const_type_array_arg(ty)
    }
    self.expect(91)
    let values : Array[ConstValue] = []
    self.skip_ws()
    while self.peek() != 93 {
      if const_type_eq(elem_ty, const_t_data()) {
        values.push(ConstValue::Data(self.parse_data_node()))
      } else {
        values.push(self.parse_value(elem_ty))
      }
      self.skip_ws()
      if self.peek() == 44 {
        self.pos = self.pos + 1
      }
    }
    self.expect(93)
    if ty[0] == List {
      return ConstValue::List(values)
    }
    return ConstValue::Array(values)
  }
  if ty[0] == Pair {
    self.expect(40)
    let fst_ty = const_type_pair_first(ty)
    let snd_ty = const_type_pair_second(ty)
    let fst = if const_type_eq(fst_ty, const_t_data()) {
      ConstValue::Data(self.parse_data_node())
    } else {
      self.parse_value(fst_ty)
    }
    self.expect(44)
    let snd = if const_type_eq(snd_ty, const_t_data()) {
      ConstValue::Data(self.parse_data_node())
    } else {
      self.parse_value(snd_ty)
    }
    self.expect(41)
    return ConstValue::Pair(fst, snd)
  }
  raise UplcError("text: unsupported constant type")
}

///|
fn env_lookup(env : Array[(String, Int)], name : String) -> Int? {
  let mut i = env.length() - 1
  while i >= 0 {
    let (n, depth) = env[i]
    if n == name {
      return Some(depth)
    }
    i = i - 1
  }
  None
}

///|
fn TextParser::parse_term(
  self : TextParser,
  env : Array[(String, Int)],
  dbn : Int,
) -> Term raise UplcError {
  self.skip_ws()
  let c = self.peek()
  if c == 91 {
    self.pos = self.pos + 1
    let mut acc = self.parse_term(env, dbn)
    self.skip_ws()
    while self.peek() != 93 {
      let arg = self.parse_term(env, dbn)
      acc = Term::Apply(acc, arg)
      self.skip_ws()
    }
    self.expect(93)
    return acc
  }
  if c == 40 {
    self.pos = self.pos + 1
    let word = self.read_word()
    let term = match word {
      "error" => Term::Error
      "delay" => Term::Delay(self.parse_term(env, dbn))
      "force" => {
        let child = self.parse_term(env, dbn)
        match child {
          Term::Builtin(tag) if builtin_tag_n_required_forces(tag) == 1 => child
          Term::Force(inner) => {
            match inner {
              Term::Builtin(tag) if builtin_tag_n_required_forces(tag) == 2 => inner
              _ => Term::Force(child)
            }
          }
          _ => Term::Force(child)
        }
      }
      "lam" => {
        let name = self.read_word()
        env.push((name, dbn))
        let body = self.parse_term(env, dbn + 1)
        let _ = env.pop()
        Term::Lambda(body)
      }
      "builtin" => {
        let name = self.read_word()
        match builtin_tag_from_string(name) {
          Some(tag) => Term::Builtin(tag)
          None => raise UplcError("text: unknown builtin '\{name}'")
        }
      }
      "con" => {
        let ty = self.parse_type()
        let value = self.parse_value(ty)
        Term::Const({ ty: ty, value: value })
      }
      "constr" => {
        let index = self.read_uint_literal()
        let terms : Array[Term] = []
        self.skip_ws()
        while self.peek() != 41 {
          terms.push(self.parse_term(env, dbn))
          self.skip_ws()
        }
        Term::Constr(index, terms)
      }
      "case" => {
        let scrutinee = self.parse_term(env, dbn)
        let continuations : Array[Term] = []
        self.skip_ws()
        while self.peek() != 41 {
          continuations.push(self.parse_term(env, dbn))
          self.skip_ws()
        }
        Term::Case(scrutinee, continuations)
      }
      _ => raise UplcError("text: unknown term form '\{word}'")
    }
    self.expect(41)
    return term
  }

  let name = self.read_word()
  if name.has_prefix("-") {
    let raw = name[1:]
    let n = try @string.parse_bigint(raw) catch {
      _ => raise UplcError("text: invalid out-of-bound variable")
    } noraise {
      n => n
    }
    return Term::Var(dbn + n.to_int() - 1)
  }
  match env_lookup(env, name) {
    Some(depth) => Term::Var(dbn - 1 - depth)
    None => raise UplcError("text: unbound variable '\{name}'")
  }
}

///|
/// Parse a UPLC textual program, returning its version and body.
pub fn parse_uplc_text(text : String) -> (UPLCVersion, Term) raise UplcError {
  let parser = TextParser::new(@utf8.encode(text))
  parser.skip_ws()
  parser.expect(40)
  let head = parser.read_word()
  if head != "program" {
    raise UplcError("text: expected (program ...)")
  }
  let version = parser.read_version()
  let term = parser.parse_term([], 0)
  parser.expect(41)
  parser.skip_ws()
  if parser.peek() != -1 {
    raise UplcError("text: trailing input after program")
  }
  (version, term)
}
