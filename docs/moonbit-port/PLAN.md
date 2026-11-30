# Plutus Machine → MoonBit 1.0 RC1 — Experiment Plan

**Status:** planning only — no port code written.
**Branch:** `experiment/moonbit-port` in `/media/bakon/data/Dev/HarmonicLabs/plutus-machine` (branched from `origin/main` `9440288`, v3.1.0).
**Rule:** this experiment never touches `main`/`master`. All work stays on branches in this repository. Nothing is pushed without Mike's go.
**Corrected intent (Michele, 2026-11-30):** reimplement the HarmonicLabs TypeScript `plutus-machine` in **MoonBit 1.0 RC1**, using **Selûne** (`CharlesHoskinson/selune`) as the agentic workflow. The earlier Groth16/PCD reading is dropped.

---

## 0. Executive summary

Port `@harmoniclabs/plutus-machine` v3.1.0 to MoonBit as an experimental, conformance-driven reimplementation:

- **Core:** UPLC term model, flat decoder, text parser, CEK machine, budget/cost accounting.
- **Builtins:** ~100 Plutus builtins, split into bignum/bytes/data, hashes/signatures, BLS12-381, and Plutus V4 additions.
- **Oracle:** the 991-case January 2026 Plutus conformance suite already in the TS repo (936 evaluated, 724 with exact budgets), plus the 78 flat benchmark scripts and the Aiken cross-check.
- **Workflow:** Selûne typed edits + `moon check` / `moon test` evidence gates, with a local hub whose `main` is seeded from the experiment branch so no real `main` is ever involved.

The TS package stays the source of truth until the MoonBit machine matches it. No production use.

**Hardest item:** BLS12-381 pairing (no MoonBit package exists). 171 conformance cases (all with budgets, ~23.6% of the 724 budgeted cases) depend on it. That is an explicit decision gate in Phase 7, not an assumption.

---

## 1. What the HarmonicLabs machine actually is

### 1.1 Public entry points (v3.1.0)

`src/index.ts` exports `BnCEK`, `CEKEnv`, `CEKFrames`, `CEKSteps`, `CEKValue`, `Machine`, `Recording`, `SourceMap`.

The live evaluation path is `Machine`:

- `Machine.eval(term)` — resets logs, runs to completion, returns `{ result, budgetSpent, logs }` (`src/Machine/Machine.ts:249`).
- `Machine.evalSimple(term)` — returns only the value (`:194`).
- `Machine.evalAsync(term, options)` — JS-only WebCrypto deferral for `sha2_256` and `ed25519` (`:264`); **out of scope for the first MoonBit port**.
- `new Machine(costModel, initialBudget?, options?)` — selects V1–V4 cost models and builds machine/builtin costs (`:138`).

`CEKSteps` and `CEKFrames` are exported legacy step/frame classes and are not used by `Machine`; they are not part of the port unless an external consumer needs them.

### 1.2 Evaluation loop

1. `startEvaluation` charges a fixed startup cost of `{cpu:100, mem:100}` and returns `Compute(NoFrame, env=undefined, term)` (`Machine.ts:342`).
2. `continueEvaluation` loops over states (`:371`):
   - `Compute` → `compute(ctx, env, term)`.
   - `Return` → `returnCompute(ctx, value)`; a `CEKError` value is ⊥ and halts immediately, even inside a frame (`:385-395`).
   - `Done` → spend the last unbudgeted steps and return the value (`:404`).
3. `compute` matches the UPLC term tag (`:449`):
   - `Var`: de Bruijn lookup in the persistent environment; unbound → error.
   - `Const`: wrap as `CEKConst`.
   - `Lambda`/`Delay`: capture the environment.
   - `Force`: push `FrameForce`.
   - `Application`: push `FrameAwaitFunTerm`, evaluate the function.
   - `Builtin`: produce a `PartialBuiltin` with zero args/forces.
   - `Constr`: evaluate fields left-to-right via `FrameConstr`.
   - `Case`: evaluate the scrutinee via `FrameCases`.
   - `Error`: immediate `CEKError`.
4. `returnCompute` (`:617`) resumes frames:
   - `FrameAwaitFunTerm` → evaluate argument under `FrameAwaitArg`.
   - `FrameAwaitArg`/`FrameAwaitFunValue` → `applyEvaluate`.
   - `FrameForce` → `forceEvaluate`.
   - `FrameConstr` → collect fields; when complete build `CEKConstr`.
   - `FrameCases` → dispatch:
     - `CEKConstr`: branch by constructor index.
     - `CEKConst`: only in lenient V4 (unless `strictV3`); converts the constant to an untagged constructor with `constantToUntaggedConstr`.
     - `CEKError`: propagate the error.
   - `transferArgStack` pushes fields as `FrameAwaitFunValue` frames (`:899`).
