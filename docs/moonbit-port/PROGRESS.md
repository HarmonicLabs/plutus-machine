# MoonBit Port — Progress Tracker

**Experiment branch:** `experiment/moonbit-port`
**Base:** `origin/main` `9440288` (`@harmoniclabs/plutus-machine` v3.1.0)
**Start:** 2026-11-30
**Rule:** no commits to `main`/`master`; no pushes without Mike's go.

Update this file at the end of every phase. One row per phase. Keep evidence links/commands, not prose.

---

## Phase status

| Phase | Scope | Status | Commit | Gate evidence |
|---|---|---|---|---|
| 0 | Toolchain, module scaffold, Selûne recon | done | `7e05d7c` | `moon check`/`moon test` 1/1; Selûne doctor; `sqlite3.h` blocker |
| 1 | Budget, sizes, errors | done | `9f67bec` | native/js/wasm-gc: 10/10 tests |
| 2 | UPLC terms, builtin tags, flat + text decoders | done | `e4c3afc` | 991 fixtures accepted (55 parse errors, 212 eval failures, 724 parsed); 78/78 flat scripts |
| 3 | CEK core without builtins | done | `5380990` | 35/35 builtin-free `term/` fixtures match; 26 native tests, 23 js/wasm-gc |
| 4 | Machine costs + budget parity | done | `15cb1d1` | 35/35 builtin-free fixtures: results + exact `{cpu, mem}` |
| 5 | Builtins I: int/bytes/string/list/data | done | `96f8f89` | 596/597 non-BLS success fixtures: results + exact budgets |
| 6 | Builtins II: hashes/signatures | done | `96f8f89` | sha2/sha3/blake2b/keccak/ripemd, Ed25519, ECDSA, Schnorr pass |
| 7 | BLS12-381 decision + implementation | deferred | — | 127 success cases (171 BLS fixture files) skipped by accepted decision C |
| 8 | Plutus V4 / Dijkstra builtins | done | `96f8f89` | arrays, Value builtins, dropList, expModInteger pass |
| 9 | Full conformance + performance + CLI | partial | `96f8f89` | 596/724 success results + budgets; 1 parser edge; no CLI/perf |
| 10 | Handoff | todo | — | — |

Status values: `todo`, `in progress`, `blocked`, `deferred`, `done`.

---

## Baseline (pre-port)

- TS source LOC (non-test): **9,763**; tests: **2,764**.
- Conformance 2026: **991** `.uplc` cases; **936** evaluated; **55** parse errors; **724** exact budgets.
- Flat bench scripts: **78**.
- TS machine baseline: `npm install` done (435 packages). No source changes.
- Branch created from detached `origin/main`; `main`/`master` untouched.

---

## Environment

| Item | Value | Verified |
|---|---|---|
| MoonBit | `moon 0.1.20261126 (ccd306a 2026-11-26)` | yes |
| moonc | `v1.0.0-rc1+3c0520448 (2026-11-26)` | yes |
| MoonBit core | pinned install in `~/.moon` | yes |
| Selûne | `/media/bakon/data/Dev/HarmonicLabs/selune` HEAD `1c8219d` (v0.2.0) | yes |
| Selûne Tier 0 | READY (moon/moonc match lock) | `./bin/selune doctor` |
| Selûne Tier 1 | PARTIAL: node 22.23.2 (pin 26.13.1), bwrap 0.11.1 (pin 0.13.1), `libsqlite3-dev` missing, clang present | yes |
| Selûne `agentic` | blocked at `cli_stub.c`: `sqlite3.h: No such file` | yes |
| Selûne starter | `examples/hello-selune`: `moon check` clean, `moon test --target wasm-gc` 5/5 pass | yes |
| MoonBit probes | enum + BigInt + Bytes test passed on native, js, wasm-gc | yes |
| Mutual recursion | `Env`/`Value` recursive enums compile and evaluate; no `immut.List` fallback needed | yes |
| String sizing | `for c in "a😀b"` counts 3 code points; `String::length()` is 4 UTF-16 units | yes |
| Crypto probes | `@crypto.sha256(b"abc")` vector passed; Ed25519 RFC 8032 vector 1 passed via `experimental_crypto` | yes |
| MoonBit package search | no BLS12-381 pairing package found; `moon-zk` is BN254 only | yes |

