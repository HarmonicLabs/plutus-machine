# AGENTS.md — plutus-machine MoonBit

Instructions for any agent or developer changing this repository.

## Scope

This branch is a standalone MoonBit application. It intentionally has no
TypeScript, npm, Node, Jest, or web build tooling.

- Language: MoonBit 1.0 RC1 (pinned `1.0.0-rc1+3c0520448`).
- Target: native first.
- Module root: repository root (`moon.mod`), module name
  `harmoniclabs/plutus_machine`.
- Do not add Node tooling or a `package.json`.
- Do not commit to `main`/`master`; work on `experiment/*` branches.
- No push without the operator’s explicit go.

## Gate

Run from the repository root:

```bash
moon check --deny-warn
moon test --target native --deny-warn
```

or:

```bash
./scripts/test.sh
```

Every change must leave those green. The conformance tests are the oracle:

- 991 fixtures parsed (55 parse errors, 212 evaluation failures)
- 597/597 non-BLS results + budgets
- 127/127 BLS results + budgets
- 78/78 flat scripts decode
- 31/31 tests

Never weaken a test or edit `testdata/**` expectations to pass. If a fixture is
genuinely wrong, stop and explain why before changing it.

## Layout and ownership

| Path | Responsibility |
|---|---|
| `core/` | `ExBudget`, Plutus word sizes, `CekError` |
| `data/` | `Data`, CBOR encode/decode, `LedgerValue` |
| `uplc/` | Terms, constants, builtin tags, flat/text decoders |
| `costs/` | Machine step costs, generated builtin costs, `cost_at` |
| `machine/` | CEK, builtin dispatch, crypto, BLS FFI, discharge/equality |
| `conformance/` | Fixture and budget tests |
| `testdata/` | Immutable Plutus conformance fixtures and flat scripts |
| `cmd/main/` | Evaluation CLI |
| `scripts/` | Local gate |

Do not create a second implementation module. Do not reintroduce
`moonbit-selune/`, `moon.work`, or the old TypeScript oracle.

## MoonBit conventions

- Manifests are `moon.mod` / `moon.pkg` DSL, never JSON.
- Use `#derive(...)` before an enum/struct; the old trailing `derive` form is
  deprecated.
- Constructors of enums defined in another package are read-only. Expose
  constructor helpers from the owning package (`uplc/term.mbt`,
  `const_value.mbt`, `data/data.mbt`).
- Array mutation does not require `mut` on the binding; `Bytes` has no
  `op_set`.
- `BigInt` shifts take an `Int` count, not a `BigInt`.
- `String::length()` is UTF-16 units; string sizing must count code points.
- Native C FFI parameters that are pointers need `#borrow(...)`.
- An executable package needs `pkgtype(kind: "executable")`.
- `@env.args()` includes the executable path; the CLI strips it in `main`.
- Avoid `unused_constructor` warnings: constructor helpers keep variants used
  under `--deny-warn`.

## Machine invariants

- Preserve the CEK frame order. In particular:
  - `FrameAwaitArg` applies the stored function to the current value.
  - `FrameAwaitFunValue` applies the current value to the stored argument.
- `Value::Error` halts immediately; do not continue evaluating.
- Enforce builtin required forces before applying arguments.
- `discharge_value` must substitute captured environments at the correct
  de Bruijn depth.
- Budget accounting must stay exact: one compute step per term, startup
  100/100, per-tag `cek*` costs, builtins charged at dispatch.

## Costs

- `costs/machine_costs.mbt` and `costs/builtin_costs.mbt` are generated from
  the Cardano cost model. Do not hand-tune numbers to make one fixture pass.
- `cost_at` implements the cost-function shapes. If a new shape appears, add
  the shape and a unit test.
- Multi-scalar-mul costs use scalar and point counts, not list memory sizes.

## BLS FFI

- BLS lives in `machine/bls.mbt`, `machine/bls_builtins.mbt`, and
  `machine/native/`.
- `machine/native/blst/` is vendored Apache-2.0 code. Keep its license intact.
- Use the portable C limb path (`bls_server.c` with `__BLST_NO_ASM__`); do not
  add an assembly stub or external `-lblst` link flag.
- C ABI lengths are `int32_t` and must be passed explicitly from MoonBit.
- Group values are compressed bytes; scalars are reduced modulo the BLS order.
- BLS is native-only. Do not pretend JS/wasm-gc parity.

## CLI

`cmd/main/main.mbt` is intentionally small:

```bash
moon run cmd/main -- eval <file.uplc|file.flat> [--text|--flat]
```

Keep argument parsing, file reads and parse failures as exit code `2`; machine
errors exit `1`; success exits `0`.

## Dependencies and licenses

- `moonbitlang/x@0.5.9` — standard extensions.
- `justinwongcn/experimental_crypto@0.0.3` — third-party crypto. It is not
  audited by this project. Do not expand its use without a differential test
  and a recorded caveat.
- `machine/native/blst/` — Apache-2.0; retain `LICENSE`.
- `testdata/` — Plutus conformance fixtures; keep provenance and do not
  relicense.

## Adding a package

1. Create the directory with `moon.pkg`.
2. Add imports by module-absolute path, e.g.
   `"harmoniclabs/plutus_machine/core" @core`.
3. Add the package to the dependency graph only where needed.
4. Add a focused test in `_wbtest.mbt` or package `_test.mbt`.
5. Run the full gate before committing.

## Ponytail rule

Smallest complete change. Do not add options, abstractions or config nobody
asked for. Fix the root cause once in the shared code. New non-trivial logic
gets one small test. Record known shortcuts as:

```text
shortcut: <limit>, upgrade when <condition>
```