5. `applyEvaluate` (`:777`):
   - `CEKLambda` → extend env, evaluate body.
   - `PartialBuiltin` → check forces, append arg, and when arity is reached call `BnCEK.eval`; otherwise return a new partial builtin.
   - Any other value → “attempting to apply non-function value”.
6. `forceEvaluate` (`:845`): `CEKDelay` evaluates the delayed term; a `PartialBuiltin` increments `forces`, erroring if it already has all required forces.

### 1.3 Values, environments, errors

`src/CEKValue/`:

- `CEKConst` — `ConstType` + `ConstValue`; includes `Data`, list/pair, and BLS constants (`CEKConst.ts`).
- `CEKLambda` — body + captured `CEKEnv`.
- `CEKDelay` — delayed term + captured env.
- `CEKConstr` — constructor index (`bigint`) + values (`CEKConstr.ts`).
- `PartialBuiltin` — builtin tag + args + `forces` (`src/BnCEK/PartialBuiltin.ts`).
- `CEKError` — the ⊥ value.
- `discharge.ts` — turns a machine value back into a term (substitutes captured envs); needed to compare results.

`src/CEKEnv.ts`: a persistent linked list `{ value, next } | undefined`; `extendEnv` is O(1), lookup is O(de Bruijn index). `envDepth`/`envExtends` support recording/source maps.

`src/Machine/MachineState.ts` + `MachineContext.ts`: three state tags (`Compute`, `Return`, `Done`) and seven context frames (`NoFrame`, `FrameAwaitArg`, `FrameAwaitFunTerm`, `FrameAwaitFunValue`, `FrameForce`, `FrameConstr`, `FrameCases`). `FrameConstr` carries the remaining field terms and already-resolved values.

### 1.4 Builtins

`src/BnCEK/BnCEK.ts` (3,482 lines) is the builtin evaluator:

- `eval(tag, args)` → `_evalSwitch` (`:718`, `:745`), one case per builtin.
- `PartialBuiltin.getNRequiredArgsFor` hard-codes arity for every builtin (`PartialBuiltin.ts:53`), including `chooseData` = 6 and slicing = 3.
- `getNRequiredForces` (from `@harmoniclabs/uplc`) handles polymorphic builtins (`ifThenElse`, `chooseList`, etc.).
- Each builtin validates argument tags, charges its cost from the active cost model, computes the result, and returns a `CEKValue` or `CEKError`.
- Size accounting is in **Plutus 64-bit words**, not bytes: `intToSize`, `bsToSize`, `strToSize`, `dataToSize`, list/pair sizes, ledger `Value` sizes (`BnCEK.ts:44-215`).
- BLS builtins are present: G1/G2 add/neg/scalarMul/equal/hashToGroup/compress/uncompress, millerLoop, mulMlResult, finalVerify, and the two multiScalarMul variants.
- V4 builtins are present: `expModInteger`, `dropList`, arrays (`lengthOfArray`, `listToArray`, `indexArray`), Value builtins (`insertCoin`, `lookupCoin`, `unionValue`, `valueContains`, `valueData`, `unValueData`, `scaleValue`), bit operations, `ripemd_160`.

### 1.5 Cost models and budget

- `src/Machine/ExBudget.ts` — `{ cpu: bigint, mem: bigint }`, `unlimited = I64_MAX`, saturating `spent()`.
- `src/Machine/MachineCosts.ts` — maps `cek*` cost-model fields to per-term-step costs; startup 100/100.
- `src/Machine/BuiltinCosts/BuiltinCosts.ts` (1,150 lines) maps each builtin tag to a pair of cost functions (`mem`, `cpu`).
- `src/Machine/BuiltinCosts/costFunctions.ts` (501 lines) implements ~20 cost shapes (`FixedCost`, `Linear2InX`, `Quadratic3InZ`, `WithInteraction`, `ExpModCost`, …).
- Budgets are charged in batches: `slippage` = `0x7fffffff` when unlimited, 200 when restricted; `spendUnbudgetedSteps` sums per-tag counts and subtracts (`Machine.ts:415-447`).

### 1.6 Test oracle

In-repo:

- `src/__tests__/plutus_conformance_2026/` — 991 `.uplc` cases, each with `.expected` and (when evaluable) `.budget.expected`.
  - 936 evaluated cases, 55 parse-error cases, 724 exact budgets (`plutus_conformance_2026.test.ts`).
  - Results are compared after `dischargeCEKValue`; budgets must match exactly.
  - The suite uses the Plutus cost model of the time; 12 numbers are patched back.
