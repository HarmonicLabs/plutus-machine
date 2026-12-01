# Selûne replay — execution plan (Option B)

**Decision:** re-author the port through Selûne on the real repository.
**Branch:** `experiment/selune-replay`.
**Replay module:** `moonbit-selune/` (the current `moonbit/` port stays as the parity oracle).
**Root workspace:** `moon.work` now points at `moonbit-selune`.

---

## B0 — Real-repo Selûne bootstrap (done)

- Added root `moon.work` with `members = ["moonbit-selune"]`.
- Added `moonbit-selune/moon.mod` and the `core` package scaffold.
- Root `moon check --deny-warn` and `moon test --target native --deny-warn` pass (0 tests at scaffold).
- Ran Selûne on the **real repo root**:
  `agentic --repo <plutus-machine> --module moonbit-selune find --name replay_module`
  returned `def:moonbit-selune/core/fn/replay_module#1` with compiler-resolved provenance.
- Commits:
  - `cf863ea` — root workspace infrastructure
  - `6318673` — replay module scaffold
- Branch is clean; no push.

Selûne is now operating on the actual repository tree, not an isolated copy. The privileged Docker/bwrap-wrapper setup is only the execution sandbox.

---

## B1 — Core (first real replay)

**Status:** done through Selûne.

Candidate `cand:sha256:c7094c33b216af3c` added `data` + `core` (budget, errors, sizes, 9 tests) through five `ReplaceFileRegion` operations.
- validation handle: `hnd:val:5adf6a101ba09206`
- state: **`completed`**
- integrity gate: **passed** (candidate 9 tests)
- `whole_program_check`: **passed** — `ev:sha256:bd460a47ded2123503073df3a1197818c4b96b167b423db041f8a5b3f112f16a`
- `unit_tests`: **passed** — `ev:sha256:d6930ea104d54d45213968c25dce60f86f3f16ccf03cc72169613b2631ec53fc`
- commit evidence: `ev:sha256:6a9e8672d7a555a26427ff372db1bfa01e9229d1022bd4e36356d51acedab13b`
- landed revision: `182f2955bc82e16c5b4da570b1dfe62ac8032dfe`
- landing id: `land:sha256:443a708fafc2fbe8`
- after landing: `moon test --target native` = 9/9.

Selûne local patches required for this workspace shape (not upstreamed):
1. add `/lib64` and replace `.mooncakes` overlay with writable bind in the local bwrap wrapper;
2. `parse_moon_test_outcomes` also indexes the test-file basename, so `core/core_wbtest.mbt` matches the workspace-inventory `core_wbtest.mbt` key;
3. a debug copy of the unit-test output at `/tmp/selune-unit-output.txt` (diagnostic only).

These are tooling fixes, not port code.

---

## B2 — Data

**Status:** done through Selûne.

Candidate `cand:sha256:af0d7214bf77ec6d` added CBOR encode/decode and 2 tests.
- validation: `hnd:val:75d9c35bec7f92a5`, state **`completed`**, 11 candidate tests
- evidence: `ev:sha256:f782bf360ab6df5b38500a6d90b6a16178b4cb65d673b649bbf8802849ebf9be` (integrity), `ev:sha256:9a53ca0e022f240d7e7062dc915dc5f85997f5d8b22dfccb657a28eeafdbf179` (check), `ev:sha256:47baa0b76e0fd105044df2ced74d73dd14790f1d93f9afb90053cefb04326e63` (tests)
- landed revision: `0ea35d80f1a2586b2fd292e03901bdc43d9bdf89`
- landing id: `land:sha256:be09c07adf2e0c7f`
- post-landing `moon test --target native`: 11/11.

First candidate `cand:sha256:1af5e3f05220bf23` failed compile (`unused mut`) and was not committed; second candidate fixed negative-integer encoding to major-type 1 instead of a bignum tag.

## B3 — UPLC

**Status:** done through Selûne.

Landed in four candidates:
1. `cand:sha256:f04d55b44524deda` — terms, constants, 101 builtin tags, arity/forces; revision `7c1f423`; 13 tests. Validation `hnd:val:aa2d0b60e503316a`, completed.
2. `cand:sha256:359e19b0de6f3e1d` — `UplcError` + flat decoder using `data_from_cbor`; revision `74807dc`; validation `hnd:val:c06e8022d65ef863`, completed.
3. `cand:sha256:2cee63b16f83dda2` — text parser; revision `ea0f887`; 15 tests; validation `hnd:val:fbe8b96474b7fdbf`, completed.
4. `cand:sha256:7db52629de2e4c7c` — conformance gate; revision `e7cca73`; validation `hnd:val:1a75d0a3734c06a0`, completed.

Gate evidence for the final candidate:
`ev:sha256:8f6396c808609709ccf3ec30eea6da70e0b4577f2670c349aa700c0232451cb6` (integrity),
`ev:sha256:a3711cbcac428a27398b96dea73f84d890c5df9b861c7878195a27dbc0c8ae16` (check),
`ev:sha256:d66f3cac0b419ded7b75d044752ca1feb752a24b5c2a8b20fd915562e1a5a407` (tests).