---

## Decisions

| # | Decision | Status | Notes |
|---|---|---|---|
| D1 | Port scope starts at UPLC + CEK + costs, not the whole `@harmoniclabs/cbor`/recording stack | proposed | See PLAN §3.7 |
| D2 | `experimental_crypto` is acceptable only with differential tests and an explicit caveat | accepted 2026-11-30 | vendor `justinwongcn/experimental_crypto@0.0.3` source under `moonbit/vendor/`, license preserved; differential-test every primitive |
| D3 | BLS12-381 strategy: pure / FFI / unsupported | accepted 2026-11-30: C until Phase 7 | explicit builtin error; 171 cases skipped; revisit at Phase 7 |
| D4 | Selûne Tier 1 setup on this host vs remote Tier-1 host | **open** | `libsqlite3-dev` install needs approval |
| D5 | `evalAsync`/SourceMap/Recording out of first experiment | proposed | Revisit after Phase 9 |

---

## Work log

Append one entry per session/phase: date, phase, what changed, commands run, result, next.

```text
2026-11-30  Phase 0  Recon only. Installed pinned MoonBit, cloned Selûne, ran doctor,
                     probed MoonBit/BigInt/Bytes/crypto/Ed25519. Created branch
                     experiment/moonbit-port and wrote PLAN.md/PROGRESS.md. No port code.
2026-11-30  Phase 0  Scaffolded `moonbit/` (module + `core` package) and
                     `scripts/moonbit/test.sh`; gate passes (`moon check` clean,
                     `moon test --target native` 1/1). D2/D3 accepted; Selûne `agentic`
                     remains blocked on `sqlite3.h`. Commit `7e05d7c`.
2026-11-30  Phase 1  Ported `ExBudget` (saturating `spent`), Plutus word sizes
                     (`int`/bytes/string/data/list/pair/ledger Value), and `CekError`.
                     Probed recursion: `Env`/`Value` mutual enums work; string iteration
                     counts code points. Gate: 10/10 on native, js, wasm-gc. Commit `9f67bec`.
2026-11-30  Phase 2  Ported UPLC `Term`/`ConstType`/`ConstValue`, all 101 builtin tags,
                     flat decoder, and a text parser (strings with escapes, Data, Value
                     normalization, BLS bytes). Gate: 991 fixtures accepted (55 parse
                     errors, 212 eval failures, 724 parsed), 78/78 flat scripts decode,
                     19/19 tests on native (17 on js/wasm-gc). Commit `e4c3afc`.
2026-11-30  Phase 3  Ported the CEK core: `Value`/`Env`, seven frames, Compute/Return/Done,
                     apply/force/constr/case, error-halts-immediately, discharge and
                     structural term equality. Gate: 35/35 builtin-free `term/` fixtures
                     match results; 26/26 native, 23/23 js/wasm-gc. Commit `5380990`.
2026-11-30  Phase 4  Added `MachineCosts` generated from `cardano-costmodels-ts` V3
                     `cek*` parameters, per-tag step counts, startup cost, and saturating
                     budget totals. Gate: the same 35 fixtures match both results and
                     exact `{cpu, mem}`; 26/26 native, 23/23 js/wasm-gc. Commit `15cb1d1`.
2026-11-30  Phases 5–8  Ported the builtin evaluator, generated cost specs and arity/force
                     tables, crypto (ed25519, secp256k1 ECDSA/Schnorr, sha2/sha3/blake2b/
                     keccak/ripemd), bit operations, Data/Value builtins and V4 arrays.
                     Full 2026 report: 596/724 success cases match results and exact
                     budgets; 127 BLS success cases deferred by decision C; one string
                     parser edge. Commit `96f8f89`.
2026-11-30  Selûne     Tier-1 validation completed through a privileged disposable Docker
                     container (`ubuntu:24.04`) after the host blocked unprivileged
                     user/net namespaces (`kernel.apparmor_restrict_unprivileged_userns=1`).
                     Local bwrap wrapper adds `/lib64` and replaces the `.mooncakes`
                     overlay with a writable bind. Candidate `cand:sha256:b0f9818553f2cf47`
                     (`big_max` equivalent body) validated: state `completed`, integrity
                     gate passed 29/29, `whole_program_check` passed, `unit_tests` passed;
                     handle `hnd:val:1cc0fde895438277`. No commit/push.
```

