///|
test "2026 suite report" {
  let root = find_root()
  let files : Array[String] = []
  walk(root, files) catch {
    _ => fail("walk failed")
  }
  let mut parse_errors = 0
  let mut eval_failures = 0
  let mut success = 0
  let mut bls_cases = 0
  let mut matched = 0
  let mut budget_matched = 0
  for path in files {
    let expected = strip_comments(
      @fs.read_file_to_string(path + ".expected") catch {
        _ => fail("cannot read an expected file")
      },
    )
    if expected.has_prefix("parse error") {
      parse_errors = parse_errors + 1
      continue
    }
    if expected.has_prefix("evaluation failure") {
      eval_failures = eval_failures + 1
      continue
    }
    success = success + 1
    let source = strip_comments(
      @fs.read_file_to_string(path) catch {
        _ => fail("cannot read a fixture")
      },
    )
    if source.contains("bls12_381") {
      bls_cases = bls_cases + 1
      continue
    }
    try {
      let (_, source_term) = @uplc.parse_uplc_text(source)
      let (_, expected_term) = @uplc.parse_uplc_text(expected)
      let result = @machine.eval_with_budget(source_term)
      let got = @machine.discharge_value(result.value())
      let want = @machine.discharge_value(@machine.eval(expected_term))
      if @machine.term_eq(got, want) {
        matched = matched + 1
        let budget_text = @fs.read_file_to_string(path + ".budget.expected") catch {
          _ => ""
        }
        if budget_text != "" {
          let (want_cpu, want_mem) = read_budget(budget_text)
          let budget = result.budget()
          if budget.cpu() == want_cpu && budget.mem() == want_mem {
            budget_matched = budget_matched + 1
          }
        }
      }
    } catch {
      _ => ()
    } noraise {
      _ => ()
    }
  }
  println(
    "2026 suite: total=\{files.length()} parse_errors=\{parse_errors} eval_failures=\{eval_failures} success=\{success} bls=\{bls_cases} matched=\{matched} budgets=\{budget_matched}",
  )
  inspect(files.length(), content="991")
  inspect(parse_errors, content="55")
  inspect(eval_failures, content="212")
  inspect(success, content="724")
  inspect(bls_cases, content="127")
  inspect(matched, content="597")
  inspect(budget_matched, content="597")
}