- `all conformance fixtures parse`: 991 files, 724 success, 55 parse errors, 212 evaluation failures.
- `all flat bench scripts decode`: 78/78.
- Post-landing `moon test --target native`: **17/17**.
- Landing id: `land:sha256:a779ebf059445761`.

The `conformance` package needed `moonbitlang/x@0.5.9` added to the replay module and a root `.mooncakes` cache for the Selûne sandbox.

## B4 — Costs

**Status:** cost tables and cost-function primitives done; exact budget parity moves to B5 (needs the machine).

Candidate `cand:sha256:cb5bc2019f78a18d` added machine costs, generated builtin cost specs, `cost_at`, and 3 tests.
- validation: `hnd:val:182786c931e70185`, state **`completed`**, 20 candidate tests
- evidence: `ev:sha256:00008588097956557f7d5e8966cdf42c39330fe1fd6fb7096f05965ba6dc24c8` (integrity), `ev:sha256:5f3509731e3ab3963419688cce20ead91cad2f28486da73a5ac1e61c956ccaa0` (check), `ev:sha256:253d78ddd6d91a8d565373747d9947a10d90f4bdf3dc5b89c608ee338a7485a0` (tests)
- landed revision: `e55668f7b25a69e4ab62eb14e4c5e95e71e2b5bd`
- landing id: `land:sha256:dcdd3d24990e5a23`
- post-landing `moon test --target native`: 20/20.

Two earlier candidates failed compile because the test tried to construct `BuiltinTag` across the package boundary; the test now resolves the tag through `builtin_tag_from_string`.

## B5 — Machine

**Status:** done through Selûne; exact result/budget parity matches the reference port.

1. `cand:sha256:f5a79cb877c25f9c` — CEK core (values, frames, loop, apply/force/constr/case, discharge, equality) with a builtin stub; revision `e0f0a15`; 25 tests. Validation `hnd:val:0e3ac8da4cbf4de5`, completed.
2. `cand:sha256:1dd014f33565fad5` — full builtin evaluator, bits, ledger/Value, secp256k1, keccak; revision `2fca334`; 25 tests. Validation `hnd:val:8693a6ce9c4d3b2a`, completed. First validation failed because the root `.mooncakes` cache lacked `experimental_crypto`; copying the cache fixed it.
3. `cand:sha256:004901c27ca3b302` — machine + builtin conformance tests; revision `9fa13f5`; validation `hnd:val:7cb6006e83ea0389`, completed.

Final gate evidence:
- integrity `ev:sha256:e55dc67a6223c6a6c051cd5413fcbb529653a8f4f4e9de0d94ffe4bbf61a703f`
- check `ev:sha256:eb91acefff627e832e2bd6a78b7339760b0d0f320df58423d923c5942a7a60a0`
- tests `ev:sha256:e735cbd09047a9fe28977c04bc32e0bab1cf35c5584cd99aa035da1f715271f9`
- landing `land:sha256:2c135297b24a002e`

Results: **597/597 non-BLS fixtures** match results and exact budgets; 127 BLS success cases remain deferred by decision C. Post-landing `moon test --target native`: **28/28**.

String-07 was fixed separately: candidate `cand:sha256:778c2a70e4bf8fd9`, validation `hnd:val:4d6560da8b99bc3c`, revision `5d7efae`, landing `land:sha256:ba724d74490d4117`. The bug was in the conformance harness: `strip_comments` removed `--` inside a string literal. It now strips only lines whose first non-space is `--`. Non-BLS coverage is 597/597.

## B6 — Conformance harness

**Status:** done via B5c. The replay runs the 991-fixture parse gate, 78 flat decodes, 35 builtin-free machine results/budgets, non-BLS builtin results/budgets, and the full 2026 suite report.

## B7 — Swap

**Status:** ready for decision. Non-BLS 597/597 and BLS 127/127 pass results and exact budgets; 29/29 tests. Remaining caveat: BLS is native-only via blst FFI.
- select `moonbit-selune` as the port module,
- keep `moonbit` as reference until final review,
- update root `moon.work`, docs, and tracker.

---

## Per-candidate loop

```bash
# find symbol/digest
./bin/selune agentic --repo <repo> --module moonbit-selune find --name <symbol>

# write plan with base/digest and typed operations
./bin/selune agentic --repo <repo> --module moonbit-selune propose \
  --base "rev:$(git -C <repo> rev-parse HEAD)" --plan plan.json

./bin/selune agentic --repo <repo> --module moonbit-selune validate \
  --candidate <cand:sha256:...> --timeout-s 300

./bin/selune agentic --repo <repo> --module moonbit-selune commit \
  --candidate <cand:sha256:...>
```

Run inside the approved privileged Docker container with the local bwrap wrapper; no direct `patch`/editor edits to `moonbit-selune/**`.

---

## Guardrails

- No edits to `main`/`master`.
- `moonbit/**` remains read-only oracle during replay.
- Every landed phase has a candidate id and three passing evidence records.
- If a typed operation cannot express a file creation, the package/file scaffold is created once with empty stubs and all implementation bodies still go through Selûne.
- If B stalls on a module, record the blocker; do not fall back to manual edits silently.
