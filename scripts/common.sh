#!/bin/bash
# Funciones compartidas por los scripts de compilación de Aire.
# No se ejecuta directamente: se carga con `source scripts/common.sh`.

set -euo pipefail

AIRE_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AIRE_VERSION="1.2"
AIRE_BUILD_NUMBER="3"
AIRE_BUNDLE_ID="com.tarsistools.aire"
AIRE_APP_NAME="Aire"
AIRE_EXECUTABLE_NAME="Aire"

# Directorio temporal de compilación. Se usa una ruta con sistema de archivos
# compatible con symlinks (APFS) incluso si el proyecto vive en un volumen externo.
AIRE_TMP="${AIRE_TMP:-${TMPDIR:-/tmp}/aire-build-$(id -u)}"
mkdir -p "$AIRE_TMP"
# Normaliza la ruta (sin «//» ni symlinks) porque swiftc es sensible a ella.
AIRE_TMP="$(cd "$AIRE_TMP" && pwd -P)"

# En algunas instalaciones de Command Line Tools conviven dos modulemaps de
# SwiftBridging (module.modulemap y bridging.modulemap) y swiftc falla con
# "redefinition of module 'SwiftBridging'". Si detectamos ese caso, creamos un
# resource-dir mínimo con enlaces simbólicos y excluimos el modulemap obsoleto,
# sin tocar nada del sistema.
aire_setup_swift() {
    local real_swiftc wrapper_swiftc clt_usr include_dir
    real_swiftc="$(xcrun --find swiftc 2>/dev/null || command -v swiftc)"
    clt_usr="$(cd "$(dirname "$real_swiftc")/.." && pwd)"
    include_dir="$clt_usr/include/swift"

    # Importante: usamos el wrapper /usr/bin/swiftc (no el binario interno de
    # CommandLineTools). El wrapper prepara el entorno que swiftc espera y evita
    # fallos intermitentes de carga de la librería estándar.
    wrapper_swiftc="$(command -v swiftc || true)"
    if [ -z "$wrapper_swiftc" ] || [ ! -x "$wrapper_swiftc" ]; then
        wrapper_swiftc="$real_swiftc"
    fi
    AIRE_SWIFTC="$wrapper_swiftc"
    AIRE_SWIFT_FLAGS=()
    AIRE_USING_SHIM=0

    if [ -f "$include_dir/module.modulemap" ] && [ -f "$include_dir/bridging.modulemap" ] \
        && grep -q "module SwiftBridging" "$include_dir/module.modulemap" 2>/dev/null \
        && grep -q "module SwiftBridging" "$include_dir/bridging.modulemap" 2>/dev/null; then
        local shim="$AIRE_TMP/swift-resource"
        # Reutilizamos el shim si ya existe: recrearlo mientras swiftc tiene
        # cachés activas puede provocar fallos intermitentes de stdlib.
        if [ ! -L "$shim/lib/swift/macosx" ] || [ ! -d "$shim/lib/swift/macosx" ]; then
            rm -rf "$shim"
            mkdir -p "$shim/lib/swift" "$shim/include/swift"
            local entry
            for entry in "$clt_usr/lib/swift/"*; do
                ln -s "$entry" "$shim/lib/swift/$(basename "$entry")"
            done
            for entry in "$include_dir/"*; do
                case "$(basename "$entry")" in
                    module.modulemap) ;;
                    *) ln -s "$entry" "$shim/include/swift/$(basename "$entry")" ;;
                esac
            done
        fi
        AIRE_SWIFT_FLAGS=(-resource-dir "$shim/lib/swift")
        AIRE_USING_SHIM=1
    fi
}

# Arquitecturas a compilar. Por defecto universal (Intel + Apple Silicon) si el
# SDK las soporta; se puede limitar con AIRE_ARCHS="x86_64".
aire_archs() {
    if [ -n "${AIRE_ARCHS:-}" ]; then
        echo "$AIRE_ARCHS"
    elif [ "$(uname -m)" = "arm64" ]; then
        echo "arm64 x86_64"
    else
        echo "x86_64 arm64"
    fi
}

aire_target() {
    echo "$1-apple-macos13.0"
}

aire_core_sources() {
    # Shell glob ordenado y estable.
    find "$AIRE_ROOT/Sources/AireCore" -name '*.swift' -maxdepth 1 | sort
}

aire_app_sources() {
    find "$AIRE_ROOT/Sources/Aire" -name '*.swift' -maxdepth 1 | sort
}

# Compila AireCore como biblioteca estática para una arquitectura.
aire_build_core() {
    local arch="$1" out="$2"
    mkdir -p "$out/$arch"
    local -a sources
    while IFS= read -r line; do sources+=("$line"); done < <(aire_core_sources)
    "$AIRE_SWIFTC" "${AIRE_SWIFT_FLAGS[@]}" -swift-version 5 -target "$(aire_target "$arch")" \
        -O -parse-as-library -emit-module -emit-library -static \
        -module-name AireCore \
        -emit-module-path "$out/$arch/AireCore.swiftmodule" \
        "${sources[@]}" \
        -o "$out/$arch/libAireCore.a"
}

# Compila el ejecutable de Aire para una arquitectura.
aire_build_app() {
    local arch="$1" out="$2"
    mkdir -p "$out/$arch"
    local -a sources
    while IFS= read -r line; do sources+=("$line"); done < <(aire_app_sources)
    "$AIRE_SWIFTC" "${AIRE_SWIFT_FLAGS[@]}" -swift-version 5 -target "$(aire_target "$arch")" \
        -O -parse-as-library -module-name Aire \
        -F "$AIRE_ROOT/Vendor" \
        -I "$out/$arch" -L "$out/$arch" -lAireCore \
        "${sources[@]}" \
        -o "$out/$arch/Aire" \
        -framework AppKit -framework SwiftUI -framework Combine -framework Security \
        -framework ServiceManagement -framework UserNotifications -framework UniformTypeIdentifiers \
        -framework Carbon -framework Sparkle \
        -Xlinker -rpath -Xlinker @executable_path/../Frameworks
}
