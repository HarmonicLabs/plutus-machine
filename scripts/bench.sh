#!/usr/bin/env bash
# Run the Blink Labs plutus_use_cases corpus through the MoonBit machine.
# Output is the benchmarks JSON shape consumed by
# cardano-plutus-vm-benchmark/parsers/parse_plutus_machine_json.py.
set -euo pipefail

export PATH="${MOON_HOME:-$HOME/.moon}/bin:$PATH"

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

data="${1:-${BENCH_DATA:-}}"
out="${2:-${BENCH_OUT:-bench.json}}"

if [ -z "$data" ]; then
  echo "usage: $0 <plutus_use_cases-dir> [output.json]" >&2
  exit 2
fi

moon build --target native --release cmd/bench
BENCH_DATA="$data" BENCH_OUT="$out" \
  ./_build/native/release/build/cmd/bench/bench.exe
