"""Elige al azar qué casos revisa el usuario, de forma reproducible.

Uso:
    uv run python .opencode/skills/poquito-a-poco/scripts/muestra.py --total 412 --n 20 [--semilla 1234]

Imprime la semilla y los números de caso (del 1 al total), ordenados.
Con la misma semilla sale siempre la misma muestra: apúntala en el informe.
"""

import argparse
import random
import secrets

p = argparse.ArgumentParser(description="Muestra aleatoria de casos para revisar")
p.add_argument("--total", type=int, required=True, help="número total de casos")
p.add_argument("--n", type=int, default=20, help="tamaño de la muestra (20 por defecto)")
p.add_argument("--semilla", type=int, help="para repetir una muestra anterior")
a = p.parse_args()

semilla = a.semilla if a.semilla is not None else secrets.randbelow(1_000_000)
n = min(a.n, a.total)
casos = sorted(random.Random(semilla).sample(range(1, a.total + 1), n))
print(f"Semilla: {semilla}")
print(f"Muestra de {n} de {a.total} casos: {', '.join(map(str, casos))}")
