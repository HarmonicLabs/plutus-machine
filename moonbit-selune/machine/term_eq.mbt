///|
fn data_eq(a : @data.Data, b : @data.Data) -> Bool {
  match (a, b) {
    (@data.Data::I(x), @data.Data::I(y)) => x == y
    (@data.Data::B(x), @data.Data::B(y)) => x == y
    (@data.Data::List(x), @data.Data::List(y)) => {
      x.length() == y.length() && {
        let mut same = true
        for i in 0..<x.length() {
          if !data_eq(x[i], y[i]) {
            same = false
            break
          }
        }
        same
      }
    }
    (@data.Data::Map(x), @data.Data::Map(y)) => {
      x.length() == y.length() && {
        let mut same = true
        for i in 0..<x.length() {
          if !data_eq(x[i].0, y[i].0) || !data_eq(x[i].1, y[i].1) {
            same = false
            break
          }
        }
        same
      }
    }
    (@data.Data::Constr(ix, xs), @data.Data::Constr(iy, ys)) => {
      ix == iy && xs.length() == ys.length() && {
        let mut same = true
        for i in 0..<xs.length() {
          if !data_eq(xs[i], ys[i]) {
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
fn ledger_value_eq(a : @data.LedgerValue, b : @data.LedgerValue) -> Bool {
  if a.length() != b.length() {
    return false
  }
  for i in 0..<a.length() {
    let (policy_a, tokens_a) = a[i]
    let (policy_b, tokens_b) = b[i]
    if policy_a != policy_b || tokens_a.length() != tokens_b.length() {
      return false
    }
    for j in 0..<tokens_a.length() {
      let (token_a, quantity_a) = tokens_a[j]
      let (token_b, quantity_b) = tokens_b[j]
      if token_a != token_b || quantity_a != quantity_b {
        return false
      }
    }
  }
  true
}

///|
fn const_value_eq(a : @uplc.ConstValue, b : @uplc.ConstValue) -> Bool {
  match (a, b) {
    (@uplc.ConstValue::Int(x), @uplc.ConstValue::Int(y)) => x == y
    (@uplc.ConstValue::ByteStr(x), @uplc.ConstValue::ByteStr(y)) => x == y
    (@uplc.ConstValue::Str(x), @uplc.ConstValue::Str(y)) => x == y
    (@uplc.ConstValue::Unit, @uplc.ConstValue::Unit) => true
    (@uplc.ConstValue::Bool(x), @uplc.ConstValue::Bool(y)) => x == y
    (@uplc.ConstValue::BlsG1(x), @uplc.ConstValue::BlsG1(y)) => x == y
    (@uplc.ConstValue::BlsG2(x), @uplc.ConstValue::BlsG2(y)) => x == y
    (@uplc.ConstValue::BlsMl(x), @uplc.ConstValue::BlsMl(y)) => x == y
    (@uplc.ConstValue::Data(x), @uplc.ConstValue::Data(y)) => data_eq(x, y)
    (@uplc.ConstValue::Value(x), @uplc.ConstValue::Value(y)) => {
      ledger_value_eq(x, y)
    }
    (@uplc.ConstValue::Pair(af, as_), @uplc.ConstValue::Pair(bf, bs)) => {
      const_value_eq(af, bf) && const_value_eq(as_, bs)
    }
    (@uplc.ConstValue::List(x), @uplc.ConstValue::List(y)) => {
      x.length() == y.length() && {
        let mut same = true
        for i in 0..<x.length() {
          if !const_value_eq(x[i], y[i]) {
            same = false
            break
          }
        }
        same
      }
    }
    (@uplc.ConstValue::Array(x), @uplc.ConstValue::Array(y)) => {
      x.length() == y.length() && {
        let mut same = true
        for i in 0..<x.length() {
          if !const_value_eq(x[i], y[i]) {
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
fn const_eq(a : @uplc.Constant, b : @uplc.Constant) -> Bool {
  @uplc.const_type_eq(a.ty(), b.ty()) && const_value_eq(a.value(), b.value())
}

///|
pub fn term_eq(a : @uplc.Term, b : @uplc.Term) -> Bool {
  match (a, b) {
    (@uplc.Term::Error, @uplc.Term::Error) => true
    (@uplc.Term::Var(x), @uplc.Term::Var(y)) => x == y
    (@uplc.Term::Const(x), @uplc.Term::Const(y)) => const_eq(x, y)
    (@uplc.Term::Lambda(x), @uplc.Term::Lambda(y)) => term_eq(x, y)
    (@uplc.Term::Delay(x), @uplc.Term::Delay(y)) => term_eq(x, y)
    (@uplc.Term::Force(x), @uplc.Term::Force(y)) => term_eq(x, y)
    (@uplc.Term::Builtin(x), @uplc.Term::Builtin(y)) => x == y
    (@uplc.Term::Apply(af, aa), @uplc.Term::Apply(bf, ba)) => {
      term_eq(af, bf) && term_eq(aa, ba)
    }
    (@uplc.Term::Constr(ix, xs), @uplc.Term::Constr(iy, ys)) => {
      ix == iy && xs.length() == ys.length() && {
        let mut same = true
        for i in 0..<xs.length() {
          if !term_eq(xs[i], ys[i]) {
            same = false
            break
          }
        }
        same
      }
    }
    (@uplc.Term::Case(xs, xc), @uplc.Term::Case(ys, yc)) => {
      term_eq(xs, ys) && xc.length() == yc.length() && {
        let mut same = true
        for i in 0..<xc.length() {
          if !term_eq(xc[i], yc[i]) {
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

