#!/usr/bin/env bash
# Phase gate for the experimental MoonBit port.
set -euo pipefail

export PATH="${MOON_HOME:-$HOME/.moon}/bin:$PATH"

repo_root="$(git rev-parse --show-toplevel)"
cd "$repo_root/moonbit"

moon check --deny-warn
moon test --target native --deny-warn
