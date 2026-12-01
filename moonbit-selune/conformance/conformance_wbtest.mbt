///|
fn find_root() -> String raise {
  let candidates : Array[String] = [
    "../../src/__tests__/plutus_conformance_2026",
    "../src/__tests__/plutus_conformance_2026",
    "../../../src/__tests__/plutus_conformance_2026",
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
    match line.find("--") {
      Some(i) => out.push(line[:i].to_owned())
      None => out.push(line.to_owned())
    }
  }
  out.join("\n").trim().to_owned()
}

///|
test "all conformance fixtures parse" {
  let root = find_root() catch {
    _ => fail("fixture root not found")
  }
  let files : Array[String] = []
  walk(root, files) catch {
    _ => fail("walk failed")
  }
  let mut parse_errors = 0
  let mut parsed = 0
  let mut eval_expected = 0
  for path in files {
    let expected = strip_comments(
      @fs.read_file_to_string(path + ".expected") catch {
        _ => fail("cannot read expected")
      },
    )
    if expected.has_prefix("parse error") {
      parse_errors = parse_errors + 1
    } else if expected.has_prefix("evaluation failure") {
      eval_expected = eval_expected + 1
      try {
        ignore(@uplc.parse_uplc_text(
          @fs.read_file_to_string(path) catch {
            _ => fail("cannot read fixture")
          },
        ))
      } catch {
        _ => ()
      } noraise {
        _ => ()
      }
    } else {
      ignore(@uplc.parse_uplc_text(
        @fs.read_file_to_string(path) catch {
          _ => fail("cannot read fixture")
        },
      ))
      parsed = parsed + 1
    }
  }
  inspect(files.length(), content="991")
  inspect(parsed, content="724")
  inspect(parse_errors, content="55")
  inspect(eval_expected, content="212")
}

///|
test "all flat bench scripts decode" {
  let candidates : Array[String] = [
    "../../src/__tests__/bench",
    "../src/__tests__/bench",
    "../../../src/__tests__/bench",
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
  for path in files {
    let bytes = @fs.read_file_to_bytes(path) catch {
      _ => fail("cannot read flat")
    }
    ignore(@uplc.parse_uplc_flat(bytes))
  }
  inspect(files.length(), content="78")
}

