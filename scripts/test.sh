#!/usr/bin/env bash
# MoonBit gate for the plutus-machine port.
set -euo pipefail

export PATH="${MOON_HOME:-$HOME/.moon}/bin:$PATH"

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root"

moon fmt --check
moon check --deny-warn
moon test --target native --deny-warn