- `src/__tests__/plutus_conformance/` — older copy, results-only.
- `src/__tests__/bench/*.flat` — 78 real scripts (auction, crowdfunding, escrow, stablecoin, uniswap, vesting, …).
- `aiken_crosscheck.test.ts` — flat script, Aiken-evaluated result and exact budget.
- `multiScalarMul.test.ts` — CIP-133 BLS multi-scalar-mul semantics and costs.
- `divisionCosts.pv11.test.ts` — protocol-version-dependent division costs.
- `bench.test.ts` — benchmark harness and recorded results.

This suite is the acceptance gate for the port. A MoonBit machine that “evaluates correctly” but costs differently is not done.

### 1.7 Dependency closure (what a faithful port must cover)

| Package | Source LOC (non-test) | Needed for |
|---|---:|---|
| `plutus-machine` | 9,763 | core |
| `@harmoniclabs/uplc` | 4,949 | AST, flat encoder/decoder, text parser, constants, builtin tags |
| `@harmoniclabs/plutus-data` | 941 | `Data` model, CBOR encode/decode, string parser |
| `@harmoniclabs/cardano-costmodels-ts` | 3,070 | V1–V4 cost models and defaults |
| `@harmoniclabs/crypto` | 18,002 | hashes, ed25519, secp256k1, BLS12-381, BLS ops |
| `@harmoniclabs/cbor` | 3,350 | only the CBOR subset used by `Data`/`ExBudget` |

Total TS surface is roughly **40k LOC**, but not all of it is needed. `evalAsync`, recording/source maps, the full CBOR package, and V1/V2 cost-model conversion can be deferred. Crypto is mostly covered by existing MoonBit packages except **BLS12-381**.

---

## 2. Target platform research

### 2.1 MoonBit 1.0 RC1 facts that affect the port

Verified against the installed pinned toolchain and Selûne's `docs/TOOLCHAIN-FACTS.md`:

- **Manifests:** `moon.mod.json` / `moon.pkg.json` are rejected by ordinary commands. Use `moon.mod` and `moon.pkg` DSL files. Local path dependencies resolve via `moon.work`; there is no lockfile — pin versions in `moon.mod`.
- **Module:** `name = "harmoniclabs/plutus_machine"`, `version`, `preferred_target = "native"` (underscore, not hyphen).
- **Package:** one directory = one package; `moon.pkg` holds `import { ... }` and `pkgtype(kind: "executable")`.
- **Syntax:** separate top-level declarations with `///|`; use `#derive(Debug, Eq)` **before** a type (trailing `derive(...)` is deprecated); `for ;; { ... }` for an infinite loop; `Int` is 32-bit; BigInt literals use `N`; bytes literals use `b"..."`; errors use `suberror`, `raise`, `try/catch/noraise`; `try!` panics.
- **Tests:** `test "name" { ... }` blocks; `inspect(value, content="...")` snapshots (`moon test --update`); black-box tests live in `*_test.mbt` and must qualify the package (`@pkg.symbol`); white-box tests in `*_wbtest.mbt`.
- **Targets:** `wasm`, `wasm-gc`, `js`, `native`, experimental `llvm` (no FFI). `FixedArray[Byte]`/`Bytes` map to `Uint8Array` on JS, `uint8_t*` on C. `moon test --target native|js|wasm-gc` works.
- **FFI:** `#external type`, `extern "C" fn ... = "symbol"`, `#borrow`/`#owned` annotations, native stubs via `options("native-stub": [...])`. Layout of structs/enums with payloads is unstable across FFI.
- **BigInt:** `moonbitlang/core/bigint` is in core; arithmetic, comparison, bit_length, `to_octets`, `to_string`, `from_int`, `from_int64`, `pow(exp, modulus~)`. This covers UPLC integers and budgets.

### 2.2 Available MoonBit packages and gaps

Probed by actually adding them to a scratch module and running tests:

| Need | Package | Status |
|---|---|---|
| BigInt | `moonbitlang/core/bigint` | core, works |
| SHA-256/512/1, HMAC, RIPEMD-160 | `moonbitlang/x/crypto` | works (`sha256(b"abc")` vector passed) |
| SHA3-256 / Keccak-f | `justinwongcn/experimental_crypto/sha3` | exists; `sha3_256` public, `keccak_256` internal (0x01 padding must be exposed/vendored) |
| BLAKE2b-224/256 | `justinwongcn/experimental_crypto/hash` | `blake2b(data, out_len)` and `blake2b_256` exist |
| Ed25519 verify | `justinwongcn/experimental_crypto/ed25519` | works with RFC 8032 vector 1; **experimental/unaudited** |
| secp256k1 ECDSA/Schnorr | `justinwongcn/experimental_crypto/secp256k1` | exists; needs Plutus-specific vectors |
| CBOR | `mizchi/cbor`, `2515050242/cbor`, `moonbitstack/moonjson/cbor` | exists but not needed in full; write the small Data encoder in-house |
| BLS12-381 | **none found** | blocker for full builtin parity |

