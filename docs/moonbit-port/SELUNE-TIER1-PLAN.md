# Selûne Tier 1 + `agentic validate` on Phase 4

**Status:** plan only — nothing installed or run.
**Target repo:** `/media/bakon/data/Dev/HarmonicLabs/plutus-machine`, branch `experiment/moonbit-port`.
**Selûne:** `/media/bakon/data/Dev/HarmonicLabs/selune`, HEAD `1c8219d`.
**Chosen phase:** Phase 4 (machine costs + exact budget parity).
**Rule:** this is a validation rehearsal. It does not touch `main`/`master`, does not push, and does not replace the real MoonBit gate on the port branch.

---

## Goal

Make Selûne's native `agentic` CLI run, then use it to validate one small, behaviour-neutral candidate against the Phase 4 MoonBit tree:

- `agentic propose` builds a candidate from a `ReplaceBody` edit.
- `agentic validate` runs the integrity gate plus `moon check` and `moon test` in the bwrap sandbox.
- Evidence must record `passed` for `integrity_gate`, `whole_program_check`, and `unit_tests`.

**Why an isolated copy:** Selûne's `agentic validate` runs `moon check`/`moon test` at the **candidate worktree root**. The port's MoonBit module lives in `moonbit/`, while the repo root is a TypeScript package with no `moon.mod`. Running Selûne against the real repo root would fail before compiling anything. A disposable copy whose root is the MoonBit module proves the tooling without changing the port's layout.

---

## Phase 0 — Install `libsqlite3-dev`

**What:** Selûne's native `agentic` CLI links SQLite; the current failure is `fatal error: sqlite3.h: No such file`.

Steps:
- [ ] Confirm host/package manager:
  ```bash
  cat /etc/os-release
  dpkg -s libsqlite3-dev 2>/dev/null | head
  ```
- [ ] Install headers and library (needs sudo approval):
  ```bash
  sudo apt-get update
  sudo apt-get install -y libsqlite3-dev
  ```
- [ ] Verify the header and link path:
  ```bash
  pkg-config --cflags --libs sqlite3
  printf '#include <sqlite3.h>\nint main(void){return sqlite3_libversion_number()>0?0:1;}' \
    | cc -x c - -lsqlite3 -o /tmp/sqlite3-probe && /tmp/sqlite3-probe; echo $?
  ```
- [ ] Re-run the Selûne doctor:
  ```bash
  cd /media/bakon/data/Dev/HarmonicLabs/selune
  export PATH="$HOME/.moon/bin:$PATH"
  ./bin/selune doctor
  ```
  Expected: `libsqlite3` becomes `[OK]`. Node 22 vs pin 26 and bwrap 0.11 vs pin 0.13 may remain warnings; `agentic` is the target, not strict Tier 1.

**Gate:** `./bin/selune agentic --help` no longer fails on `sqlite3.h`. `./bin/selune agentic --repo <tmp-repo> find --name big_max` can start.

**If `agentic` still fails:** capture the exact stage. If bwrap rejects flags, build 0.13.1 using the command printed by `doctor`; if Node is required, use a pinned Node 26.13.1. Do not use `AGENTIC_DISABLE_LIMIT_ENFORCEMENT=1`; `validate` fails closed by design.

---

## Phase 1 — Build the isolated validation repo

Root layout:

```text
/tmp/plutus-selune/
  repo/                  # copy of moonbit/ contents, its own git
  src/__tests__/
    plutus_conformance_2026/
    bench/
```

Steps:
- [ ] Create the copy without build output:
  ```bash
  rm -rf /tmp/plutus-selune
  mkdir -p /tmp/plutus-selune
  rsync -a --exclude _build /media/bakon/data/Dev/HarmonicLabs/plutus-machine/moonbit/ \
    /tmp/plutus-selune/repo/
  cp -a /media/bakon/data/Dev/HarmonicLabs/plutus-machine/src/__tests__/plutus_conformance_2026 \
    /tmp/plutus-selune/src/__tests__/
  cp -a /media/bakon/data/Dev/HarmonicLabs/plutus-machine/src/__tests__/bench \
    /tmp/plutus-selune/src/__tests__/
  ```
  The two fixture copies are required: the `conformance` package finds them at `../../src/__tests__/...` relative to `repo/conformance`.
- [ ] Initialise isolated Git:
  ```bash
  cd /tmp/plutus-selune/repo
  git init -q
  git config user.name "selune-validation"
  git config user.email "selune-validation@local"
  git add -A
  git commit -qm "base: phase 4 moonbit port"
  git rev-parse HEAD
  ```
