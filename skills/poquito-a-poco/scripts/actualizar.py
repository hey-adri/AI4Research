"""Pone al día la copia de poquito-a-poco que lleva el proyecto.

Compara el número de versión de la copia del proyecto (`.opencode/skills/poquito-a-poco/VERSION`)
con el de la copia instalada en este ordenador (`~/.config/opencode/skills/poquito-a-poco/VERSION`).
Solo actualiza hacia una versión MÁS NUEVA: si el ordenador tiene una más vieja (por ejemplo,
otro ordenador que abre el mismo proyecto en SACO sin haber pasado el instalador), no toca nada.

Uso, desde la carpeta del proyecto (se ejecuta la copia instalada, no la del proyecto):
    python ~/.config/opencode/skills/poquito-a-poco/scripts/actualizar.py

Imprime una sola línea, que empieza por:
    ACTUALIZADA       la copia del proyecto se ha cambiado por la instalada
    AL_DIA            no hacía falta nada
    ORDENADOR_ANTIGUO este ordenador tiene una versión más vieja que el proyecto
    SIN_INSTALAR      no hay copia instalada en este ordenador
Solo usa la biblioteca estándar de Python.
"""

import shutil
import sys
from pathlib import Path

NOMBRE = "poquito-a-poco"
INSTALADA = Path.home() / ".config" / "opencode" / "skills" / NOMBRE
PROYECTO = Path.cwd() / ".opencode" / "skills" / NOMBRE
PLUGIN = Path.cwd() / ".opencode" / "plugins" / f"{NOMBRE}.js"


def version(carpeta: Path) -> tuple[int, ...]:
    """Versión como tupla de números; sin archivo VERSION cuenta como (0,) (copias anteriores a 0.1.3)."""
    try:
        texto = (carpeta / "VERSION").read_text(encoding="utf-8").strip()
        return tuple(int(p) for p in texto.split("."))
    except (OSError, ValueError):
        return (0,)


def texto(v: tuple[int, ...]) -> str:
    return "sin número" if v == (0,) else ".".join(map(str, v))


def main() -> int:
    if not (INSTALADA / "SKILL.md").is_file():
        print("SIN_INSTALAR: no hay copia de poquito-a-poco instalada en este ordenador.")
        return 0
    v_inst, v_proy = version(INSTALADA), version(PROYECTO)
    if v_inst < v_proy:
        print(f"ORDENADOR_ANTIGUO: el proyecto tiene la versión {texto(v_proy)} y este ordenador la {texto(v_inst)}.")
        return 0
    if v_inst == v_proy and (PROYECTO / "SKILL.md").is_file() and PLUGIN.is_file():
        print(f"AL_DIA: versión {texto(v_proy)}.")
        return 0
    if PROYECTO.exists():
        shutil.rmtree(PROYECTO)
    shutil.copytree(INSTALADA, PROYECTO, ignore=shutil.ignore_patterns("__pycache__", ".DS_Store"))
    PLUGIN.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy2(INSTALADA / "plugin" / f"{NOMBRE}.js", PLUGIN)
    print(f"ACTUALIZADA: de la versión {texto(v_proy)} a la {texto(v_inst)}.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
