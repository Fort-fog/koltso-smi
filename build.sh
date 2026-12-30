#!/usr/bin/env bash
# Reproducible build of koltso-smi from KOLTSO source.
# Requires: KOLTSO compiler (zig/zig-out/bin/koltso) + clang + libc headers.
set -euo pipefail
KOLTSO="${KOLTSO:-../KOLTSO/zig/zig-out/bin/koltso}"
cd "$(dirname "$0")"
echo "[1/3] check"
"$KOLTSO" check koltso-smi.ko
echo "[2/3] compile (Native -> C -> clang -> ELF)"
"$KOLTSO" compile koltso-smi.ko -o koltso-smi
echo "[3/3] sha256"
sha256sum koltso-smi
echo "Built: $(pwd)/koltso-smi"
