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
      let got = @machine.discharge_value(@machine.eval(source_term))
      let want = @machine.discharge_value(@machine.eval(expected_term))
      if !@machine.term_eq(got, want) && first_failure == "" {
        first_failure = path
      }
    } catch {
      UplcError(msg) => if first_failure == "" {
        first_failure = path + ": " + msg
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
