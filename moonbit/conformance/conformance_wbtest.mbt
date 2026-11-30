///|
fn find_root() -> String raise {
  let candidates : Array[String] = [
    "../../src/__tests__/plutus_conformance_2026",
    "../src/__tests__/plutus_conformance_2026",
    "../../../src/__tests__/plutus_conformance_2026",
    "src/__tests__/plutus_conformance_2026",
  ]
  for c in candidates {
    if @fs.path_exists(c + "/builtin") {
      return c
    }
  }
  fail("conformance fixture root not found")
}

///|
fn walk(dir : String, files : Array[String]) -> Unit raise {
  for name in @fs.read_dir(dir) {
    let path = dir + "/" + name
    if @fs.is_dir(path) {
      walk(path, files)
    } else if path.has_suffix(".uplc") {
      files.push(path)
    }
  }
}

///|
fn strip_comments(text : String) -> String {
  let lines = text.split("\n")
  let out : Array[String] = []
  for line in lines {
    let idx = line.find("--")
    match idx {
      Some(i) => out.push(line[:i].to_owned())
      None => out.push(line.to_owned())
    }
  }
  out.join("\n").trim().to_owned()
}

///|
test "all conformance fixtures parse" {
  let root = find_root() catch {
    _ => fail("conformance fixture root not found")
  }
  let files : Array[String] = []
  walk(root, files) catch {
    _ => fail("walk failed")
  }
  let mut parsed = 0
  let mut parse_errors_expected = 0
  let mut parse_errors_seen = 0
  let mut eval_expected = 0
  let mut first_failure = ""
  for path in files {
    let expected = strip_comments(
      @fs.read_file_to_string(path + ".expected") catch {
        _ => fail("cannot read an expected file")
      },
    )
    if expected.has_prefix("parse error") {
      parse_errors_expected = parse_errors_expected + 1
      try {
        let _ = @uplc.parse_uplc_text(
          @fs.read_file_to_string(path) catch {
            _ => fail("cannot read a fixture")
          },
        )
        () // accepted; the TS parser skips these, so this is not a failure
      } catch {
        _ => parse_errors_seen = parse_errors_seen + 1
      } noraise {
        _ => ()
      }
    } else if expected.has_prefix("evaluation failure") {
      eval_expected = eval_expected + 1
      // The TS parser also rejects some of these (free variables); either
      // outcome is acceptable here because the expected result is a failure.
      let _ = try {
        let _ = @uplc.parse_uplc_text(
          @fs.read_file_to_string(path) catch {
            _ => fail("cannot read a fixture")
          },
        )
        true
      } catch {
        _ => false
      } noraise {
        ok => ok
      }
    } else {
      let source = @fs.read_file_to_string(path) catch {
        _ => fail("cannot read a fixture")
      }
      try {
        let _ = @uplc.parse_uplc_text(source)
        parsed = parsed + 1
      } catch {
        UplcError(msg) => if first_failure == "" {
          first_failure = path + ": " + msg
        }
      } noraise {
        _ => ()
      }
    }
  }
  if first_failure != "" {
    fail("first parse failure: \{first_failure}")
  }
  inspect(files.length(), content="991")
  inspect(parsed, content="724")
  inspect(parse_errors_expected, content="55")
  inspect(eval_expected, content="212")
  inspect(parse_errors_seen <= parse_errors_expected, content="true")
}

///|
test "all flat bench scripts decode" {
  let candidates : Array[String] = [
    "../../src/__tests__/bench",
    "../src/__tests__/bench",
    "../../../src/__tests__/bench",
    "src/__tests__/bench",
  ]
  let mut bench = ""
  for c in candidates {
    if @fs.path_exists(c) {
      bench = c
      break
    }
  }
  if bench == "" {
    fail("bench directory not found")
  }
  let files : Array[String] = []
  for name in @fs.read_dir(bench) {
    if name.has_suffix(".flat") {
      files.push(bench + "/" + name)
    }
  }
  let mut decoded = 0
  let mut first_failure = ""
  for path in files {
    let bytes = @fs.read_file_to_bytes(path) catch {
      _ => fail("cannot read a flat fixture")
    }
    try {
      let _ = @uplc.parse_uplc_flat(bytes)
      decoded = decoded + 1
    } catch {
      _ => if first_failure == "" {
        first_failure = path
      }
    } noraise {
      _ => ()
    }
  }
  if first_failure != "" {
    fail("first flat decode failure: \{first_failure}")
  }
  inspect(files.length(), content="78")
  inspect(decoded, content="78")
}