Crypto caveat: `experimental_crypto` is explicitly educational and unaudited. The port must differential-test every primitive against the TS `@harmoniclabs/crypto` vectors and decide whether to vendor or reimplement for the experiment.

### 2.3 Selûne facts

- Repository cloned at `/media/bakon/data/Dev/HarmonicLabs/selune`, HEAD `1c8219d` (v0.2.0).
- Pins MoonBit `1.0.0-rc1+3c0520448` (`moon 0.1.20261126`, `moonc v1.0.0-rc1+3c0520448`). Our installed toolchain matches exactly.
- Workflow: `agentic propose --base <rev> --plan <plan.json>` → candidate; `validate` runs integrity gate + `moon check` + `moon test` in `bwrap`; `commit` CAS-lands the tree. Plans are JSON with `base`, `operations`, `read_set` (see Selûne README lines 122–153).
- Cells: `cells init-hub`, `create --base <ref>`, `run`, `submit`, `land`; land targets `refs/heads/main` hard-coded in `libs/cells/cmd/manager.mbt`. **Never point a hub at the real repository `main`.** Seed the hub's `main` from `experiment/moonbit-port`, land there, then push the hub `main` to `origin experiment/moonbit-port`.
- Protected paths: `held_out_tests/` and `obligations.mars`; the integrity gate rejects test deletion/weakening. Do not put the conformance fixtures under `held_out_tests/` unless that protection is intended.
- Doctor on this host: **Tier 0 READY** (moon/moonc pin match); Tier 1 partial — node 22.23.2 vs pin 26.13.1, bwrap 0.11.1 vs pin 0.13.1, `libsqlite3-dev` missing, clang present; Tier 2 (SMT/Quint/Lean) absent.
- `agentic` currently builds until `cli_stub.c` fails on `sqlite3.h`: **`libsqlite3-dev` is required for Selûne's native CLI**. `moon update` fixed the registry dependency but not this header. This is a Phase 0 setup decision (install the header or run Selûne on a Tier-1 host).

### 2.4 Environment recon (this host)

- Repo: `/media/bakon/data/Dev/HarmonicLabs/plutus-machine`, branch `experiment/moonbit-port`, clean, `node_modules` installed (435 packages).
- Toolchain: MoonBit pinned install in `~/.moon`; `moon version --all` matches Selûne's lock.
- Probe module: enum + BigInt + Bytes test passed on native, JS, and wasm-gc; `@crypto.sha256` vector passed; Ed25519 RFC vector passed.
- Selûne: cloned; doctor run; `agentic` blocked on `sqlite3.h`; no partition of the experiment has been delegated to it yet.

---

## 3. Port design

### 3.1 Repository layout

Keep the TS package untouched and put the experiment in a MoonBit module:

```text
moonbit/
  moon.mod                     # harmoniclabs/plutus_machine
  moon.pkg                     # root package imports (if needed)
  core/                        # budget, sizes, errors, byte helpers
  uplc/                        # term, constant, builtin tags, flat decoder, text parser
  data/                        # Data model + CBOR encoding
  costs/                       # cost model types, V3/V4 defaults, cost functions
  machine/                     # values, env, contexts, states, loop
  builtins/                    # int, bytes, string, list/pair, data, crypto, bls, value
  conformance/                 # native-only test runner
  build/                       # generated cost tables (checked in)
```

`moonbit/` is its own module so `moon check` does not see the TS tree. The TS `package.json` and `src/` remain authoritative and unchanged.

### 3.2 Type mapping

| TypeScript | MoonBit |
|---|---|
| `UPLCTermObj` union | `enum Term { Var(Int), Const(Constant), Lambda(Term), Apply(Term, Term), Delay(Term), Force(Term), Builtin(BuiltinTag), Constr(BigInt, Array[Term]), Case(Term, Array[Term]), Error }` |
| `ConstType` | `enum ConstType { Int, Bool, ByteStr, Str, Unit, List(ConstType), Pair(ConstType, ConstType), Data, BlsG1, BlsG2, BlsMlResult, Array(ConstType), Value }` |
| `ConstValue` | `enum ConstValue { Int(BigInt), Bool(Bool), Bytes(Bytes), Str(String), Unit, List(Array[ConstValue]), Pair(ConstValue, ConstValue), Data(Data), BlsG1(BlsG1), BlsG2(BlsG2), BlsMl(BlsMl), Array(Array[ConstValue]), Value(LedgerValue) }` |
| `CEKValueObj` | `enum Value { Const(Constant), Lambda(Term, Env), Delay(Term, Env), Constr(BigInt, Array[Value]), PartialBuiltin(BuiltinTag, Array[Value], Int), Error(CekError) }` |
| `CEKEnv` | `enum Env { Nil; Cons(Value, Env) }` (verify mutual recursion with `Value` in Phase 1; fall back to an `immut.List[Value]` if needed) |
| `MachineContext` | one `enum Context` with the seven frame variants |
| `MachineState` | `enum State { Compute(Context, Env, Term); Return(Context, Value); Done(Value) }` |
| `ExBudget` | `struct ExBudget { cpu : BigInt; mem : BigInt }` |
| `bigint` (JS) | `BigInt` for constants/budgets; `Int64`/`UInt64` for sizes and step counts |

