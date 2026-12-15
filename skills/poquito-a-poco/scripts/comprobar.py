"""Ejecuta todas las comprobaciones de `_agente/comprobaciones/` y resume el resultado.

Uso, desde la carpeta del proyecto:
    uv run python .opencode/skills/poquito-a-poco/scripts/comprobar.py [--final]

Cada comprobación es un script `NN_algo.py` que imprime una línea `OK: …` o `FALLO: …`
y termina con código 0 (pasa) o 1 (falla). Los scripts `final_*.py` solo se ejecutan
con `--final`, cuando el trabajo está completo.
Termina con código 0 si todas pasan y 1 si alguna falla o no se puede ejecutar.
"""

import subprocess
import sys
from pathlib import Path

CARPETA = Path("_agente") / "comprobaciones"


def main() -> int:
    final = "--final" in sys.argv[1:]
    if not CARPETA.is_dir():
        print(f"FALLO: no existe {CARPETA}. Ejecútame desde la carpeta del proyecto.")
        return 1
    scripts = sorted(p for p in CARPETA.glob("*.py") if final or not p.name.startswith("final_"))
    if not scripts:
        print("FALLO: no hay ninguna comprobación. Sin comprobaciones no se puede aceptar nada.")
        return 1

    fallos = 0
    for script in scripts:
        try:
            r = subprocess.run(
                [sys.executable, str(script)],
                capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=600,
            )
            salida = (r.stdout + r.stderr).strip()
            codigo = r.returncode
        except subprocess.TimeoutExpired:
            salida, codigo = "FALLO: tardó más de 10 minutos", 1
        primera = salida.splitlines()[0] if salida else ""
        paso = codigo == 0 and primera.startswith("OK")
        if not paso:
            fallos += 1
            if not primera.startswith("FALLO"):
                salida = f"FALLO: el script no se ejecutó bien (código {codigo})\n{salida}"
        print(f"[{'OK   ' if paso else 'FALLO'}] {script.name}")
        for linea in salida.splitlines()[: 1 if paso else 12]:
            print(f"        {linea}")

    print()
    print(f"Resumen: {len(scripts) - fallos} de {len(scripts)} comprobaciones pasan.")
    return 1 if fallos else 0


if __name__ == "__main__":
    sys.exit(main())
