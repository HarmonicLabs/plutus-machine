# @harmoniclabs/plutus-machine — MoonBit

A MoonBit implementation of the UPLC CEK machine, with the Plutus conformance
suite and Cardano cost-model accounting.

## Layout

```text
core/          budgets, Plutus word sizes, CEK errors
data/          Data tree and CBOR
uplc/          UPLC terms, constants, builtin tags, flat + text decoding
costs/         machine and builtin cost models
machine/       CEK machine, builtins, BLS12-381 FFI
conformance/   fixture and budget tests
testdata/      Plutus 2026 conformance fixtures and flat scripts
cmd/main/      evaluation CLI
```

`machine/native/blst/` vendors the portable C BLS12-381 implementation under
its Apache-2.0 license. BLS is native-only.

## Build and test

Requires MoonBit `1.0.0-rc1+3c0520448`.

```bash
moon check --deny-warn
moon test --target native --deny-warn
```

`./scripts/test.sh` runs both from the repository root.

## CLI

```bash
moon run cmd/main -- eval path/to/script.uplc
moon run cmd/main -- eval path/to/script.flat
```

The first line is the discharged result kind/value; the second is the exact
`{cpu, mem}` budget. `--text` and `--flat` override extension detection.
Exit codes: `0` success, `1` machine error, `2` usage/read/parse error.

## Conformance

The conformance package reads `testdata/plutus_conformance_2026` and
`testdata/bench`. Current result:

- 991 fixtures parsed (55 parse errors, 212 evaluation failures)
- 597/597 non-BLS and 127/127 BLS success cases match results and exact budgets
- 78/78 flat scripts decode
- 29/29 tests