### 3.3 Error strategy

The machine treats builtin failures as **values**, not host exceptions. MoonBit `raise` is convenient inside builtin helpers, but the boundary must convert:

```moonbit
pub suberror CekError {
  OutOfBudget
  UnboundVariable
  BadArgument(String)
  UnknownBuiltin
  ...
}

fn eval_builtin(tag : BuiltinTag, args : Array[Value], budget : ExBudget) -> Result[Value, CekError]
```

`Result` is explicit and keeps the ⊥-value semantics visible. Do not let a MoonBit exception escape `Machine.eval`.

### 3.4 Crypto strategy

- Hashes: start with `moonbitlang/x/crypto` and `experimental_crypto`; differential-test every function against Cardano vectors and the TS implementation. Vendor the packages into `moonbit/vendor/` only if versions move.
- Keccak-256: the SHA3 package has the Keccak-f permutation but exposes only SHA3 padding; add a small vendored `keccak_256` with `0x01` padding and test against the Ethereum empty-string hash.
- Ed25519/Secp256k1: use `experimental_crypto` for the experiment, but record in `PROGRESS.md` that it is unaudited. A production path would vendor an audited implementation or FFI to `libsodium`/`secp256k1`.
- BLS12-381: Phase 7 decision (pure MoonBit, FFI, or explicitly unsupported). Do not fake it with host calls in the core package; that would break wasm/js targets.

### 3.5 Data / CBOR

`Data` is a five-constructor tree (`Constr`, `Map`, `List`, `I`, `B`). `serialiseData` needs the canonical Plutus/CBOR encoding, including tags 121–127 and 1280+, definite lengths, and the map ordering rules. Implement a dedicated encoder/decoder in `data/cbor.mbt`; do not pull the full CBOR package for this. Test against `plutus-data` vectors and `serialiseData` conformance cases.

### 3.6 Text parser

The conformance fixtures are text. Port `@harmoniclabs/uplc`'s `parseUPLCText` (725 TS lines) rather than pre-converting fixtures, because the parser is needed for the expected-term comparison and for future tooling. Alternatively convert fixtures to flat and compare results via a manifest if the parser slips; the plan keeps text parsing in Phase 2 so the full suite is runnable.

### 3.7 Deferred / out of scope for the first experiment

- `evalAsync` WebCrypto deferral and pending values (JS-specific; a MoonBit machine can compute synchronously first).
- `Recording` and `SourceMap` (tracing, failure locations, program maps).
- V1/V2 cost-model conversion; start with V3 and V4 cost models.
- The legacy `CEKSteps`/`CEKFrames` classes.
- Text printer, npm packaging, and Cardano ledger integration.

These are named so they are not silently lost.

---

## 4. Phases

Every phase ends with `moon check --deny-warn`, `moon test --target native --deny-warn`, an entry in `PROGRESS.md`, and one commit on `experiment/moonbit-port`. Stop for approval at each gate.

### Phase 0 — Guardrails and toolchain (S)

**Goal:** a reproducible MoonBit module and a working Selûne path, without touching `main`.

Tasks:
- [ ] Confirm branch: `git rev-parse --abbrev-ref HEAD` = `experiment/moonbit-port`.
- [ ] Create `moonbit/moon.mod` (`name = "harmoniclabs/plutus_machine"`, `preferred_target = "native"`) and a root `moon.pkg`; `moon check --deny-warn` from `moonbit/`.
- [ ] Add `scripts/moonbit/test.sh` that exports `~/.moon/bin` and runs `moon check --deny-warn` + `moon test --target native --deny-warn`.
- [ ] Record Selûne doctor output and the `sqlite3.h` blocker in `PROGRESS.md`; install `libsqlite3-dev` only with operator approval, or document that Selûne runs on a Tier-1 host.
- [ ] If Selûne is usable: `./bin/selune agentic --repo <repo> --module moonbit propose ...` on a trivial rename and record the candidate/evidence IDs. If not, record the exact blocker and continue with plain git commits; Selûne integration is not allowed to block Phase 1.
- [ ] Verify no changes to `main`/`master`: `git log --oneline origin/main..HEAD` shows only experiment commits.

**Gate:** `moon check --deny-warn` passes on the empty module; `PROGRESS.md` has the doctor/blocker record; branch is clean.
**Commit:** `chore(moonbit): scaffold experiment module and tracking`.

### Phase 1 — Core primitives (S/M)

