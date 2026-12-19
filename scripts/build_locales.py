#!/usr/bin/env python3
"""Genera Sources/AireCore/LocalizationCatalog.swift a partir de Locales/*.txt.

Cada archivo Locales/<lengua>.txt contiene líneas «clave<TAB>traducción». La clave
es la cadena en inglés usada en el código dentro de L("…"). El script comprueba que
todas las claves del código estén traducidas en los seis idiomas (es, it, ru, fr, de, zh)
y que no haya claves de más, y escribe el catálogo Swift con las tablas.
"""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
LANGS = ["es", "it", "ru", "fr", "de", "zh"]
LOCALES_DIR = ROOT / "Locales"
TRANSLATIONS = LOCALES_DIR / "translations.txt"
OUT = ROOT / "Sources/AireCore/LocalizationCatalog.swift"


def unescape(value: str) -> str:
    return value.replace("\\n", "\n").replace("\\t", "\t")


def escape_swift(value: str) -> str:
    return (
        value.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\n", "\\n")
        .replace("\t", "\\t")
    )


def load_all() -> dict[str, dict[str, str]]:
    tables: dict[str, dict[str, str]] = {lang: {} for lang in LANGS}
    if not TRANSLATIONS.exists():
        return tables
    for number, raw in enumerate(TRANSLATIONS.read_text(encoding="utf-8").splitlines(), 1):
        line = raw.rstrip("\r")
        if not line.strip() or line.lstrip().startswith("#"):
            continue
        columns = line.split("\t")
        if len(columns) != 1 + len(LANGS):
            raise SystemExit(
                f"{TRANSLATIONS}:{number}: se esperaban {1 + len(LANGS)} columnas y hay {len(columns)}"
            )
        key = unescape(columns[0].strip())
        if not key:
            raise SystemExit(f"{TRANSLATIONS}:{number}: clave vacía")
        for index, lang in enumerate(LANGS):
            value = unescape(columns[index + 1].strip())
            tables[lang][key] = value
    return tables


def extract_keys() -> set[str]:
    keys: set[str] = set()
    pattern = re.compile(r'(?<![A-Za-z0-9_])L\("((?:[^"\\]|\\.)*)"')
    for folder in ("Sources", "Tools"):
        for path in sorted((ROOT / folder).rglob("*.swift")):
            text = path.read_text(encoding="utf-8")
            # Elimina comentarios de línea para no capturar ejemplos en documentación.
            text = re.sub(r"//.*", "", text)
            for match in pattern.finditer(text):
                literal = '"' + match.group(1) + '"'
                key = json.loads(literal)
                # Ignora llamadas dentro de la propia implementación de L10n.
                keys.add(key)
    return keys


def main() -> None:
    tables = load_all()
    code_keys = extract_keys()
    # Excluye claves del propio localizador que no son literales de interfaz.
    problems: list[str] = []
    for lang in LANGS:
        missing = sorted(k for k in code_keys if k not in tables[lang])
        extra = sorted(k for k in tables[lang] if k not in code_keys)
        if missing:
            problems.append(f"{lang}: faltan {len(missing)} claves: " + " | ".join(missing[:12]))
        if extra:
            problems.append(f"{lang}: sobran {len(extra)} claves: " + " | ".join(extra[:12]))
        empty = sorted(k for k, v in tables[lang].items() if not v.strip())
        if empty:
            problems.append(f"{lang}: traducciones vacías: " + " | ".join(empty[:12]))
    if problems:
        print("\n".join(problems), file=sys.stderr)
        raise SystemExit(1)

    ordered_keys = sorted(code_keys)
    lines = [
        "// Archivo generado por scripts/build_locales.py a partir de Locales/*.txt.",
        "// No editar a mano: modifica los catálogos de Locales/ y vuelve a ejecutar el script.",
        "import Foundation",
        "",
        "enum LocalizationCatalog {",
        "    static func table(for language: AppLanguage) -> [String: String] {",
        "        switch language {",
        "        case .en, .system: return [:]",
    ]
    for lang in LANGS:
        lines.append(f"        case .{lang}: return {lang}Table")
    lines += [
        "        }",
        "    }",
        "",
        "    static let englishKeys: [String] = [",
    ]
    for key in ordered_keys:
        lines.append(f'        "{escape_swift(key)}",')
    lines += ["    ]", ""]
    for lang in LANGS:
        lines.append(f"    private static let {lang}Table: [String: String] = [")
        table = tables[lang]
        for key in ordered_keys:
            lines.append(
                f'        "{escape_swift(key)}": "{escape_swift(table[key])}",'
            )
        lines += ["    ]", ""]
    lines += ["}", ""]
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"LocalizationCatalog.swift generado: {len(ordered_keys)} claves × {len(LANGS)} idiomas")


if __name__ == "__main__":
    main()
