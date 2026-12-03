# @harmoniclabs/plutus-machine — MoonBit

A MoonBit implementation of the Cardano Plutus Core **UPLC CEK machine**,
including the January 2026 Plutus conformance suite and Cardano cost-model
accounting.

This branch is a standalone MoonBit application. It does not contain the
TypeScript package, npm workspace, or Node tooling.

## Status

| Area | Result |
|---|---|
| Conformance fixtures parsed | 991 |
| Non-BLS success cases | 597/597 results + exact budgets |
| BLS12-381 success cases | 127/127 results + exact budgets |
| Flat benchmark scripts decoded | 78/78 |
| Tests | 31/31 native |

The machine is native-first. BLS12-381 and the conformance file runner use
native-only facilities.

## Architecture

```text
flat / text UPLC
      │
      ▼
uplc/     parse term, constants, builtin tags
      │
      ▼
machine/  CEK: Compute → Return → Done, frames, environments, builtins
      │
      ├── costs/   per-step and per-builtin budgets
      ├── data/    Plutus Data, CBOR, ledger Value
      └── core/    ExBudget, Plutus word sizes, CEK errors
      │
      ▼
discharge → comparable UPLC term + {cpu, mem}
```

The CEK loop is in `machine/machine.mbt`. Values, environments, frames and
states are the persistent data structures described in
`machine/value.mbt`, `machine/context.mbt` and `machine/state.mbt`.

## Layout

```text
core/          ExBudget, Plutus word sizes, CekError
data/          Data tree, CBOR encode/decode, LedgerValue
uplc/          terms, constants, 101 builtin tags, flat + text decoders
costs/         machine step costs and builtin cost specifications
machine/       CEK machine, builtin evaluator, hashes/signatures, BLS FFI
conformance/   fixture, machine, builtin and BLS tests
testdata/      Plutus 2026 fixtures and flat benchmark scripts
cmd/main/      native evaluation CLI
cmd/bench/     Blink Labs benchmark runner
scripts/       test and benchmark gates
```

`machine/native/blst/` vendors the portable C BLS12-381 implementation under
its Apache-2.0 license. `machine/native/bls_wrap.c` is the MoonBit C ABI layer.

## Requirements

- MoonBit `1.0.0-rc1+3c0520448` (`moon` CLI and `moonc`)
- A C compiler for the native BLS stub (clang or gcc)
- Linux x86-64 for the current native BLS path

Dependencies (from `moon.mod`):

- `moonbitlang/x@0.5.9`
- `justinwongcn/experimental_crypto@0.0.3` (hash/signature primitives; see its
  own security caveats upstream)

## Build and test

```bash
moon check --deny-warn
moon test --target native --deny-warn
```

Or run the gate:

```bash
./scripts/test.sh
```

The root module is `harmoniclabs/plutus_machine`; there is no `moon.work`.

`moon test --target js` / `wasm-gc` is not supported while BLS and the
conformance file runner are native-only.

## CLI

```bash
moon run cmd/main -- eval path/to/script.uplc
moon run cmd/main -- eval path/to/script.flat
```

`--text` and `--flat` override extension detection.

Output:

```text
result: integer 0
budget: cpu=16100 mem=200
```

Flat scripts commonly evaluate to a `delay` until their arguments are applied;
the CLI prints the discharged value kind in that case.

Exit codes:

- `0` — evaluation completed without a machine error
- `1` — machine error value
- `2` — usage, file read, or parse error

## Library usage

```moonbit
let (_, term) = @uplc.parse_uplc_flat(bytes)
let result = @machine.eval_with_budget(term)
let value = @machine.discharge_value(result.value())
let budget = result.budget()
```

Public entry points:

- `@uplc.parse_uplc_flat(bytes) : (UPLCVersion, Term)`
- `@uplc.parse_uplc_text(source) : (UPLCVersion, Term)`
- `@machine.eval(term) : Value`
- `@machine.eval_with_budget(term) : EvalResult`
- `@machine.discharge_value(value) : Term`
- `@machine.term_eq(a, b) : Bool`
- `@data.data_to_cbor(data)`, `@data.data_from_cbor(bytes)`
- `@costs.default_machine_costs()`, `@costs.builtin_costs(tag)`, `@costs.cost_at(spec, x, y, z)`

## UPLC coverage

- Terms: `Var`, `Const`, `Lambda`, `Apply`, `Delay`, `Force`, `Builtin`,
  `Constr`, `Case`, `Error`
