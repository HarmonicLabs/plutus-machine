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

Target: `moonbit-selune/uplc/` — terms, constants, 101 builtin tags, flat decoder, text parser.

Gate: 991 fixture parses, 78 flat decodes.

## B4 — Costs

Target: `moonbit-selune/costs/` — machine costs, cost specs/functions, arity/forces.

Gate: exact budgets on the 35 builtin-free fixtures.

## B5 — Machine

Target: `moonbit-selune/machine/` — CEK, builtins, crypto, V4, discharge/equality.

Gate: 596/597 non-BLS results and budgets; BLS remains decision C unless changed.

## B6 — Conformance harness

Target: `moonbit-selune/conformance/` — fixture runner against `../../src/__tests__`.

Gate: full report, exact counts.

## B7 — Swap

Only after parity:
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
