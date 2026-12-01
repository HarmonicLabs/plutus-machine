///|
fn describe_value(term : @uplc.Term) -> String {
  match term {
    @uplc.Term::Const(c) =>
      match c.value() {
        @uplc.ConstValue::Int(n) => "integer " + n.to_string()
        @uplc.ConstValue::ByteStr(bs) => "bytestring #" + @hex.encode(bs[:])
        @uplc.ConstValue::Str(s) => "string " + s
        @uplc.ConstValue::Unit => "unit"
        @uplc.ConstValue::Bool(b) => if b { "bool true" } else { "bool false" }
        @uplc.ConstValue::Data(_) => "data"
        @uplc.ConstValue::BlsG1(_) => "bls12_381_G1_element"
        @uplc.ConstValue::BlsG2(_) => "bls12_381_G2_element"
        @uplc.ConstValue::BlsMl(_) => "bls12_381_MlResult"
        @uplc.ConstValue::List(_) => "list"
        @uplc.ConstValue::Pair(_, _) => "pair"
        @uplc.ConstValue::Array(_) => "array"
        @uplc.ConstValue::Value(_) => "value"
      }
    @uplc.Term::Lambda(_) => "lambda"
    @uplc.Term::Delay(_) => "delay"
    @uplc.Term::Constr(_, _) => "constr"
    @uplc.Term::Error => "error"
    _ => "term"
  }
}

///|
fn usage() -> Unit {
  println("usage: plutus-machine eval <file.flat|file.uplc> [--text|--flat]")
}

///|
fn run(args : Array[String]) -> Int32 {
  if args.length() == 0 {
    usage()
    return 2
  }
  let mut index = 0
  if args[0] == "eval" {
    index = 1
  }
  if index >= args.length() {
    usage()
    return 2
  }
  let path = args[index]
  let mut text = path.has_suffix(".uplc") || path.has_suffix(".txt")
  for i in (index + 1)..<args.length() {
    if args[i] == "--text" {
      text = true
    } else if args[i] == "--flat" {
      text = false
    }
  }
  let bytes = @fs.read_file_to_bytes(path) catch {
    _ => {
      println("error: cannot read " + path)
      return 2
    }
  }
  let parsed : (@uplc.UPLCVersion, @uplc.Term)? = try {
    if text {
      let source = @fs.read_file_to_string(path) catch {
        _ => {
          println("error: cannot read " + path)
          return 2
        }
      }
      Some(@uplc.parse_uplc_text(source))
    } else {
      Some(@uplc.parse_uplc_flat(bytes))
    }
  } catch {
    _ => None
  } noraise {
    value => value
  }
  let term = match parsed {
    Some((_, term)) => term
    None => {
      println("error: cannot parse " + path)
      return 2
    }
  }
  let result = @machine.eval_with_budget(term)
  let discharged = @machine.discharge_value(result.value())
  let budget = result.budget()
  match discharged {
    @uplc.Term::Error => {
      println("status: error")
    }
    _ => {
      println("result: " + describe_value(discharged))
    }
  }
  println("budget: cpu=" + budget.cpu().to_string() + " mem=" + budget.mem().to_string())
  match discharged {
    @uplc.Term::Error => 1
    _ => 0
  }
}

///|
fn main {
  let args = @env.args()
  let code = if args.length() > 0 {
    run(args[1:].to_owned())
  } else {
    run(args)
  }
  @env.exit(code)
}
