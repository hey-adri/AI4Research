# Fase 4 — Entrevista

Objetivo: que todas las decisiones del encargo sean del usuario y queden escritas. Tú aportas los hechos (los has mirado en la exploración); el usuario decide.

## Cómo se pregunta

Una sola pregunta por mensaje, con este formato:

> **Pregunta 3 de unas 8 — Formato de salida**
> ¿Cómo quieres recibir el resultado?
> a) Un Excel con una columna nueva junto a cada respuesta
> b) Un Excel aparte con solo el identificador y el código
> c) Otra cosa (dime cuál)
> **Te recomiendo a)**, porque podrás revisar cada respuesta al lado de su código.

Espera la respuesta antes de la siguiente. Si responde «lo que tú recomiendes», toma tu recomendación. Cada respuesta se apunta enseguida en `_agente/decisiones.md` (una línea: fecha, pregunta, decisión). Lo que puedas averiguar mirando los datos, averígualo tú; no se lo preguntes.

## Qué hay que dejar decidido

Recorre estos temas en este orden, saltando los que ya estén claros:

1. **La tarea**, en una frase que el usuario reconozca como suya.
2. **Qué entra y qué no**: qué archivos, qué columnas, qué casos se excluyen.
3. **Formato de salida**: tipo de archivo, columnas, nombres.
4. **Glosario**: cada término que se pueda entender de dos maneras («respuesta vacía», «mención», «categoría “Otros”»). Propón una definición, pregunta si vale, y apúntala en `_agente/glosario.md` como `**Término**: definición. Ejemplo: …`. Si el usuario usa una palabra que choca con el glosario, díselo en el momento.
5. **Casos frontera**: inventa 2–3 ejemplos difíciles sacados de lo que viste en los datos y pregunta qué hacer con cada uno.
6. **Puntos de control**: lo que tiene que cumplirse para dar por bueno el trabajo. Propónlos tú y que el usuario los acepte o cambie. Buenos puntos de control se pueden contar: «todas las filas tienen código», «ningún código fuera de la lista», «el número de filas de salida es igual al de entrada», «“Otros” no pasa del 10 %». Los que no se pueden contar (por ejemplo «el código encaja con el sentido de la respuesta») los comprobará un revisor leyendo una muestra.
7. **Tamaño de la muestra** para la revisión final (recomienda 20).

## Última pregunta: el resumen

La entrevista no termina hasta que el usuario confirma el resumen. Hazlo como una pregunta más, con su número:

> **Última pregunta — ¿Está todo bien así?**
> <decisiones, glosario y puntos de control, en una lista corta>
> a) Sí, adelante
> b) Quiero cambiar algo (dime qué)
> **Te recomiendo a)** si no ves nada raro.

Si cambia algo, apúntalo y vuelve a enseñar el resumen. Con su sí, pon `Fase: 5 · Plan` en `_agente/PROGRESO.md` y la tarea en una frase en su apartado «Encargo».
