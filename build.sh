#!/bin/bash
# Construye Aire.app (Intel + Apple Silicon), ejecuta las pruebas y genera DMG + ZIP.
#
# Uso:
#   ./build.sh                 → pruebas + app universal + DMG
#   ./build.sh --no-dmg        → pruebas + app universal
#   ./build.sh --skip-tests    → omite las pruebas del núcleo
set -euo pipefail
cd "$(dirname "$0")"
source scripts/common.sh
aire_setup_swift

SKIP_TESTS=0
NO_DMG=0
for arg in "$@"; do
    case "$arg" in
        --skip-tests) SKIP_TESTS=1 ;;
        --no-dmg|--skip-dmg) NO_DMG=1 ;;
        *) echo "Opción desconocida: $arg" >&2; exit 2 ;;
    esac
done

echo "╭────────────────────────────────────────────────────────╮"
echo "│  Aire ${AIRE_VERSION} · compilación nativa para macOS  │"
echo "╰────────────────────────────────────────────────────────╯"
if [ "$AIRE_USING_SHIM" = "1" ]; then
    echo "    Nota: Command Line Tools tiene modulemaps duplicados; se usa un resource-dir aislado."
fi

if [ "$SKIP_TESTS" = "0" ]; then
    echo ""
    echo "==> Pruebas del núcleo"
    "$AIRE_ROOT/test.sh"
fi

if [ ! -f "$AIRE_ROOT/Resources/AppIcon.icns" ] || [ "$AIRE_ROOT/scripts/make_icon.swift" -nt "$AIRE_ROOT/Resources/AppIcon.icns" ]; then
    echo ""
    "$AIRE_ROOT/scripts/make_icon.sh"
fi

OUT="$AIRE_TMP/products"
rm -rf "$OUT"
mkdir -p "$OUT/bin"

ARCHS="$(aire_archs)"
echo ""
echo "==> Compilando arquitecturas: $ARCHS"
for ARCH in $ARCHS; do
    echo "    · AireCore ($ARCH)"
    aire_build_core "$ARCH" "$OUT"
    echo "    · Aire ($ARCH)"
    aire_build_app "$ARCH" "$OUT"
done

BINARIES=()
for ARCH in $ARCHS; do
    BINARIES+=("$OUT/$ARCH/Aire")
done
if [ "${#BINARIES[@]}" -gt 1 ]; then
    /usr/bin/lipo -create "${BINARIES[@]}" -output "$OUT/bin/Aire"
else
    cp "${BINARIES[0]}" "$OUT/bin/Aire"
fi
chmod 755 "$OUT/bin/Aire"

echo ""
echo "==> Empaquetando dist/${AIRE_APP_NAME}.app"
APP="$AIRE_ROOT/dist/${AIRE_APP_NAME}.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
cp "$OUT/bin/Aire" "$APP/Contents/MacOS/${AIRE_EXECUTABLE_NAME}"
cp "$AIRE_ROOT/Resources/Info.plist" "$APP/Contents/Info.plist"
cp "$AIRE_ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
if [ -d "$AIRE_ROOT/Vendor/Sparkle.framework" ]; then
    ditto "$AIRE_ROOT/Vendor/Sparkle.framework" "$APP/Contents/Frameworks/Sparkle.framework"
fi
printf 'APPL????' > "$APP/Contents/PkgInfo"
chmod 755 "$APP/Contents/MacOS/${AIRE_EXECUTABLE_NAME}"
chmod 644 "$APP/Contents/Info.plist" "$APP/Contents/Resources/AppIcon.icns" "$APP/Contents/PkgInfo"
/usr/bin/plutil -lint "$APP/Contents/Info.plist" >/dev/null

# Firma ad-hoc: suficiente para ejecutar en este Mac y para que el sistema
# identifique la app. Para distribuir fuera de este equipo hace falta Developer ID + notarización.
/usr/bin/codesign --force --deep --sign - --identifier "$AIRE_BUNDLE_ID" "$APP" >/dev/null
/usr/bin/codesign --verify --deep --strict "$APP"
/usr/bin/xattr -cr "$APP" 2>/dev/null || true

echo "    Arquitecturas: $(/usr/bin/lipo -archs "$APP/Contents/MacOS/${AIRE_EXECUTABLE_NAME}")"
echo "    Tamaño: $(du -sh "$APP" | awk '{print $1}')"
echo ""
echo "✓ App lista en dist/${AIRE_APP_NAME}.app"
echo "  Ábrela con: open \"$APP\""

if [ "$NO_DMG" = "0" ]; then
    echo ""
    "$AIRE_ROOT/scripts/package_dmg.sh"
fi
