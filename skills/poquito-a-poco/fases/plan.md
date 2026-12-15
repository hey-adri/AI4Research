# Fase 5 — Plan

Objetivo: convertir las decisiones en tareas pequeñas y en comprobaciones que se ejecutan solas.

## 1. Tareas

Escribe `_agente/tareas.md` con la plantilla `plantillas/tareas.md`. Reparte el trabajo en **tandas**: cada tanda son varias tareas que se pueden hacer a la vez, y cada tarea tiene **un único archivo de salida** en `trabajo/` que nadie más toca (por ejemplo `trabajo/partes/parte_03.csv`). Si al final hay que juntar las partes, eso es una tarea más, en su propia tanda.

Tamaño de una tarea: lo que un subagente hace bien de una vez. Como guía, unas 50 respuestas cortas o 10 páginas. Mejor tareas pequeñas y muchas.

## 2. Comprobaciones

Cada punto de control de la entrevista se convierte en una comprobación:

- **Si se puede contar** → un script de Python en `_agente/comprobaciones/`, uno por punto de control, con nombre `NN_que_comprueba.py`. Reglas del script:
  - lee `trabajo/` (y `datos_originales/` si compara con la entrada), nunca escribe;
  - imprime una línea que empieza por `OK:` o `FALLO:` seguida de las cifras (por ejemplo `FALLO: 7 filas sin código de 412`) y, si falla, hasta 10 ejemplos;
  - termina con código de salida 0 si pasa y 1 si falla;
  - comprueba solo los archivos que ya existen, porque se ejecuta tras cada tanda. Lo que solo tiene sentido con todo hecho (por ejemplo «salen tantas filas como entraron») va en un script cuyo nombre empieza por `final_`, que solo se ejecuta al final.
- **Si no se puede contar** → una instrucción para el revisor en `_agente/comprobaciones/revisor.md`: qué mirar, en cuántos casos y qué cuenta como fallo.

Pruébalas ahora: ejecuta cada script sobre un `trabajo/` vacío o de juguete y confirma que **falla** cuando debe fallar. Una comprobación que nunca falla no comprueba nada. Para ejecutarlas todas de una vez, desde la carpeta del proyecto: `uv run python .opencode/skills/poquito-a-poco/scripts/comprobar.py` (añade `--final` para incluir las `final_`, y `--with <librería>` antes de `python` si tus scripts la necesitan).

## 3. Estimación

Calcula cuánto llevará: número de tareas × unos 2 minutos por tarea, dividido entre las que van a la vez (4 por tanda), más un 30 %. Redondea al alto. Rellena el apartado «Trabajo desatendido» que ya existe en `_agente/PROGRESO.md` (tandas: 0 de N, estimación); edítalo en su sitio, sin añadir otro.

## 4. Luz verde

Cuéntale al usuario, en 4–6 líneas: cuántas tandas y tareas, qué se comprobará solo y qué mirará el revisor, y cuánto calculas que tardará. Añade:

> Mientras trabajo puedes dejar el ordenador, pero que no se suspenda. Si te pido abrir una conversación nueva, ábrela y pega el texto que te dé. Cuando acabe verás **HE TERMINADO. Revisemos.**

Pregunta: «¿Empiezo?». Haz un punto de guardado (`git add -A`, `git commit -m "Punto de guardado: plan"`). Con su sí, `Fase: 6 · Trabajo desatendido`.
