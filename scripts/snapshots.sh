#!/bin/bash
# Herramienta de desarrollo: compila y ejecuta el generador de capturas de la interfaz.
# Uso: ./scripts/snapshots.sh [directorio-de-salida]
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/common.sh
aire_setup_swift

OUT="${1:-/private/tmp/aire-snapshots}"
SNAP_BUILD="$AIRE_TMP/snapshot-tool"
mkdir -p "$SNAP_BUILD" "$OUT"

ARCH="$(uname -m)"
aire_build_core "$ARCH" "$SNAP_BUILD"

SOURCES=()
while IFS= read -r line; do
    [ "$(basename "$line")" = "AppMain.swift" ] && continue
    SOURCES+=("$line")
done < <(aire_app_sources)
SOURCES+=("$AIRE_ROOT/Tools/SnapshotMain.swift")

echo "==> Compilando generador de capturas ($ARCH)…"
"$AIRE_SWIFTC" "${AIRE_SWIFT_FLAGS[@]}" -swift-version 5 -target "$(aire_target "$ARCH")" \
    -D AIRE_SNAPSHOTS -parse-as-library -module-name AireSnapshot \
    -I "$SNAP_BUILD/$ARCH" -L "$SNAP_BUILD/$ARCH" -lAireCore \
    "${SOURCES[@]}" -o "$SNAP_BUILD/SnapshotTool" \
    -framework AppKit -framework SwiftUI -framework Combine -framework Security \
    -framework ServiceManagement -framework UserNotifications -framework UniformTypeIdentifiers \
    -framework Carbon

echo "==> Generando capturas en $OUT…"
AIRE_VERSION_OVERRIDE="$AIRE_VERSION" AIRE_BUILD_OVERRIDE="$AIRE_BUILD_NUMBER" "$SNAP_BUILD/SnapshotTool" "$OUT"