- Constant types: integer, bytestring, string, unit, bool, list, pair, data,
  BLS G1/G2/MlResult, ledger Value, array
- Flat decoder with bit-level padding, chunked byte strings and data CBOR
- Text parser with comments, n-ary application, escapes, typed constants,
  Data/Value literals and BLS compressed elements
- 101 builtin tags with arity and required-force metadata

The text parser follows the current `@harmoniclabs/uplc` grammar; a surface
syntax change should be checked against the fixtures before changing the AST.

## Costs and budgets

`costs/machine_costs.mbt` contains the `cek*` machine costs (startup 100/100,
16,000 CPU / 100 memory per step). `costs/builtin_costs.mbt` contains generated
per-builtin cost specifications; `costs/cost_at.mbt` evaluates the cost
functions.

`Machine.eval_with_budget` counts each compute step and charges builtins at
dispatch. Budgets saturate at `I64_MAX`. There is no restricted-budget mode or
external cost-model selection yet; the defaults are the conformance cost model.

## BLS12-381 FFI

The BLS builtins are implemented by `machine/bls.mbt` and
`machine/bls_builtins.mbt` over `machine/native/bls_wrap.c` and vendored
portable blst C sources.

- Group values are held as 48-byte (G1) and 96-byte (G2) compressed bytes.
- Miller-loop results are 576-byte values.
- Scalars are reduced modulo the BLS12-381 group order before being passed to C.
- C ABI length parameters are `int32_t`; they are passed explicitly.
- `bls_server.c` uses blst's portable C limb path; no assembly object is needed.

BLS is native-only and is not available on the JS or wasm-gc targets.

## Benchmark

`cmd/bench` runs the Blink Labs `plutus_use_cases` corpus and emits the JSON
shape consumed by `cardano-plutus-vm-benchmark`:

```bash
git clone https://github.com/blinklabs-io/cardano-plutus-vm-benchmark /tmp/blinklabs-bench
./scripts/bench.sh /tmp/blinklabs-bench/data/plutus_use_cases /tmp/bench-full.json
PVB_TIER=eval ./scripts/bench.sh /tmp/blinklabs-bench/data/plutus_use_cases /tmp/bench-eval.json
```

The full tier times flat decode + evaluation; `PVB_TIER=eval` decodes once and
times evaluation only. `BENCH_WARMUP`, `BENCH_MIN_ITERS`, and `BENCH_BUDGET_MS`
control the loop (defaults 5, 50, 5000). The JSON can be converted with:

```bash
python3 /tmp/blinklabs-bench/parsers/parse_plutus_machine_json.py /tmp/bench-full.json
```

Results from the first run are in `docs/BENCHMARK.md`.

## Conformance suite

`testdata/plutus_conformance_2026` contains 991 `.uplc` fixtures with expected
results and exact budget files. `testdata/bench` contains 78 flat scripts.

The harness lives in `conformance/`:

- `conformance_wbtest.mbt` — parse all fixtures, decode all flat scripts
- `machine_wbtest.mbt` — 35 builtin-free machine results + budgets
- `builtins_wbtest.mbt` — non-BLS builtin results + budgets
- `bls_wbtest.mbt` — 127 BLS results + budgets
- `report_wbtest.mbt` — full-suite aggregate counts

Do not edit fixture expectations or budget files to make a test pass. If a
fixture is wrong, explain why before changing it.

## Limitations

- BLS12-381 is native-only (C FFI), not portable MoonBit.
- No flat encoder, so no re-encode round-trip from parsed terms.
- No `evalAsync`, WebCrypto, logs/traces, source maps, recording, or saved
  evaluations.
- No restricted budgets or cost-model selection in the CLI.
- The CLI evaluates a program term only; it does not apply script arguments
  from Data.
- `experimental_crypto` is a pinned dependency, not vendored or independently
  audited here.
- No CI workflow in this branch; `scripts/test.sh` is the local gate.

## Troubleshooting

- `moon: command not found` — add `$HOME/.moon/bin` to `PATH`.
- BLS link/compile failure — confirm `machine/native/blst/` is intact and the
  C compiler is available. `bls_server.c` must be compiled with the portable
  C path; do not add an assembly object.
- Conformance fixture not found — run from the repository root so the
  `testdata/` candidates resolve.

## License

The repository is Apache-2.0. Vendored blst keeps its own Apache-2.0 license
under `machine/native/blst/`.
