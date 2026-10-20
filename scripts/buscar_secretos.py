"""Busca secretos en lo que se va a commitear.

Se usa desde el hook de pre-commit y tambien en CI. No depende de nada: es
un archivo de Python de la biblioteca estandar, para que se pueda ejecutar en
cualquier maquina sin instalar nada.

Que busca:
  - claves de servicio de Supabase (`sb_secret_`)
  - JWT
  - claves de AWS, Stripe y Google
  - claves privadas PEM
  - cadenas de conexion con contrasena

Que NO busca, a proposito:
  - la palabra `service_role`: las migraciones la mencionan en comentarios y
    en permisos legitimos. Lo que no puede aparecer es la CLAVE.
  - `sb_publishable_`: la clave publica va en el cliente por diseno. Solo se
    marca cuando viene con el valor real pegado, no cuando es una plantilla.

Uso:
  python scripts/buscar_secretos.py            # revisa todo el arbol
  python scripts/buscar_secretos.py --staged   # revisa lo que se va a commitear
"""

from __future__ import annotations

import re
import subprocess
import sys
from pathlib import Path

REGLAS: list[tuple[str, str]] = [
    ("clave de servicio de Supabase", r"sb_secret_[A-Za-z0-9_\-]{16,}"),
    ("JWT", r"eyJ[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{10,}\.[A-Za-z0-9_\-]{5,}"),
    ("clave de acceso de AWS", r"AKIA[0-9A-Z]{16}"),
    ("clave secreta de Stripe", r"sk_live_[A-Za-z0-9]{16,}"),
    ("clave publica de Stripe", r"pk_live_[A-Za-z0-9]{16,}"),
    ("clave de API de Google", r"AIza[0-9A-Za-z_\-]{35}"),
    ("clave privada PEM", r"-----BEGIN [A-Z ]*PRIVATE KEY-----"),
    (
        "cadena de conexion con contrasena",
        r"postgres(?:ql)?://[^\s:@]+:[^\s@]+@",
    ),
    (
        "clave publica de Supabase con valor real",
        r"sb_publishable_[A-Za-z0-9_\-]{40,}",
    ),
]

# Valores de ejemplo que no son secretos.
MARCAS_DE_EJEMPLO = ("...", "<", "TU_", "example", "EXAMPLE", "xxxx", "changeme", "changeme")


def _es_placeholder(linea: str) -> bool:
    return any(marca in linea for marca in MARCAS_DE_EJEMPLO)


def _revisar_contenido(nombre: str, contenido: str) -> list[str]:
    hallazgos: list[str] = []
    for numero, linea in enumerate(contenido.splitlines(), 1):
        if _es_placeholder(linea):
            continue
        for etiqueta, patron in REGLAS:
            if re.search(patron, linea):
                hallazgos.append(f"{nombre}:{numero}  {etiqueta}")
    return hallazgos


def _archivos_preparados() -> list[str]:
    salida = subprocess.run(
        ["git", "diff", "--cached", "--name-only", "--diff-filter=ACM"],
        capture_output=True,
        text=True,
        check=False,
    ).stdout
    return [linea for linea in salida.splitlines() if linea.strip()]


def _contenido_preparado(ruta: str) -> str | None:
    resultado = subprocess.run(
        ["git", "show", f":{ruta}"],
        capture_output=True,
        check=False,
    )
    if resultado.returncode != 0:
        return None
    try:
        return resultado.stdout.decode("utf-8")
    except UnicodeDecodeError:
        return None  # es binario


def _archivos_del_arbol() -> list[str]:
    raiz = Path(".")
    ignorados = {".git", "build", ".dart_tool", ".idea", "node_modules"}
    archivos: list[str] = []
    for ruta in raiz.rglob("*"):
        if not ruta.is_file():
            continue
        if any(parte in ignorados for parte in ruta.parts):
            continue
        archivos.append(ruta.as_posix())
    return archivos


def main() -> int:
    en_area = "--staged" in sys.argv

    if en_area:
        nombres = _archivos_preparados()
    else:
        nombres = _archivos_del_arbol()

    hallazgos: list[str] = []
    for nombre in nombres:
        if en_area:
            contenido = _contenido_preparado(nombre)
        else:
            try:
                contenido = Path(nombre).read_text(encoding="utf-8")
            except (UnicodeDecodeError, OSError):
                continue
        if contenido is None:
            continue
        hallazgos.extend(_revisar_contenido(nombre, contenido))

    if hallazgos:
        print("Se encontraron posibles secretos:\n")
        for hallazgo in hallazgos:
            print(f"  {hallazgo}")
        print(
            "\nSi de verdad es un ejemplo, marcalo como plantilla o deja el "
            "valor vacio. Si es un secreto real, cambialo ya: escribirlo en "
            "el repositorio lo deja expuestos."
        )
        return 1

    print(f"Sin secretos. {len(nombres)} archivo(s) revisado(s).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
