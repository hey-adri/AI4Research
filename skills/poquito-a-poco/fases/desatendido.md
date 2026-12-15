# Fase 6 — Trabajo desatendido

El usuario no está mirando. Trabajas solo hasta que todas las tareas estén aceptadas. Las decisiones, el glosario y los puntos de control **quedan fijos** durante esta fase: lo que surja nuevo va a `_agente/dudas.md` y se decide en la revisión.

## Si vienes de una interrupción

Si `git status` muestra cambios sin guardar en `trabajo/`, la última tanda quedó a medias: deshazla con `git restore --source=HEAD --staged --worktree -- trabajo/` y `git clean -fd trabajo/`, y repítela.

## El ciclo de cada tanda

Repite hasta que no queden tareas pendientes en `_agente/tareas.md`:

1. **Lanza la tanda**: un subagente por tarea, todos a la vez (como mucho 4). A cada uno le das:
   - la tarea y su único archivo de salida;
   - las rutas de `_agente/decisiones.md` y `_agente/glosario.md`, que debe leer antes de empezar;
   - esta regla: «Escribe solo en tu archivo de salida. Si un caso no encaja en nada de lo decidido, resuélvelo de la forma más prudente, márcalo como dudoso en tu archivo y apúntalo en tu respuesta. Devuélveme como mucho 5 líneas: qué has hecho, cuántos casos y cuáles son dudosos.»
2. **Espera** a que vuelvan todos. Apunta los casos dudosos en `_agente/dudas.md`.
3. **Revisión de la tanda.** Lanza un subagente **revisor** nuevo, que no ha hecho el trabajo, con este encargo:
   > Ejecuta `uv run python .opencode/skills/poquito-a-poco/scripts/comprobar.py` desde la carpeta del proyecto y sigue las instrucciones de `_agente/comprobaciones/revisor.md` sobre los archivos de esta tanda: <lista>. No arregles nada. Escribe el resultado en `_agente/informes/tanda_NN.md` (cada comprobación con OK o FALLO y sus cifras) y devuélveme una línea: ACEPTADA o RECHAZADA, y por qué.
4. **Si la tanda es ACEPTADA**: marca sus tareas como hechas en `tareas.md`, actualiza `_agente/PROGRESO.md` y crea un punto de guardado: `git add -A` y `git commit -m "Punto de guardado: tanda NN aceptada"`.
5. **Si es RECHAZADA**: vuelve al último punto de guardado solo en `trabajo/` (los dos comandos de arriba), escribe en `tareas.md` qué falló y repite la tanda con esa corrección en el encargo. Si la misma tanda falla 3 veces, déjala apartada, apúntalo en `dudas.md` y sigue con las demás.

Las comprobaciones son la última palabra: si un script dice FALLO, es fallo, aunque al leer el archivo te parezca bien.

## PROGRESO.md

Tras cada tanda, actualiza en `_agente/PROGRESO.md`: tandas hechas / total, tareas apartadas, hora de la última tanda y la estimación de lo que queda. Si el usuario vuelve y pregunta, respóndele con esto en dos líneas.

## Al terminar

Cuando no quedan tareas pendientes, ejecuta todas las comprobaciones una última vez, ahora con `--final`. Si alguna falla, conviértela en tareas nuevas y vuelve al ciclo. Escribe `Fase: 8 · Fin` y sigue con el paso 8 de la skill.
