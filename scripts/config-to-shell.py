#!/usr/bin/env python3
"""Convert Kconfig output to a fully defined, shell-quoted configuration."""

import json
import os
from pathlib import Path
import re
import shlex
import sys


def main() -> int:
    if len(sys.argv) != 3:
        print(f"usage: {sys.argv[0]} CONFIG OUTPUT", file=sys.stderr)
        return 2

    source = Path(sys.argv[1])
    output = Path(sys.argv[2])
    if not source.is_file():
        print(f"missing Kconfig file: {source}", file=sys.stderr)
        return 1

    values: dict[str, str] = {}
    assignment = re.compile(r"^([A-Z][A-Z0-9_]*)=(.*)$")
    disabled = re.compile(r"^# ([A-Z][A-Z0-9_]*) is not set$")

    for line in source.read_text(encoding="utf-8").splitlines():
        match = disabled.match(line)
        if match:
            values[match.group(1)] = "n"
            continue
        match = assignment.match(line)
        if not match:
            continue
        name, value = match.groups()
        if value.startswith('"'):
            value = json.loads(value)
        values[name] = value

    output.parent.mkdir(parents=True, exist_ok=True)
    temporary = output.with_suffix(".tmp")
    with temporary.open("w", encoding="utf-8") as stream:
        stream.write("# Generated from qemu/.config; do not edit.\n")
        for name, value in values.items():
            stream.write(f"{name}={shlex.quote(value)}\n")
    os.chmod(temporary, 0o600)
    os.replace(temporary, output)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
