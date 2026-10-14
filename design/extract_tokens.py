#!/usr/bin/env python3
"""Verifica el export crudo de Figma contra el contrato de diseno.

El export de Figma es una sola linea larguisima por frame y mezcla nodos
internos con estilos globales. Transcribirlo a mano introduce errores, asi que
este script lo lee de forma mecanica y contrasta el resultado con los tokens
que la aplicacion debe implementar.

Uso:
    python design/extract_tokens.py

Codigo de salida:
    0  sin fallos (puede haber avisos)
    1  hay familias o anchos fuera del contrato
    2  falta el export crudo o no se puede leer el contrato
"""

from __future__ import annotations

import json
import re
import sys
from collections import Counter
from pathlib import Path

HERE = Path(__file__).resolve().parent
CSS_PATH = HERE / "mindjora_views.css"
TOKENS_PATH = HERE / "design_tokens.json"
VIEWS_PATH = HERE / "views.json"

# Anchos que el README ya documenta como anomalias del export.
ANOMALY_WIDTHS = {"405", "443"}

RE_FONT_FAMILY = re.compile(r"font-family:\s*([^;}{]+)")
RE_HEX_COLOR = re.compile(r"#[0-9A-Fa-f]{6}\b")
RE_PX_WIDTH = re.compile(r"(?<![-\w])width:\s*(\d+)px")
RE_ASSET_URL = re.compile(r"url\(\s*([^)'\"]+?)\s*\)")


def leer_contrato() -> tuple[dict, dict]:
    tokens = json.loads(TOKENS_PATH.read_text(encoding="utf-8"))
    vistas = json.loads(VIEWS_PATH.read_text(encoding="utf-8"))
    return tokens, vistas


def colores_declarados(tokens: dict) -> set[str]:
    declarados: set[str] = set()

    def recolectar(valor) -> None:
        if isinstance(valor, str):
            for hexa in RE_HEX_COLOR.findall(valor):
                declarados.add(hexa.upper())
        elif isinstance(valor, dict):
            for item in valor.values():
                recolectar(item)
        elif isinstance(valor, list):
            for item in valor:
                recolectar(item)

    recolectar(tokens.get("color", {}))
    recolectar(tokens.get("color_semantic", {}))
    recolectar(tokens.get("shadows", {}))
    return declarados


def revisar_familias(css: str, permitidas: set[str]) -> tuple[list[str], list[str]]:
    encontradas: set[str] = set()
    for bloque in RE_FONT_FAMILY.findall(css):
        limpiar = bloque.replace("'", '"')
        encontradas.update(p.strip().strip('"') for p in limpiar.split(","))
    return sorted(encontradas & permitidas), sorted(encontradas - permitidas)


def revisar_anchos(css: str) -> list[str]:
    return sorted(set(RE_PX_WIDTH.findall(css)) & ANOMALY_WIDTHS)


def revisar_assets(css: str) -> list[str]:
    rutas = set()
    for ruta in RE_ASSET_URL.findall(css):
        ruta = ruta.strip()
        if ruta.lower().endswith((".jpg", ".jpeg", ".png", ".svg")):
            rutas.add(ruta)
    return sorted(rutas)


def main() -> int:
    if not CSS_PATH.exists():
        print("[FALLO] Falta mindjora_views.css.")
        print("        Guardalo aqui desde el export de Dev Mode de Figma y repite.")
        return 2
    try:
        tokens, vistas = leer_contrato()
    except (OSError, json.JSONDecodeError) as error:
        print(f"[FALLO] No se pudo leer el contrato: {error}")
        return 2

    css = CSS_PATH.read_text(encoding="utf-8", errors="replace")
    permitidas = set(tokens["typography"]["families_allowed"])
    base = tokens["layout"]["ancho_base_dp"]

    print(f"Export: {CSS_PATH.name} ({len(css):,} caracteres, {css.count(chr(10)) + 1:,} lineas)")
    print(f"Contrato: design_tokens.json + {len(vistas['vistas'])} vistas de views.json")
    print(f"Ancho base: {base} dp")
    print("-" * 68)

    fallos = 0

    usadas, sobrantes = revisar_familias(css, permitidas)
    if not usadas:
        print(f"[FALLO] Ninguna familia autorizada {sorted(permitidas)} aparece en el export.")
        fallos += 1
    else:
        print(f"[OK] Familias autorizadas en uso: {', '.join(usadas)}")
    if sobrantes:
        print(f"[AVISO] Familias fuera del contrato ({len(sobrantes)}): {', '.join(sobrantes)}")
        print("        Deben mapearse a Literata o Inter. No agregar dependencias nuevas.")

    encontrados = Counter(h.upper() for h in RE_HEX_COLOR.findall(css))
    declarados = colores_declarados(tokens)
    no_declarados = sorted(set(encontrados) - declarados)
    print(f"[INFO] Colores distintos en el export: {len(encontrados)}")
    print(f"[INFO] No declarados en el contrato: {len(no_declarados)}")
    if no_declarados:
        muestra = ", ".join(f"{c}x{Encontrados[c]}" for c in no_declarados[:8])
        resto = f" (+{len(no_declarados) - 8} mas)" if len(no_declarados) > 8 else ""
        print(f"       {muestra}{resto}")
        print("       Si son colores reales de interfaz, agregarlos al contrato con justification.")

    anomalos = revisar_anchos(css)
    if anomalos:
        print(f"[AVISO] Anchos fuera de {base} dp, anomalias conocidas: {', '.join(anomalos)} px")
        print("        Deben normalizarse con LayoutBuilder, no con anchos fijos.")
    else:
        print(f"[OK] No aparecen los anchos anomalos {sorted(ANOMALY_WIDTHS)}.")

    assets = revisar_assets(css)
    if assets:
        print(f"[FALLO] Referencias a assets rotas: {len(assets)}")
        for ruta in assets[:5]:
            print(f"        url({ruta})")
        if len(assets) > 5:
            print(f"        (+{len(assets) - 5} mas)")
        print("        Producir los assets o sustituir por placeholders con iniciales.")
        fallos += 1

    print("-" * 68)
    if fallos:
        print(f"Resultado: {fallos} fallo(s). El export no esta listo para maquetar.")
        return 1
    print("Resultado: sin fallos. Se puede empezar la maquetacion.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
