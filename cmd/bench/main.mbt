///|
fn env_int(name : String, fallback : Int32) -> Int32 {
  match @env.get_env_var(name) {
    Some(s) =>
      try @string.parse_int(s).to_int() catch {
        _ => fallback
      } noraise {
        n => n
      }
    None => fallback
  }
}

///|
fn eval_flat(bytes : Bytes) -> Unit raise {
  let (_, term) = @uplc.parse_uplc_flat(bytes)
  match @machine.eval(term) {
    @machine.Value::Error(_) => fail("machine error")
    _ => ()
  }
}

///|
fn eval_decoded(term : @uplc.Term) -> Unit raise {
  match @machine.eval(term) {
    @machine.Value::Error(_) => fail("machine error")
    _ => ()
  }
}

///|
fn run_script(
  path : String,
  eval_tier : Bool,
  warmup : Int32,
  min_iters : Int32,
  budget_ns : Double,
) -> String raise {
  let bytes = @fs.read_file_to_bytes(path) catch { _ => fail("read") }
  let mut decoded : @uplc.Term? = None
  if eval_tier {
    let (_, term) = @uplc.parse_uplc_flat(bytes)
    decoded = Some(term)
    for _ in 0..<warmup {
      eval_decoded(term)
    }
  } else {
    for _ in 0..<warmup {
      eval_flat(bytes)
    }
  }
  let samples : Array[Int64] = []
  let started = @corebench.monotonic_clock_start()
  while samples.length() < min_iters ||
        @corebench.monotonic_clock_end(started) * 1000.0 < budget_ns {
    let t0 = @corebench.monotonic_clock_start()
    if eval_tier {
      match decoded {
        Some(term) => eval_decoded(term)
        None => fail("missing decoded term")
      }
    } else {
      eval_flat(bytes)
    }
    samples.push((@corebench.monotonic_clock_end(t0) * 1000.0).to_int64())
  }
  samples.sort()
  let mut sum = 0.0
  for sample in samples {
    sum = sum + sample.to_double()
  }
  let mean = sum / samples.length().to_double()
  let median = if samples.length() % 2 == 0 {
    (
      samples[samples.length() / 2 - 1].to_double() +
      samples[samples.length() / 2].to_double()
    ) /
    2.0
  } else {
    samples[samples.length() / 2].to_double()
  }
  let mut variance = 0.0
  for sample in samples {
    variance = variance +
      (sample.to_double() - mean) * (sample.to_double() - mean)
  }
  let stddev = (variance / samples.length().to_double()).sqrt()
  let name = path.split("/").last().unwrap_or(path)
  ignore(name)
  let base = path.split("/").last().unwrap_or(path)
  let short = base[:base.length() - 5]
  "{\"name\":\"\{short}\",\"mean_ns\":\{mean.to_int64()},\"median_ns\":\{median.to_int64()},\"min_ns\":\{samples[0]},\"max_ns\":\{samples[samples.length() - 1]},\"stddev_ns\":\{stddev.to_int64()},\"iterations\":\{samples.length()}}"
}

///|
fn main {
  let args = @env.args()
  let data = if args.length() > 1 {
    args[1]
  } else {
    @env.get_env_var("BENCH_DATA").unwrap_or("data/plutus_use_cases")
  }
  let out = if args.length() > 2 {
    args[2]
  } else {
    @env.get_env_var("BENCH_OUT").unwrap_or("bench.json")
  }
  let eval_tier = @env.get_env_var("PVB_TIER").unwrap_or("") == "eval"
  let warmup = env_int("BENCH_WARMUP", 5)
  let min_iters = env_int("BENCH_MIN_ITERS", 50)
  let budget_ns = env_int("BENCH_BUDGET_MS", 5000).to_double() * 1_000_000.0
  let names = @fs.read_dir(data) catch {
    _ => {
      println("cannot read \{data}")
      @env.exit(1)
    }
  }
  let files : Array[String] = []
  for name in names {
    if name.has_suffix(".flat") {
      files.push(name)
    }
  }
  files.sort()
  let entries : Array[String] = []
  let mut failed = 0
  for file in files {
    let path = data + "/" + file
    try {
      entries.push(run_script(path, eval_tier, warmup, min_iters, budget_ns))
      println("\{file} ok")
    } catch {
      _ => {
        println("\{file} failed")
        failed = failed + 1
      }
    }
  }
  let body = entries.join(",")
  @fs.write_string_to_file(out, "{\"benchmarks\":[\{body}]}") catch {
    _ => {
      println("cannot write \{out}")
      @env.exit(1)
    }
  }
  println("\{entries.length()} scripts, \{failed} failed -> \{out}")
}