- [ ] Preflight the exact tree outside Selûne:
  ```bash
  export PATH="$HOME/.moon/bin:$PATH"
  cd /tmp/plutus-selune/repo
  moon check --deny-warn
  moon test --target native --deny-warn
  ```
  Expected: 29/29 tests pass and the report prints `matched=596 budgets=596`.

**Gate:** isolated tree is green before Selûne touches it. If it is not, stop; Selûne cannot rescue a red base.

---

## Phase 2 — Find the candidate symbol

**Candidate:** `big_max` in `costs/cost_at.mbt`.

Current body:

```moonbit
fn big_max(a : BigInt, b : BigInt) -> BigInt {
  if a > b { a } else { b }
}
```

Equivalent replacement:

```moonbit
fn big_max(a : BigInt, b : BigInt) -> BigInt {
  if b < a { a } else { b }
}
```

This exercises `ReplaceBody` without changing behaviour; the Phase 4 budget fixtures will catch any mistake.

Steps:
- [ ] Start the native CLI:
  ```bash
  export PATH="$HOME/.moon/bin:$PATH"
  cd /media/bakon/data/Dev/HarmonicLabs/selune
  ./bin/selune agentic --repo /tmp/plutus-selune/repo --module . \
    find --name big_max
  ```
- [ ] Capture:
  ```bash
  BASE="rev:$(git -C /tmp/plutus-selune/repo rev-parse HEAD)"
  FOUND=$(./bin/selune agentic --repo /tmp/plutus-selune/repo --module . find --name big_max)
  SYM=$(echo "$FOUND" | jq -r '.definitions[0].logical_id')
  SEEN=$(echo "$FOUND" | jq -r '.definitions[0].body_digest')
  echo "$BASE $SYM $SEEN"
  ```

**Gate:** `SYM` is a non-empty logical id and `SEEN` starts with `body:sha256:`.

---

## Phase 3 — Propose the candidate

Write `/tmp/plutus-selune/plan.json`:

```json
{
  "base": "rev:<BASE_SHA>",
  "operations": [
    {
      "op": "ReplaceBody",
      "symbol": "<SYM>",
      "patch": {
        "kind": "replace_snippet",
        "old": "if a > b { a } else { b }",
        "new": "if b < a { a } else { b }"
      }
    }
  ],
  "read_set": [
    { "logical": "<SYM>", "seen": "<SEEN>" }
  ]
}
```

Steps:
- [ ] Generate the JSON with `jq` or `printf`, substituting `BASE`, `SYM`, `SEEN`.
- [ ] Propose:
  ```bash
  cd /media/bakon/data/Dev/HarmonicLabs/selune
  PROPOSAL=$(./bin/selune agentic --repo /tmp/plutus-selune/repo --module . \
    propose --base "$BASE" --plan /tmp/plutus-selune/plan.json)
  echo "$PROPOSAL" | jq
  CAND=$(echo "$PROPOSAL" | jq -r '.candidate_id')
  ```
- [ ] Confirm `candidate_id` starts with `cand:sha256:` and the candidate tree differs only in `costs/cost_at.mbt`.

**Gate:** proposal status is `proposed`; no branch/worktree mutation is required in the port repo.

---

## Phase 4 — `agentic validate`

Steps:
- [ ] Validate:
  ```bash
  cd /media/bakon/data/Dev/HarmonicLabs/selune
  ./bin/selune agentic --repo /tmp/plutus-selune/repo --module . \
    validate --candidate "$CAND" --timeout-s 300
  ```
- [ ] Capture the JSON response and evidence ids:
  ```bash
  ./bin/selune agentic --repo /tmp/plutus-selune/repo --module . \
    status --candidate "$CAND"
  ```
- [ ] Confirm the three mandatory records exist with `result == "passed"` and are bound to the candidate, closure, toolchain, and candidate tree:
  - `integrity_gate`
  - `whole_program_check`
  - `unit_tests`

**Gate:** validation returns `"state": "completed"` and `"integrity_gate": {"passed": true}`; `moon check` and `moon test` each have a passing evidence record for the exact candidate tree. A `timeout`, `unknown`, or `tool-error` is a failure for this experiment.

**Expected test result:** the same 29/29 native tests and `matched=596 budgets=596` as the base, because the edit is equivalent.

---

## Phase 5 — Record and decide

- [ ] Write the evidence into the port's tracker (`docs/moonbit-port/PROGRESS.md`) under a new work-log line:
  - candidate id, base revision, toolchain digest
  - evidence ids and verdicts
  - the fact that the validation ran on an isolated copy, not the real repo root
