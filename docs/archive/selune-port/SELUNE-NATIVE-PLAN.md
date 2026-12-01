# Selûne-native development — corrected plan

**Status:** plan only. No port code changed by this document.
**Branch:** `experiment/moonbit-port`.
**Premise:** Selûne must be the authoring and gating workflow, not a one-off validation harness.

---

## What went wrong

The existing port is a **MoonBit implementation built with the MoonBit toolchain directly**. Selûne was used once, on an isolated copy, to validate a behaviour-neutral `big_max` edit. That is not “built with Selûne.”

Why it happened:
- The port lives in `moonbit/`; the repo root is a TypeScript package with no `moon.mod`.
- Selûne’s `agentic validate` runs `moon check`/`moon test` at the candidate worktree root. It cannot use the port at `moonbit/` without a root workspace or a copied tree.
- The isolated copy was a workaround, and it made the evidence valid for the copy, not the real branch.

---

## Feasibility result

A root MoonBit workspace fixes the layout without moving the port:

```text
plutus-machine/
  moon.work          # members = ["moonbit"]
  moonbit/           # existing module, unchanged
  src/               # TypeScript + conformance fixtures
```

Verified in a scratch copy: with `moon.work` at the root, `moon check --deny-warn` and `moon test --target native --deny-warn` run from the repo root and report **29/29 tests, `matched=596 budgets=596`**.

This is the missing piece for Selûne to operate on the real repository.

---

## What “use Selûne” will mean

From the next change onward:

1. **Edits:** every change under `moonbit/**` is proposed as a Selûne `agentic` plan with typed operations (`ReplaceBody`, `ReplaceSnippet`, `Rename`, `ReplaceFileRegion`, dependency edits). No direct `patch`/editor writes to the port.
2. **Validation:** `agentic validate` runs the integrity gate, `moon check`, and `moon test` on the candidate tree. No hand-run `moon test` may substitute for the evidence.
3. **Landing:** `agentic commit` lands the candidate on `experiment/moonbit-port`; one commit per phase, with the candidate id in the message.
4. **Cells (optional):** a local Selûne hub seeded from `experiment/moonbit-port`; cell `main` is the experiment branch, never the repository `main`. Land to hub `main`, then push `hub main → origin experiment/moonbit-port`.
5. **Tracking:** `docs/moonbit-port/PROGRESS.md` records candidate id, base revision, validation handle, and the three evidence ids for every landed phase.
6. **Sandbox:** on this host, run Selûne in the approved privileged Docker container with the local bwrap wrapper (`/lib64` symlink + `.mooncakes` bind). This is an execution detail, not a replacement for Selûne.

---

## The unavoidable decision

The existing 596/597 non-BLS port was authored manually. Selûne cannot retroactively claim authorship.

**Option A — Adopt and gate (recommended)**
- Add root `moon.work`.
- Run `agentic find/validate` against the real branch.
- Keep the current code; all future changes (string-07 fix, BLS, CLI, perf) go through Selûne with evidence.
- Honest claim: “ported in MoonBit manually; Selûne-gated from validation onward.”

**Option B — Re-author through Selûne**
- Rebuild the port module-by-module using Selûne typed edits and agent cells, with the current code and conformance suite as the oracle.
- Honest claim: “authored through Selûne.”
- Cost: very high; Selûne’s typed operations are a poor fit for creating thousands of lines of new files, and the existing evidence would be discarded or replayed.

**My recommendation:** Option A. It makes Selûne the development gate for everything that remains and prevents any further manual port edits. Option B only makes sense if provenance, not working code, is the actual requirement.

---

## Phases

### Phase S0 — Root workspace, no port change
- Add `moon.work` with `members = ["moonbit"]`.
- Run from repo root: `moon check --deny-warn` and `moon test --target native --deny-warn`.
- Run Selûne `agentic --repo <repo> --module moonbit find --name big_max` against the real branch.
- Gate: root tests pass; `find` returns the definition; no code under `moonbit/` changes.
- Commit: `chore(moonbit): add root workspace for Selûne`.

### Phase S1 — Selûne gate on a real change (string-07)
- Use `agentic find` for the string parser helper/path.
- Propose a typed edit that fixes the `string-07` quote/escape edge.
- `agentic validate` must record integrity/check/test passed on the real branch.
- Gate: `string-07` parses; all 29 tests pass; non-BLS result/budget count becomes **597/597**; evidence ids recorded.
- Commit only through `agentic commit`, message includes the candidate id.

### Phase S2 — BLS decision and implementation through Selûne
- Decide BLS path: pure MoonBit, FFI, or explicit unsupported (existing decision C).
- If unsupported: one Selûne edit that returns a documented `UnsupportedBuiltin` for BLS tags, plus a test/report exclusion.
- If implemented: one typed-edit candidate per file/function group, each validated against the BLS fixtures and budgets.
- Gate: 171 BLS fixture files accounted for; evidence recorded.

### Phase S3 — Phase 9 through Selûne
- CLI, benchmark rerun, flat encoder, structural hash report.
- Each as a separate `agentic propose/validate/commit` candidate with exact evidence.

### Phase S4 — Optional full Selûne re-author
- Only if Option B is chosen. Replay module-by-module with the current tests as oracle; no manual edits.
- This is a separate project plan, not a continuation of S0–S3.

---

## What stays true

- `main`/`master` untouched.
- All branches remain in the plutus-machine repository, or in a local Selûne hub that is pushed only to `origin experiment/moonbit-port`.
- No push without Mike’s go.
- The conformance suite remains the oracle; Selûne evidence does not replace exact result/budget checks.

---

## Open question

Choose **A (adopt and gate)** or **B (re-author through Selûne)**. The next action differs completely:

- A → add `moon.work`, then use Selûne for string-07/BLS/Phase 9.
- B → stop port work and build a module-by-module Selûne replay plan.
