# Fase 3 — Exploración

Objetivo: saber qué hay en `datos_originales/` antes de preguntar nada al usuario, para que la entrevista sea corta y concreta.

## 1. Inventario

Lista los archivos de `datos_originales/` con su tamaño y formato. Para leer formatos que no son texto (Excel, Word, SPSS `.sav`, PDF…) hará falta Python con alguna librería. Si no está:

- Dile al usuario qué vas a instalar y para qué, en una frase, y espera su sí.
- Instala `uv` (Windows: `winget install --id astral-sh.uv -e`; Mac: `curl -LsSf https://astral.sh/uv/install.sh | sh`). No necesita permisos de administrador.
- Ejecuta los scripts con `uv run --with <librería> python <script>` (por ejemplo `--with pandas --with openpyxl` para Excel, `--with pyreadstat` para `.sav`, `--with python-docx` para Word).

Los scripts que escribas para explorar van en `_agente/scripts/`.

## 2. Una tanda de exploradores

Lanza a la vez un subagente por archivo (o por grupo de archivos pequeños). A cada uno le das la ruta y este encargo:

> Mira este archivo de datos sin modificarlo. Devuélveme un resumen de 15 líneas como máximo: qué contiene, cuántos registros o páginas, qué columnas o partes tiene, qué idioma, 3 ejemplos cortos y cualquier cosa rara que veas (vacíos, duplicados, codificación extraña). Cuenta con un script, no a ojo. Escribe el resumen en `_agente/exploracion/<nombre-del-archivo>.md` y devuélvemelo.

## 3. Investigar el tema (si hace falta)

Si los datos tratan de algo con vocabulario técnico o una clasificación conocida (por ejemplo, una clasificación oficial de ocupaciones), lanza un subagente que busque en internet fuentes fiables sobre el tema. En la búsqueda van solo palabras del tema; nunca frases, nombres ni cifras de los datos. Que apunte las fuentes en `_agente/exploracion/tema.md`. Dile también que tiene unos 10 minutos y que, si el buscador da error, no busque por otros caminos (por ejemplo, descargando páginas con comandos): que lo apunte en `tema.md` y vuelva. Si vuelve sin nada, sigue sin la investigación y apúntalo en `decisiones.md`.

## 4. Datos públicos (si ayudan)

Hay fuentes de datos públicos españoles que el agente puede consultar directamente (INE, Eurostat, BOE, Congreso, presupuestos, ayuntamientos, alquiler…). Para ver el catálogo:

```
uv run python .opencode/skills/poquito-a-poco/scripts/fuentes.py lista
```

Añade una fuente solo si vas a usarla en un paso concreto de este trabajo (por ejemplo, la ley del BOE que hay que citar en la metodología, o la población del INE para un cálculo que pide el encargo). «Podría servir de contexto» no basta. Como mucho tres:

```
uv run python .opencode/skills/poquito-a-poco/scripts/fuentes.py añadir <nombre> [<nombre>…]
```

Si dice `AÑADIDAS`, apúntalo en `_agente/decisiones.md` (qué fuente y en qué paso la usarás) y díselo al usuario así: «He añadido a este proyecto <fuentes>, de datos públicos, para <para qué>. Escribe /reload y pulsa Enter para activarlas; después vuelve a escribir @poquito-a-poco». Espera. Si dice `YA ESTABAN`, sigue.

Si ninguna encaja, no añadas nada. Las reglas para usarlas están en `SKILL.md`.

## 5. Resumen para ti

Escribe `_agente/exploracion.md`: qué hay, cuánto, qué fuentes de datos públicos tiene el proyecto, qué parece pedir el trabajo, qué está poco claro y las preguntas que harás en la entrevista. Este es el archivo que se relee en conversaciones futuras; los resúmenes por archivo quedan como detalle.

Cuéntale al usuario lo que has visto en 3–5 líneas, sin tecnicismos, y pasa a la entrevista.
