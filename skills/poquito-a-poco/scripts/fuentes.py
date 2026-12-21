"""Fuentes de datos públicos españoles (servidores MCP de reforma-digital.es) para el proyecto.

Uso, desde la carpeta del proyecto:
    uv run python .opencode/skills/poquito-a-poco/scripts/fuentes.py lista
    uv run python .opencode/skills/poquito-a-poco/scripts/fuentes.py añadir ine boe
    uv run python .opencode/skills/poquito-a-poco/scripts/fuentes.py activas

`lista` muestra el catálogo. `añadir` las apunta en `opencode.jsonc` del proyecto
(lo crea si no existe y respeta lo que ya hubiera); OpenCode las carga tras /reload.
`activas` dice cuáles tiene ya el proyecto.
Termina con código 0 si todo va bien y 1 si algo falla.
"""

import json
import re
import sys
from pathlib import Path

BASE = "https://reforma-digital.es/mcp/"
CONFIG = Path("opencode.jsonc")

# nombre: (qué cubre, fuente original que hay que citar)
CATALOGO = {
    "ine": ("Estadísticas oficiales de España: precios (IPC), empleo y paro (EPA), población, vivienda, economía", "INE"),
    "eustat": ("Estadísticas del País Vasco por territorio: precios, empleo, población, economía, turismo", "Eustat"),
    "idescat": ("Estadísticas de Cataluña por comarca y municipio: población, empleo, afiliación, nacimientos, economía", "Idescat"),
    "eurostat": ("Estadísticas de la UE para comparar España con otros países: paro, inflación, PIB, deuda, población", "Eurostat"),
    "boe": ("Sumario diario del BOE y texto consolidado de leyes y decretos", "BOE"),
    "borme": ("Registro Mercantil: constituciones, nombramientos, ceses, disoluciones, concursos", "BORME"),
    "congreso": ("Congreso de los Diputados: votaciones con el voto de cada diputado, preguntas parlamentarias, diarios de sesiones", "Congreso de los Diputados"),
    "presupuestos": ("Presupuestos Generales del Estado 2017-2026: gasto real, inversiones por provincia, ingresos, personal", "Ministerio de Hacienda / IGAE"),
    "municipios": ("Ayuntamientos: deuda, pago a proveedores, cuentas, impuestos, contratos, subvenciones, sueldos", "Ministerio de Hacienda"),
    "subvenciones": ("Convocatorias y concesiones de subvenciones y ayudas de todas las administraciones", "Base de Datos Nacional de Subvenciones"),
    "contratacion": ("Licitaciones públicas: importes, plazos, lotes y adjudicatarios", "Plataforma de Contratación del Sector Público"),
    "serpavi": ("Precio del alquiler por municipio, con superficie y número de viviendas", "SERPAVI, Ministerio de Vivienda"),
    "catastro": ("Datos de inmuebles: uso, superficie, año de construcción, plantas", "Catastro"),
    "banco-espana": ("Boletín Estadístico: deuda y déficit públicos, crédito, tipos, Euríbor, balanza de pagos", "Banco de España"),
    "bce": ("Tipos del BCE, Euríbor, bono a 10 años por país, prima de riesgo", "Banco Central Europeo"),
    "cnmv": ("Operaciones de directivos con acciones de sus empresas", "CNMV"),
    "red-electrica": ("Precio de la luz por horas, mix de generación, renovables, demanda", "Red Eléctrica"),
    "carburantes": ("Precio del combustible en cada gasolinera", "Ministerio para la Transición Ecológica"),
    "renfe": ("Estaciones, horarios, precios y estado de los trenes", "Renfe"),
    "alsa": ("Paradas, horarios y precios de autobús", "ALSA"),
    "trafico": ("Incidencias de tráfico de la DGT en tiempo real", "DGT"),
}


def leer_config() -> dict:
    if not CONFIG.exists():
        return {"$schema": "https://opencode.ai/config.json"}
    texto = CONFIG.read_text(encoding="utf-8")
    # Quita comentarios // y /* */ que no estén dentro de una cadena, y comas finales.
    sin = re.sub(r'("(?:\\.|[^"\\])*")|//[^\n]*|/\*.*?\*/', lambda m: m.group(1) or "", texto, flags=re.S)
    sin = re.sub(r",(\s*[}\]])", r"\1", sin)
    return json.loads(sin)


def main() -> int:
    args = sys.argv[1:]
    orden = args[0] if args else "lista"

    if orden == "lista":
        for nombre, (cubre, fuente) in CATALOGO.items():
            print(f"{nombre}: {cubre} (citar: {fuente})")
        return 0

    try:
        config = leer_config()
    except (json.JSONDecodeError, OSError) as e:
        print(f"FALLO: no puedo leer {CONFIG}: {e}. No lo toco; pide ayuda con @ayuda.")
        return 1
    mcp = config.setdefault("mcp", {})

    if orden == "activas":
        activas = [n for n in mcp if mcp[n].get("url", "").startswith(BASE)]
        print("Activas: " + (", ".join(activas) if activas else "ninguna"))
        return 0

    if orden != "añadir" or len(args) < 2:
        print(__doc__)
        return 1
    desconocidas = [n for n in args[1:] if n not in CATALOGO]
    if desconocidas:
        print("FALLO: no están en el catálogo: " + ", ".join(desconocidas) + ". Mira `lista`.")
        return 1

    nuevas = [n for n in args[1:] if n not in mcp]
    for n in nuevas:
        mcp[n] = {"type": "remote", "url": BASE + n, "enabled": True}
    if nuevas:
        CONFIG.write_text(
            "// Configuración de OpenCode para este proyecto. La mantiene poquito-a-poco\n"
            "// (scripts/fuentes.py): fuentes de datos públicos que usa este trabajo.\n"
            + json.dumps(config, ensure_ascii=False, indent=2) + "\n",
            encoding="utf-8",
        )
        print("AÑADIDAS: " + ", ".join(nuevas) + ". Hace falta /reload para que OpenCode las cargue.")
    else:
        print("YA ESTABAN: " + ", ".join(args[1:]) + ". No hace falta /reload.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