**Goal:** budget, size accounting, errors, byte/number helpers that every later phase uses.

Tasks:
- [ ] `core/budget.mbt`: `ExBudget` with `unlimited`, `zero`, `add`, `sub`, saturating `spent` at `I64_MAX`, JSON-ish formatting for tests.
- [ ] `core/sizes.mbt`: `int_to_size`, `bytes_to_size`, `string_to_size`, `data_to_size`, `list_to_size`, `pair_to_size`, ledger `Value` size/depth (port from `BnCEK.ts:44-215`).
- [ ] `core/errors.mbt`: `CekError` suberror and conversions.
- [ ] Tests: table-driven vectors copied from the TS implementation; saturation cases; zero/negative sizes.
- [ ] Confirm mutual recursion for `Env`/`Value` with a minimal compile probe; if MoonBit rejects it, switch `Env` to `immut.List[Value]` and record the decision.

**Gate:** `moon test` passes; `PROGRESS.md` records the exact vectors and the Env decision.
**Commit:** `feat(moonbit): budget, sizes, and CEK error primitives`.

### Phase 2 — UPLC model and decoders (L)

**Goal:** parse the same programs the TS machine parses.

Tasks:
- [ ] `uplc/term.mbt`: `Term`, `UPLCVersion`, term tags, `get_n_required_forces` for polymorphic builtins.
- [ ] `uplc/const.mbt`: `ConstType`, `ConstValue`, type checks/equality, `constant_to_untagged_constr` support.
- [ ] `uplc/builtin_tag.mbt`: all tags with their integer codes (port `UPLCBuiltinTag.ts`, 398 lines); add a round-trip test against the TS enum.
- [ ] `uplc/flat_decode.mbt`: bit-level reader + flat decoder (port `UPLCDecoder/index.ts`, `UPLCFlatUtils`, `BitUtils`).
- [ ] `uplc/text_parser.mbt`: port `parseUPLCText.ts` and helpers; support comments, bytestring hex, integers, strings, lists, data, version headers.
- [ ] Test: parse all 991 conformance fixtures; compare the parsed term shape/hash against the TS parser for a sample; decode the 78 `.flat` bench scripts and re-encode where the encoder is available.
- [ ] Record parse-only cases (55) as expected failures, not crashes.

**Gate:** all non-parse-error fixtures parse; flat scripts decode; `PROGRESS.md` records fixture counts and any parser divergence.
**Commit:** `feat(moonbit): UPLC terms, builtin tags, flat and text decoders`.

### Phase 3 — CEK core (L)

**Goal:** evaluate lambda/application/delay/force/constr/case without builtins.

Tasks:
- [ ] `machine/value.mbt`: `Value`, `Env`, extend/lookup, discharge.
- [ ] `machine/context.mbt`: seven frames and `transfer_arg_stack`.
- [ ] `machine/state.mbt` + `machine/loop.mbt`: `Compute`/`Return`/`Done`, error-halts-immediately rule.
- [ ] `machine/apply.mbt`: lambda application, partial application (stub builtins), force.
- [ ] `machine/constr_case.mbt`: constructor fields and case dispatch, including lenient case-over-const behind a `strict_v3` flag.
- [ ] Tests: a hand-picked set of conformance cases that need no builtins; result equality after discharge.
- [ ] Add a temporary `builtin_stub` that errors; ensure scripts needing builtins fail as errors, not host exceptions.

**Gate:** no-builtin subset result parity; no panics; `PROGRESS.md` lists the subset.
**Commit:** `feat(moonbit): CEK state machine without builtins`.

### Phase 4 — Machine costs and budget parity (M)

**Goal:** exact step and startup costs, before builtins.

Tasks:
- [ ] `costs/model.mbt`: machine step costs and V3/V4 `cek*` defaults (generate `costs/machine_costs.mbt` from `cardano-costmodels-ts`; the full builtin cost model lands in Phase 5).
- [ ] `costs/machine_costs.mbt`: map `cek*` parameters to per-tag `ExBudget`.
- [ ] `machine/budget.mbt`: startup 100/100, slippage batching, `remaining`, `peek`, `spent`, out-of-budget behavior.
- [ ] Tests: builtin-free fixtures with budgets; compare exact `{cpu, mem}` to the TS machine.
- [ ] Add a `costs/generate.mjs` script that regenerates the tables from the TS package; check in the generated file and its input hash.

**Gate:** exact budget parity on the builtin-free subset; generator reproducible.
**Commit:** `feat(moonbit): machine cost model and budget accounting`.

### Phase 5 — Builtins I: integers, bytes, strings, lists/pairs, data (L)

**Goal:** the non-crypto half of `BnCEK`.

