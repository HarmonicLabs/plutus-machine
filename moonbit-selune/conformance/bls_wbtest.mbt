///|
test "BLS fixtures: results and budgets" {
  let root = find_root() catch {
    _ => fail("fixture root not found")
  }
  let files : Array[String] = []
  walk(root, files) catch {
    _ => fail("walk failed")
  }
  let mut total = 0
  let mut matched = 0
  let mut budget_matched = 0
  let mut first = ""
  for path in files {
    let source = strip_comments(
      @fs.read_file_to_string(path) catch {
        _ => fail("cannot read fixture")
      },
    )
    if !source.contains("bls12_381") {
      continue
    }
    let expected = strip_comments(
      @fs.read_file_to_string(path + ".expected") catch {
        _ => fail("cannot read expected")
      },
    )
    if expected.has_prefix("parse error") || expected.has_prefix("evaluation failure") {
      continue
    }
    total = total + 1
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
      } else if first == "" {
        first = path
      }
    } catch {
      _ => if first == "" {
        first = path
      }
    } noraise {
      _ => ()
    }
  }
  println("BLS: total=\{total} matched=\{matched} budgets=\{budget_matched} first=\{first}")
  inspect(matched, content="127")
  inspect(budget_matched, content="127")
}

