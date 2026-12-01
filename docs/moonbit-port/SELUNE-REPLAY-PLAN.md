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

Target: `moonbit-selune/core/` — `ExBudget`, size functions, `CekError`.

Order:
1. Create the package's function stubs through a Selûne candidate (or scaffold empty signatures once, then typed edits).
2. `agentic propose` for each body group: budget struct/methods, sizes, errors.
3. `agentic validate` on each candidate; require integrity/check/test passed.
4. `agentic commit` to `experiment/selune-replay`; record candidate/evidence ids.

Gate: 10/10 native tests from the oracle's core suite, exact vectors, no direct edits under `moonbit-selune/core/`.

---

## B2 — Data

Target: `moonbit-selune/data/` — `Data`, `LedgerValue`, CBOR encode/decode.

Gate: data sizes and CBOR round-trips; `serialiseData` vectors.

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
