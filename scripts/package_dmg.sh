#!/bin/bash
# Crea el DMG y el ZIP de Aire de TarsisTools con su app y un acceso a Aplicaciones.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/common.sh

APP="$AIRE_ROOT/dist/${AIRE_APP_NAME}.app"
if [ ! -d "$APP" ]; then
    echo "No existe dist/${AIRE_APP_NAME}.app. Ejecuta primero ./build.sh --no-dmg" >&2
    exit 1
fi

STAGE="$AIRE_TMP/dmg"
rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/${AIRE_APP_NAME}.app"
ln -s /Applications "$STAGE/Aplicaciones"

# Nota breve para quien abra el DMG.
cat > "$STAGE/Lee antes de instalar.txt" <<EOF
AIRE DE TARSISTOOLS ${AIRE_VERSION} — Monitor y optimizador de memoria para macOS

1. Arrastra "Aire de TarsisTools.app" a la carpeta Aplicaciones.
2. Ábrelo desde Aplicaciones o con Spotlight: vive en la barra de menús.
3. Haz clic en el icono del viento para abrir el panel; clic derecho para accesos rápidos.

Aire de TarsisTools está firmado en modo ad-hoc (no está notarizado por Apple). La primera
vez, macOS puede pedirte confirmación: ábrelo con clic derecho › Abrir, o desde
Ajustes del Sistema › Privacidad y seguridad › Abrir igualmente.

La limpieza de cachés usa la utilidad "purge" de macOS y pide autorización de administrador.
El inicio automático y los permisos de notificaciones se conceden desde Ajustes.

Privacidad: Aire de TarsisTools no envía datos a Internet ni incluye telemetría.
Proyecto: https://github.com/tarsistools/TarsisTools
EOF

RELEASE_BASE="Aire-de-TarsisTools-${AIRE_VERSION}"
DMG="$AIRE_ROOT/dist/${RELEASE_BASE}.dmg"
ZIP="$AIRE_ROOT/dist/${RELEASE_BASE}.zip"
rm -f "$DMG" "$ZIP" "$DMG.sha256" "$ZIP.sha256"

echo "==> Creando ${RELEASE_BASE}.dmg"
/usr/bin/hdiutil create \
    -volname "${AIRE_APP_NAME} ${AIRE_VERSION}" \
    -srcfolder "$STAGE" \
    -ov -format UDZO -fs HFS+ \
    "$DMG" >/dev/null

echo "==> Creando ${RELEASE_BASE}.zip"
/usr/bin/ditto -c -k --sequesterRsrc --keepParent "$APP" "$ZIP"

(
    cd "$AIRE_ROOT/dist"
    /usr/bin/shasum -a 256 "${RELEASE_BASE}.dmg" > "${RELEASE_BASE}.dmg.sha256"
    /usr/bin/shasum -a 256 "${RELEASE_BASE}.zip" > "${RELEASE_BASE}.zip.sha256"
)
# En volúmenes exFAT (como algunos discos externos) pueden aparecer archivos AppleDouble;
# no deben acompañar a los artefactos de publicación.
find "$AIRE_ROOT/dist" -maxdepth 1 -name '._*' -delete 2>/dev/null || true
echo "✓ DMG listo: dist/${RELEASE_BASE}.dmg ($(du -h "$DMG" | awk '{print $1}'))"
echo "✓ ZIP listo: dist/${RELEASE_BASE}.zip ($(du -h "$ZIP" | awk '{print $1}'))"
