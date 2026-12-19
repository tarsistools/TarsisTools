#!/bin/bash
# Compila AireCore y ejecuta las pruebas del núcleo.
set -euo pipefail
cd "$(dirname "$0")"
source scripts/common.sh
aire_setup_swift

ARCH="$(uname -m)"
OUT="$AIRE_TMP/test-out"
mkdir -p "$OUT"

echo "==> Compilando AireCore ($ARCH)…"
aire_build_core "$ARCH" "$OUT"

echo "==> Compilando pruebas…"
"$AIRE_SWIFTC" "${AIRE_SWIFT_FLAGS[@]}" -swift-version 5 -target "$(aire_target "$ARCH")" \
    -I "$OUT/$ARCH" -L "$OUT/$ARCH" -lAireCore \
    "$AIRE_ROOT/Tests/AireCoreTests/TestRunner.swift" \
    -o "$OUT/AireCoreTests"

echo "==> Ejecutando pruebas…"
"$OUT/AireCoreTests"
