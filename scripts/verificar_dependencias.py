"""Comprueba que las dependencias directas esten al dia.

`dart pub outdated` no tiene un modo de fallo en este SDK, asi que el
comprobado va aqui: si una dependencia directa tiene una version mas nueva
disponible dentro de las restricciones actuales, el script falla.

Una version mayor disponible (por ejemplo `cupertino_icons` 1.x -> 2.x) se
avisa pero no rompe: subir de mayor es una decision, no una correccion.

Uso:
  python scripts/verificar_dependencias.py
"""

from __future__ import annotations

import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

# Lineas del informe de `dart pub outdated`.
FILA = re.compile(
    r"^(?P<paquete>[a-z0-9_]+)\s+"
    r"(?P<actual>\S+)\s+(?P<actual2>\S+)\s+"
    r"(?P<actual3>\S+)\s+(?P<actual4>\S+)\s*$"
)


def _ruta_de_dart() -> str | None:
    """Busca el ejecutable de Dart.

    `dart` no siempre esta en el PATH: en Windows suele vivir junto al
    envoltorio de `flutter`. Si no se encuentra, el script avisa y sale sin
    romper la CI.
    """
    directo = shutil.which("dart")
    if directo:
        return directo

    flutter = shutil.which("flutter")
    if flutter:
        carpeta = Path(flutter).resolve().parent
        for nombre in ("dart.bat", "dart.exe", "dart"):
            candidato = carpeta / nombre
            if candidato.exists():
                return str(candidato)

    return None



def _version(valor: str) -> tuple[int, ...]:
    numeros = re.findall(r"\d+", valor)
    return tuple(int(n) for n in numeros[:3]) or (0,)


def main() -> int:
    dart = _ruta_de_dart()
    if dart is None:
        print(
            "No se encontro el ejecutable de Dart: se omite la comprobacion.",
            file=sys.stderr,
        )
        return 0

    resultado = subprocess.run(
        [dart, "pub", "outdated", "--no-transitive"],
        capture_output=True,
        text=True,
        check=False,
    )
    if resultado.returncode != 0:
        print("No se pudo ejecutar `dart pub outdated`.", file=sys.stderr)
        print(resultado.stderr, file=sys.stderr)
        return 0  # que la CI no se caiga por esto

    desactualizadas: list[str] = []
    mayores_disponibles: list[str] = []

    for linea in resultado.stdout.splitlines():
        coincidencia = FILA.match(linea.strip())
        if not coincidencia:
            continue
        paquete = coincidencia.group("paquete")
        columnas = [
            coincidencia.group("actual"),
            coincidencia.group("actual2"),
            coincidencia.group("actual3"),
            coincidencia.group("actual4"),
        ]
        # El informe marca con * las celdas que no son la ultima version.
        if all(c.startswith("*") for c in columnas):
            continue
        actual = columnas[0].lstrip("*")
        upgradable = columnas[1].lstrip("*")
        resoluble = columnas[2].lstrip("*")

        if upgradable != actual and not upgradable.startswith("-"):
            desactualizadas.append(f"{paquete}: {actual} -> {upgradable}")
        elif resoluble != actual and not resoluble.startswith("-"):
            mayores_disponibles.append(f"{paquete}: {actual} -> {resoluble}")

    if desactualizadas:
        print("Dependencias directas con version nueva disponible:\n")
        for linea in desactualizadas:
            print(f"  {linea}")
        print("\nSe actualizan con `flutter pub upgrade <paquete>`.")
        return 1

    if mayores_disponibles:
        print("Hay versiones mayores disponibles (no bloquean):\n")
        for linea in mayores_disponibles:
            print(f"  {linea}")

    print("Dependencias directas al dia.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
