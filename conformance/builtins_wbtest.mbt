///|
test "non-BLS builtin fixtures: result coverage" {
  let root = find_root()
  let files : Array[String] = []
  walk(root, files) catch {
    _ => fail("walk failed")
  }
  let mut total = 0
  let mut matched = 0
  let mut budget_matched = 0
  let failures : Array[String] = []
  let budget_failures : Array[String] = []
  for path in files {
    let source = strip_comments(
      @fs.read_file_to_string(path) catch {
        _ => fail("cannot read a fixture")
      },
    )
    if source.contains("bls12_381") {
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
    total = total + 1
    try {
      let (_, source_term) = @uplc.parse_uplc_text(source)
      let (_, expected_term) = @uplc.parse_uplc_text(expected_src)
      let machine_result = @machine.eval_with_budget(source_term)
      let got = @machine.discharge_value(machine_result.value())
      let want = @machine.discharge_value(@machine.eval(expected_term))
      if @machine.term_eq(got, want) {
        matched = matched + 1
        let budget_text = @fs.read_file_to_string(path + ".budget.expected") catch {
          _ => ""
        }
        if budget_text != "" {
          let (want_cpu, want_mem) = read_budget(budget_text)
          let budget = machine_result.budget()
          if budget.cpu() == want_cpu && budget.mem() == want_mem {
            budget_matched = budget_matched + 1
          } else if budget_failures.length() < 40 {
            budget_failures.push(path)
          }
        }
      } else if failures.length() < 60 {
        failures.push(path)
      }
    } catch {
      UplcError(msg) =>
        if failures.length() < 60 {
          failures.push(path + ": " + msg)
        }
    } noraise {
      _ => ()
    }
  }
  println(
    "builtin result coverage: \{matched}/\{total}; budgets: \{budget_matched}",
  )
  for failure in failures {
    println("  " + failure)
  }
  println("budget failures:")
  for failure in budget_failures {
    println("  " + failure)
  }
  inspect(matched > 0, content="true")
}
