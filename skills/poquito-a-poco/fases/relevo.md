# Relevo

Como el cambio de turno en un hospital: quien entra no sabe nada de lo que pasó, así que la nota tiene que bastar sola.

## Pasos

1. **No empieces nada nuevo.** Si hay subagentes trabajando, espera a que vuelvan todos y apunta lo que devuelvan.
2. **Punto de guardado**: `git add -A` y `git commit -m "Punto de guardado: relevo"`.
3. **Nota de relevo** en `_agente/relevos/AAAA-MM-DD_HHMM.md`, con la fecha y la hora del reloj del ordenador (por ejemplo `2026-12-15_1724.md`), para que se ordenen solas. Secciones:
   - **Fase actual** y qué paso de esa fase toca ahora.
   - **Hecho**: lo terminado desde la nota anterior (tandas, decisiones, archivos).
   - **Pendiente**: lo que falta, en orden.
   - **En el aire**: lo que estaba a medias, dudas abiertas y cualquier cosa que la siguiente conversación no deduciría leyendo los archivos.
   - **Siguiente paso**: una sola acción concreta.
   Lo que ya está en `decisiones.md`, `glosario.md`, `tareas.md` o `PROGRESO.md` no se copia: se nombra el archivo.
4. **Actualiza** `_agente/PROGRESO.md` (línea `Fase:` y enlace a la nota).
5. **Al usuario**, sin hablar de porcentajes ni de tokens:
   > Llevo mucho trabajo acumulado; para no perder detalle, seguimos en una conversación nueva. Abre una conversación nueva y pega este texto:
   >
   > `Sigue con poquito a poco desde la nota _agente/relevos/AAAA-MM-DD_HHMM.md`

Después no hagas nada más en esta conversación.