Tasks:
- [ ] `builtins/arity.mbt`: the full arity/forces table; test every tag.
- [ ] `builtins/int.mbt`: add/sub/mul/div/quot/rem/mod/equals/less-than; Haskell division semantics; cost charging.
- [ ] `builtins/bytes.mbt`: append/cons/slice/length/index/equals/compare, `integerToByteString`/`byteStringToInteger`, bit ops, shifts/rotations, `replicateByte`, `countSetBits`, `findFirstSetBit`, `ripemd_160` wiring.
- [ ] `builtins/string.mbt`: append/equals/encode/decode UTF-8.
- [ ] `builtins/list_pair.mbt`: `mkCons`, head/tail/null, fst/snd, `chooseList`, `chooseUnit`, `trace`.
- [ ] `builtins/data.mbt`: constructors/destructors, `equalsData`, `serialiseData` with the in-house CBOR encoder, `mkPairData`/`mkNil*`.
- [ ] Tests: conformance builtin semantics for these groups, plus exact budgets.

**Gate:** these builtin groups pass result + budget; `PROGRESS.md` records per-group counts.
**Commit:** `feat(moonbit): integer, byte, string, list, and data builtins`.

### Phase 6 — Builtins II: hashes and signatures (M/L)

**Goal:** crypto builtins with Plutus semantics.

Tasks:
- [ ] Wire `sha2_256`, `sha3_256`, `blake2b_256`, `blake2b_224`, `keccak_256`, `ripemd_160`.
- [ ] Wire `verifyEd25519Signature` (3-arg order, error on bad length/point, strictness matching Cardano).
- [ ] Wire `verifyEcdsaSecp256k1Signature` and `verifySchnorrSecp256k1Signature`.
- [ ] Differential tests: RFC/known vectors + the conformance crypto cases + TS oracle.
- [ ] Record the `experimental_crypto` audit caveat in `PROGRESS.md`.

**Gate:** crypto fixtures result + budget; vector tests pass; no unaudited primitive is silently treated as production.
**Commit:** `feat(moonbit): hash and signature builtins`.

### Phase 7 — BLS12-381 decision gate (XL or deferred)

**Goal:** decide and implement (or explicitly exclude) the pairing builtins.

Options:
- **A. Pure MoonBit:** port Fp/Fp2/Fp6/Fp12, G1/G2, optimal ate pairing, hash-to-curve, compression. Largest effort; best target parity.
- **B. FFI:** bind `blst` for native + wasm, with a JS fallback; breaks pure-MoonBit portability and Selûne's cross-target tests unless carefully gated.
- **C. Explicit unsupported:** return a documented builtin error; skip BLS conformance cases; record the divergence.

Tasks:
- [ ] Measure the BLS conformance case count and the share of the suite blocked.
- [ ] Prototype one pairing equation (`millerLoop` + `finalVerify`) or one FFI call.
- [ ] Get Michele's decision; record it in `PROGRESS.md`.
- [ ] Implement the chosen path, or mark the phase `deferred` with the exact unsupported list.

**Gate:** decision recorded; either BLS fixtures pass or the exclusion is explicit and tested.
**Commit:** `feat(moonbit): BLS12-381 builtins` or `docs(moonbit): defer BLS12-381`.

### Phase 8 — Plutus V4 / Dijkstra builtins (M)

**Goal:** the V4 surface already in the TS machine.

Tasks:
- [ ] `case` over constants and the `strict_v3` gate.
- [ ] `expModInteger`, `dropList`, `lengthOfArray`, `listToArray`, `indexArray`.
- [ ] Value builtins: `insertCoin`, `lookupCoin`, `unionValue`, `valueContains`, `valueData`, `unValueData`, `scaleValue`, plus ledger `Value` size/depth.
- [ ] `bls12_381_G1/G2_multiScalarMul` (depends on Phase 7).
- [ ] V4 cost model selection and the `majorProtocolVersion` switch.
- [ ] Tests: V4 conformance subset + budgets.

**Gate:** V4 subset result + budget; strict-V3 rejection behaves like TS.
**Commit:** `feat(moonbit): Plutus V4 builtins and cost model`.

### Phase 9 — Full conformance, performance, packaging (M/L)

**Goal:** prove the port, then make it usable.

Tasks:
- [ ] Run the full 2026 suite: expect 936 results and 724 budgets, with only documented exceptions.
- [ ] Differential harness: run the same fixtures through the TS machine and the MoonBit machine; compare discharged results and budgets; write a JSON report.
- [ ] Run the 78 flat bench scripts; record native timing and budgets; compare with `bench_results`.
- [ ] Optimize only where the report shows a real bottleneck (BigInt allocation, env lookup, array copies).
- [ ] CLI: `moonbit/cmd/eval` accepts flat hex/file, prints result + `{cpu,mem}` JSON.
- [ ] Package checks: `moon check --deny-warn`, `moon test` on native/js/wasm-gc for core packages; conformance native-only.
- [ ] Update `PROGRESS.md` with final counts and commit hashes; update `docs/moonbit-port/README` if one is added.

