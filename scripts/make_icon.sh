#!/bin/bash
# Genera Resources/AppIcon.icns y Resources/AppIcon.png a partir del icono vectorial.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/common.sh
aire_setup_swift

mkdir -p "$AIRE_ROOT/Resources" "$AIRE_TMP/icon"
MASTER="$AIRE_ROOT/Resources/AppIcon.png"
ICONSET="$AIRE_TMP/icon/AppIcon.iconset"

echo "==> Compilando generador de icono…"
"$AIRE_SWIFTC" "${AIRE_SWIFT_FLAGS[@]}" -O "$AIRE_ROOT/scripts/make_icon.swift" -o "$AIRE_TMP/icon/make_icon" \
    -framework AppKit -framework CoreGraphics
"$AIRE_TMP/icon/make_icon" "$MASTER"

rm -rf "$ICONSET"
mkdir -p "$ICONSET"

make_size() {
    local pixels="$1" name="$2"
    /usr/bin/sips -z "$pixels" "$pixels" "$MASTER" --out "$ICONSET/$name" >/dev/null
}
make_size 16 "icon_16x16.png"
make_size 32 "icon_16x16@2x.png"
make_size 32 "icon_32x32.png"
make_size 64 "icon_32x32@2x.png"
make_size 128 "icon_128x128.png"
make_size 256 "icon_128x128@2x.png"
make_size 256 "icon_256x256.png"
make_size 512 "icon_256x256@2x.png"
make_size 512 "icon_512x512.png"
cp "$MASTER" "$ICONSET/icon_512x512@2x.png"

/usr/bin/iconutil -c icns "$ICONSET" -o "$AIRE_ROOT/Resources/AppIcon.icns"
echo "    Icono listo: Resources/AppIcon.icns"