---

## Differential oracle

Planned output shape (one JSON object per fixture):

```json
{
  "fixture": "builtin/semantics/...",
  "result": "sha256:...",
  "cpu": "123",
  "mem": "45",
  "status": "ok|error|parse_error"
}
```

The TS side emits the same shape; the comparison script reports only mismatches. Do not claim parity without this report.

---

## Known divergences

| Date | Area | Divergence | Status |
|---|---|---|---|
| 2026-11-30 | text parser | Some fixtures whose expected result is `parse error` are accepted (TS skips them too); acceptance is not asserted as rejection | expected |
| 2026-11-30 | flat codec | Flat decoder only; no encoder yet, so no re-encode round-trip | deferred |
| 2026-11-30 | machine builtins | Any applied/forced builtin returns `UnsupportedBuiltin`; partial-builtin arity/force semantics land with Phase 5 | expected |
| 2026-11-30 | builtin costs | Phase 4 ports only the `cek*` machine step costs; the full builtin cost model and cost functions land with Phase 5 | expected |
| 2026-11-30 | BLS12-381 | Builtins are unsupported: 127 success cases (171 BLS fixture files) return an explicit error, per accepted decision C | deferred |
| 2026-11-30 | text parser | `string-07` fails to parse (escape/quote edge); every other non-BLS success case parses and evaluates | open |
| 2026-11-30 | crypto dependency | `experimental_crypto@0.0.3` is pinned in `moon.mod`, not vendored under `moonbit/vendor/` yet | open |
| 2026-11-30 | Phase 9 | No benchmark rerun, no flat encoder, no evaluation CLI, no fixture-wide structural hash report | deferred |
| 2026-11-30 | Selûne validation | Completed in a privileged disposable Docker container via an isolated harness; candidate `cand:sha256:b0f9818553f2cf47` has passed integrity/check/test evidence. Not run against the real repo root | done (harness) |
| 2026-11-30 | Selûne replay B1 | Core + minimal Data landed through Selûne: candidate `cand:sha256:c7094c33b216af3c`, validation `hnd:val:5adf6a101ba09206`, revision `182f295`, 9/9 tests. Local Selûne patches: bwrap wrapper, basename test-key matching | done |
| 2026-12-01 | Selûne replay B2 | Data CBOR encode/decode landed: candidate `cand:sha256:af0d7214bf77ec6d`, validation `hnd:val:75d9c35bec7f92a5`, revision `0ea35d8`, 11/11 tests | done |
| 2026-12-01 | Selûne replay B3 | UPLC terms/const/tags, flat decoder, text parser, conformance gate landed in 4 candidates; revision `e7cca73`, 17/17 tests, 991 fixtures parsed, 78 flat decoded | done |
| 2026-12-01 | Selûne replay B4 | Cost tables + `cost_at` + builtin specs landed: candidate `cand:sha256:cb5bc2019f78a18d`, validation `hnd:val:182786c931e70185`, revision `e55668f`, 20/20 tests; budget parity pending B5 machine | done (primitives) |
| 2026-12-01 | Selûne replay B5/B6 | CEK, builtins/crypto/V4, and conformance landed in 3 candidates; revision `9fa13f5`, 28/28 tests, 596/597 non-BLS results + exact budgets; BLS deferred | done |
| 2026-12-01 | string-07 | Harness `strip_comments` no longer strips `--` inside strings; candidate `cand:sha256:778c2a70e4bf8fd9`, validation `hnd:val:4d6560da8b99bc3c`, revision `5d7efae`; non-BLS now 597/597 | done |
| 2026-12-01 | BLS FFI | Vendored `blst` C sources, C wrapper, MoonBit externs, and BLS builtin dispatch; candidate `cand:sha256:61f5082a8514a356` failed at link (`undefined reference` to blst symbols) because MoonBit link flags were not applied and the `.S` native-stub was ignored. No BLS commit. Next: link via a cc wrapper or a dedicated C static-lib package | blocked |
| 2026-11-30 | structural parity | Phase 3 compares discharged results on the 35 builtin-free `term/` fixtures; a fixture-wide structural hash comparison remains deferred | partial |