- [ ] Do **not** run `agentic commit` on the real port branch. If a commit is wanted, it must land on the isolated repo's `main` first, then be reviewed as a rehearsal.
- [ ] Decide whether to run a second candidate against the real `experiment/moonbit-port` by introducing a deliberate root-level `moon.mod` shim (not recommended; it changes the repo layout) or by keeping the isolated harness.

---

## Risks / notes

| Risk | Mitigation |
|---|---|
| `agentic` still needs bwrap 0.13 or Node 26.13 | try current bwrap first; install pinned versions only on an explicit sandbox failure |
| Selûne runs `moon` at the repo root, not `moonbit/` | isolated copy with the MoonBit module at its root; fixtures copied next to it |
| Test fixtures not found in isolated copy | copy `src/__tests__/plutus_conformance_2026` and `src/__tests__/bench` to the sibling `src/` path |
| Conformance tests under bwrap cannot read fixtures | validation runs in the candidate worktree; confirm the fixture copies are inside the repo or reachable at `../../src` |
| `ReplaceSnippet` must match exactly once | if it fails, fall back to `whole_body` with the full function body |
| Phase 4 candidate changes cost semantics | the exact-budget fixtures will fail; revert to a body-comment-only candidate if the goal is only tooling proof |
| `agentic commit` would land on the isolated `main` | do not commit until the rehearsal is reviewed; never point it at the real repository `main` |
| `libsqlite3-dev` install needs sudo | one explicit operator approval; no other system package is required for this plan |

---

## Execution result — 2026-11-30

What succeeded:
- Extracted `libsqlite3-dev` 3.46.1 to `~/.local/sqlite3-dev` (no sudo available; `sudo -n` returns `interactive authentication is required`).
- Built Selûne `agentic` successfully with `C_INCLUDE_PATH`/`LIBRARY_PATH` pointing at that extraction.
- Built bubblewrap 0.13.1 to `~/.local/bwrap-0.13` using extracted `libcap-dev` and meson.
- Created `/tmp/plutus-selune/repo`, copied the fixtures to `/tmp/plutus-selune/src/__tests__`, and preflighted it: **29/29 tests**, `596/596` budgets.

What was blocked, and how it was worked around:
- `agentic find` reached bwrap 0.13.1 but failed with `loopback: Failed RTM_NEWADDR: Operation not permitted`; `unshare -Urn` also fails because the host has `kernel.apparmor_restrict_unprivileged_userns = 1`.
- Selûne's bwrap command also lacks a `/lib64` symlink on this x86_64 host, so `/opt/moon/bin/moon` failed with ENOENT; a local bwrap wrapper adds `--symlink usr/lib64 /lib64`.
- The bwrap `.mooncakes` overlay failed with permission/EOVERFLOW; the wrapper replaces `--overlay-src … --tmp-overlay …` with a writable `--bind`.
- The operator approved option 3: a **privileged disposable Docker container** (`ubuntu:24.04`) with host toolchain/library mounts.

Final result — `agentic validate` passed:
- base: `rev:cdccc4a31b14afe354acf56ad082e9640830cbad`
- candidate: `cand:sha256:b0f9818553f2cf47`
- validation handle: `hnd:val:1cc0fde895438277`
- state: **`completed`**
- integrity gate: **passed** (29 base tests / 29 candidate tests)
- `whole_program_check`: **passed** (`ev:sha256:4bc0435f0e00681e8137c1cc822d2aa3095935e5600ea2839d3a2486fe9c96f5`)
- `unit_tests`: **passed** (`ev:sha256:6e4468cfce0c2a0e46df0ac61eacb7df6125f65f1b1d322dffc9f55aaffe099d`)
- `integrity_gate` evidence: `ev:sha256:1369983b7c7ef8d09ef5dbc490049edcacc9ed8659e90f893a5e610242b0f187`
- scoped test packages: `conformance`, `core`, `costs`, `data`, `machine`, `uplc`
- validation compute: 63.8 s

Caveats: this is the isolated validation harness, not the real port repo root; the privileged container and the bwrap wrapper are local execution aids. No `agentic commit`, no branch movement, no push.

## Success criteria

- `sqlite3.h` resolves and `agentic --help` runs.
- `agentic find` returns a logical id/digest for `big_max`.
- `agentic propose` creates a candidate.
- `agentic validate` records `passed` for integrity, check, and tests.
- The isolated candidate still reports `29/29` tests and `matched=596 budgets=596`.
- `PROGRESS.md` records the exact candidate/evidence ids and the isolated-harness caveat.

If any step fails, stop and record the exact command, exit code, and stage. Do not substitute a hand-run `moon test` for Selûne evidence.
