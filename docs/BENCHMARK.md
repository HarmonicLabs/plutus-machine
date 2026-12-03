# Blink Labs benchmark results

Corpus: `cardano-plutus-vm-benchmark/data/plutus_use_cases` (89 scripts).

Command:

```bash
moon build --target native --release cmd/bench
BENCH_DATA=<corpus> BENCH_OUT=/tmp/bench-full.json \
  ./_build/native/release/build/cmd/bench/bench.exe
PVB_TIER=eval BENCH_DATA=<corpus> BENCH_OUT=/tmp/bench-eval.json \
  ./_build/native/release/build/cmd/bench/bench.exe
```

Each script: 5 warmup iterations, at least 50 iterations, at least 5 seconds.

| Run | Scripts | Geomean | Median |
|---|---:|---:|---:|
| MoonBit full (flat decode + eval) | 89 | 5.665 ms | 5.235 ms |
| MoonBit eval only | 89 | 4.343 ms | 4.065 ms |
| TypeScript/Bun full (published 2026-11-23) | 89 | 8.108 ms | 7.739 ms |
| TypeScript/Bun eval only (published) | 89 | 7.110 ms | 6.946 ms |

All 89 MoonBit scripts completed without evaluation failures.

Caveat: the TypeScript figures are the benchmark repository’s published
2026-11-23 results, not a run on this host. Compare them as orientation, not a
controlled A/B on identical hardware. The MoonBit runner is native release
(`moon build --target native --release`), while the TypeScript runner is Bun/JSC.

Raw output and CSV conversion live outside the repository:

```bash
python3 cardano-plutus-vm-benchmark/parsers/parse_plutus_machine_json.py /tmp/bench-full.json
```
