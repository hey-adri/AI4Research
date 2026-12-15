# Fase 10 — Retro

Objetivo: que la próxima vez salga mejor. Se hace sola tras cada versión aceptada y dura poco.

## 1. Busca qué mejorar

Relee los informes de tandas (`_agente/informes/`), `dudas.md` y los fallos de la revisión. Busca, por este orden:

- **Glosario**: un término que provocó dudas o fallos y merece definición o ejemplo.
- **Puntos de control**: un fallo que el usuario encontró a mano y un script podría haber detectado; o una comprobación que nunca falló porque no comprobaba nada.
- **Receta**: si es un tipo de encargo que se repetirá (por ejemplo, codificar la misma pregunta en la siguiente oleada), guardar la tarea como receta.

En este paso solo lees. Los archivos se tocan en el paso 3.

## 2. Proponer

Elige como mucho **3 propuestas**, las de más peso. Preséntalas **una a una**, con el formato de la entrevista: qué pasó, qué propones cambiar y tu recomendación. Termina tu mensaje con la pregunta y espera la respuesta.

## 3. Aplicar solo lo aprobado

Solo después de que el usuario diga sí a una propuesta, aplícala con **una** edición y comprueba el resultado una vez. Si una edición deja el archivo igual que estaba, es que ya estaba bien: pasa a lo siguiente. Luego presenta la propuesta siguiente.

- Glosario o puntos de control → edita `glosario.md` o `_agente/comprobaciones/`.
- Receta → escribe `_agente/recetas/<nombre>.md`: la tarea, las decisiones, el glosario y las comprobaciones que hay que reutilizar, y en qué difiere la próxima vez. Añade una línea en `AGENTS.md`: «Receta disponible: `_agente/recetas/<nombre>.md` — <cuándo usarla>».

Apunta en `_agente/lecciones.md` cada propuesta con su resultado (aprobada o no) y la fecha. Punto de guardado: `git add -A` y `git commit -m "Punto de guardado: retro"`.

## Al terminar

`Fase: Terminado (vNN)`. Despídete en dos líneas: dónde está el entregable (`entregables/vNN/`) y que, para otro encargo sobre los mismos datos, basta con escribir @poquito-a-poco.
