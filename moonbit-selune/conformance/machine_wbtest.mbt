///|
fn read_number_after(text : String, marker : String) -> BigInt {
  let idx = text.find(marker).unwrap()
  let mut i = idx + marker.length()
  while i < text.length() {
    let c = text.get(i).unwrap()
    if c.to_int() >= 48 && c.to_int() <= 57 {
      break
    }
    i = i + 1
  }
  let mut n = 0N
  while i < text.length() {
    let c = text.get(i).unwrap().to_int()
    if c < 48 || c > 57 {
      break
    }
    n = n * 10N + BigInt::from_int(c - 48)
    i = i + 1
  }
  n
}

///|
fn read_budget(text : String) -> (BigInt, BigInt) {
  (read_number_after(text, "cpu:"), read_number_after(text, "mem:"))
}

///|
test "machine results match on builtin-free term fixtures" {
  let root = find_root()
  let files : Array[String] = []
  walk(root, files) catch {
    _ => fail("walk failed")
  }
  let mut checked = 0
  let mut first_failure = ""
  for path in files {
    if !path.has_prefix(root + "/term/") {
      continue
    }
    let source = strip_comments(
      @fs.read_file_to_string(path) catch {
        _ => fail("cannot read a fixture")
      },
    )
    if source.contains("(builtin") {
      continue
    }
    let expected_src = strip_comments(
      @fs.read_file_to_string(path + ".expected") catch {
        _ => fail("cannot read an expected file")
      },
    )
    if expected_src.has_prefix("parse error") ||
      expected_src.has_prefix("evaluation failure") {
      continue
    }
    checked = checked + 1
    try {
      let (_, source_term) = @uplc.parse_uplc_text(source)
      let (_, expected_term) = @uplc.parse_uplc_text(expected_src)
      let machine_result = @machine.eval_with_budget(source_term)
      let got = @machine.discharge_value(machine_result.value())
      let want = @machine.discharge_value(@machine.eval(expected_term))
      if !@machine.term_eq(got, want) && first_failure == "" {
        first_failure = path
      }
      let budget_text = @fs.read_file_to_string(path + ".budget.expected") catch {
        _ => fail("cannot read a budget file")
      }
      let (want_cpu, want_mem) = read_budget(budget_text)
      let budget = machine_result.budget()
      if (budget.cpu() != want_cpu || budget.mem() != want_mem) &&
        first_failure == "" {
        first_failure = path
      }
    } catch {
      _ => if first_failure == "" {
        first_failure = path
      }
    } noraise {
      _ => ()
    }
  }
  if first_failure != "" {
    fail("first machine mismatch: \{first_failure}")
  }
  inspect(checked, content="35")
}

