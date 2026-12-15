# Fase 9 — Revisión

El usuario vuelve y revisáis juntos `trabajo/`. Se hace en el chat, una cosa cada vez, como la entrevista: le enseñas algo, le haces una pregunta, esperas.

## 1. Las cifras

Ejecuta todas las comprobaciones (`uv run python .opencode/skills/poquito-a-poco/scripts/comprobar.py --final`) y enséñale el resultado como una lista corta en palabras llanas: «Todas las 412 respuestas tienen código ✔», «“Otros” es el 6 % ✔». Si hubo tareas apartadas, díselo aquí.

## 2. Las dudas

Recorre `_agente/dudas.md` una a una, con el formato de la entrevista (caso, opciones, tu recomendación). Cada decisión va a `decisiones.md`. Si cambia algo ya hecho, apúntalo como tarea nueva en `tareas.md`; no lo arregles durante la revisión.

## 3. La muestra

Saca una muestra al azar con el script, no eligiéndola tú:

```
uv run python .opencode/skills/poquito-a-poco/scripts/muestra.py --total <nº de casos> --n <tamaño acordado>
```

Devuelve los números de caso y la semilla; apunta la semilla en el informe. Enséñale los casos de 5 en 5 (entrada y resultado, uno por línea) y pregúntale: «¿Alguno está mal? Dime cuáles, o “todos bien”». Apunta cada fallo que señale.

La muestra es **la parte que revisa una persona**: solo cuenta lo que diga el usuario. Aquí no hay recomendación tuya. Si contesta «lo que tú recomiendes» o algo que no deja claro si los ha mirado, explícale en una frase que esta revisión no la puede hacer la IA y vuelve a preguntar por el mismo bloque.

## 4. ¿Se acepta?

Pregunta: «¿Damos por bueno este resultado?».

- **Sí** →
  1. copia `trabajo/` a `entregables/vNN/` (el siguiente número libre: `v01`, `v02`…);
  2. escribe `entregables/vNN/METODOLOGIA.md` con `plantillas/METODOLOGIA.md`;
  3. punto de guardado: `git add -A` y `git commit -m "Punto de guardado: entregable vNN"`;
  4. `Fase: 10 · Retro`.
- **No** → convierte cada comentario en una tarea nueva en `tareas.md`, actualiza los puntos de control si el usuario lo decide, y vuelve a la fase 6 (`Fase: 6 · Trabajo desatendido`).

## 5. Informe

En los dos casos, escribe `_agente/informes/revision_AAAA-MM-DD.md` con dos apartados separados:

- **Verificado**: cada comprobación con sus cifras, la muestra (tamaño, semilla, fallos encontrados) y las dudas resueltas.
- **NO verificado**: todo lo demás, dicho claramente. Por ejemplo: «De 412 respuestas, el usuario miró 20; las otras 392 solo pasaron las comprobaciones automáticas».

Enséñale el apartado «NO verificado» antes de terminar: es lo que tendrá que mencionar si usa el resultado.
