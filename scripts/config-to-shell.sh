#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$SCRIPT_DIR/.." && pwd)"
python3 "$SCRIPT_DIR/config-to-shell.py" "$ROOT/.config" "$ROOT/output/config.sh"