**Gate:** full suite counts match (or every exception is listed), differential report attached, no regressions in TS, branch clean.
**Commit:** `feat(moonbit): full conformance and evaluation CLI`.

### Phase 10 — Handoff (S)

- [ ] Write `docs/moonbit-port/HANDOFF.md`: commands, known divergences, BLS decision, Selûne setup.
- [ ] Verify `git log origin/main..HEAD` contains only experiment commits.
- [ ] Ask Mike before any push; push only `experiment/moonbit-port`.

---

## 5. Test and evidence strategy

1. **Result parity:** discharge MoonBit values and compare structurally with the TS machine; for fixtures, compare against `.expected`.
2. **Budget parity:** exact `{cpu, mem}` equality. This is the main correctness signal and the easiest place for silent divergence.
3. **Differential harness:** a small TS script emits `{fixture, result_hash, cpu, mem}` JSON; MoonBit emits the same shape; compare in Python/Node.
4. **Vector tests:** hashes, signatures, BLS, CBOR, flat encoding.
5. **Selûne evidence:** when Tier 1 is available, `agentic validate` records `integrity_gate`, `whole_program_check`, `unit_tests`; the commit queue requires passing records bound to the candidate tree.

Every phase gate writes its counts and commit hash to `PROGRESS.md`.

---

## 6. Branch and tracking policy

- Experiment branch: `experiment/moonbit-port` (created from `origin/main` `9440288`).
- Phase branches (optional): `experiment/moonbit-port/p<N>-<slug>`, merged back into the experiment branch.
- Selûne hub: initialize a **local bare hub** whose `main` is seeded from `experiment/moonbit-port`; leave the real repo's `main`/`master` untouched. Push only `hub main → origin experiment/moonbit-port`.
- One commit per phase; message prefix `feat(moonbit):`, `test(moonbit):`, `docs(moonbit):`, `chore(moonbit):`.
- `PROGRESS.md` is the tracker: phase status, commit hash, evidence counts, open decisions.
- No push to GitHub without Mike's explicit go.

---

## 7. Risks and open decisions

| Risk | Impact | Mitigation |
|---|---|---|
| BLS12-381 has no MoonBit implementation | Phase 7 may be huge or deferred | Explicit decision gate; measure blocked cases first |
| `experimental_crypto` is unaudited | Wrong signature/hash semantics | Differential vectors; vendor only with a recorded caveat |
| Budget parity is subtle (word sizes, cost shapes, rounding) | Machine “works” but fails transactions | Budget is a first-class gate from Phase 4 onward; generated cost tables |
| MoonBit 1.0 RC1 syntax/tooling still moving | Churn, deprecations | Pin `1.0.0-rc1+3c0520448`; keep a compatibility note in `PROGRESS.md` |
| Text parser is a 725-line port | Full suite blocked if late | Phase 2; fallback is pre-converted flat fixtures + manifest |
| BigInt performance vs JS | Slower evaluations/benchmarks | Measure in Phase 9; optimize only hot paths |
| Selûne requires `libsqlite3-dev` + pinned bwrap/node | Agentic gates unavailable on this host | Phase 0 decision: install headers or run Selûne on a Tier-1 host; plain git commits remain valid |
| Selûne lands to `refs/heads/main` | Accidental main mutation | Local hub seeded from experiment branch; never connect hub to origin main |

**Open decisions for Michele:**
1. BLS12-381: pure MoonBit, FFI, or explicitly unsupported for the experiment?
2. Is `experimental_crypto` acceptable for the experiment, or must every primitive be vendored/reimplemented?
3. Should `evalAsync`/recording/source-map features be in scope at all, or is the core evaluator enough?
4. Is Selûne Tier 1 setup (install `libsqlite3-dev`, pinned bwrap/node) approved on this host, or should Selûne run elsewhere?

---

## 8. References

- Source: `/media/bakon/data/Dev/HarmonicLabs/plutus-machine` (v3.1.0, `origin/main` `9440288`).
- UPLC source: `/media/bakon/data/Dev/HarmonicLabs/uplc`.
- Data source: `/media/bakon/data/Dev/HarmonicLabs/plutus-data`.
- Cost models: `/media/bakon/data/Dev/HarmonicLabs/cardano-costmodels-ts`.
- Selûne: `/media/bakon/data/Dev/HarmonicLabs/selune` (`toolchain.lock`, `docs/TOOLCHAIN-FACTS.md`, README).
- MoonBit docs: <https://docs.moonbitlang.com/en/stable/language/>; BigInt: <https://mooncakes.io/docs/moonbitlang/core/bigint>.
- Conformance: `src/__tests__/plutus_conformance_2026/` (991 cases).
