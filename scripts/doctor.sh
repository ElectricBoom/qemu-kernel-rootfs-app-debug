#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
"$ROOT/scripts/preflight.sh" "${1:-all}"
"$ROOT/scripts/print-config.sh"
printf '\nAll requested dependency checks passed.\n'
