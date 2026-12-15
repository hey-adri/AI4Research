# Prototipo del plugin — resultados de las pruebas (15/12/2026)

Probado con `opencode-cli` 2.4.2 (el que trae OpenCode Desktop 2.4.2, generación V2) y Qwen3.8 Flash Next del servicio del CSIC, en un proyecto de prueba en macOS.

## Lo que funciona

| Prueba | Resultado |
|---|---|
| El plugin se carga solo desde `.opencode/plugins/` del proyecto, sin tocar la configuración | ✅ |
| Cálculo del contexto con la misma fórmula que el indicador de la app (tokens de la última respuesta ÷ límite del modelo) | ✅ |
| **Relevo**: al quedar inactivo por encima del umbral, el plugin envía un mensaje; el agente crea punto de guardado, escribe la nota en `_agente/relevos/` y da al usuario la frase para la conversación nueva, sin hablar de tokens | ✅ |
| **Espera a los subagentes**: con 3 subagentes en vuelo, el plugin no pide el relevo hasta que aterriza el último (registro: «quedan 3» → «queda 1» → relevo) | ✅ |
| **Subagentes en paralelo**: 3 lanzados a la vez, escribieron sus archivos en el mismo intervalo de ~5 s | ✅ |
| Cartel `_agente/EN_USO.txt` escrito y renovado en cada llamada | ✅ |
| El aviso del cartel llega al modelo (se antepone al mensaje del usuario) | ✅ (ver pendiente 1) |
| Solo actúa en carpetas con `_agente/` | ✅ |

## Lecciones para el diseño

1. **Qwen Flash ignora las instrucciones de sistema que interrumpen su tarea.** Tanto el aviso del 70 % como el del cartel, puestos como instrucción de sistema, se ignoraron. Lo que sí obedece es **un mensaje**: el relevo se pide con un mensaje sintético cuando la sesión va a quedar inactiva (hook `experimental.idle`), y el aviso del cartel se antepone al mensaje del usuario (hook `prompt`). La instrucción de sistema queda solo como aviso suave («no lances tandas nuevas»).
2. **El hook `experimental.idle` informa de las tareas en segundo plano**: es justo el «drenar la cola de subagentes» del diseño, sin lógica propia.
3. **La configuración del instalador debe declarar el tamaño de contexto** del modelo (`limit.context`, 262 144 para Qwen3.8 Flash Next). Hoy no está y el plugin usa ese valor por defecto. Sin él, el indicador de la app tampoco muestra el porcentaje.
4. **En esta versión la compactación automática sí es configurable** (`compaction.buffer`, p. ej. `"25%"` para que salte al 75 %). Sirve de red de seguridad por encima del relevo al 70 %. (La investigación previa, basada en la documentación V1, decía que no.)
5. **`EN_USO.txt` y `plugin.log` deben ir en `.gitignore`**: en las pruebas acabaron en los puntos de guardado. El cartel cambia en cada mensaje y llenaría el historial de ruido y de conflictos en SACO.

## Prueba a tamaño real (sin límite simulado)

Sesión de varios turnos leyendo lotes de ~11k tokens hasta pasar el 70 % de 262 144.

- **Sin `limit.context` en la configuración:** OpenCode asume 200 000 tokens y **compactó en silencio** al llegar a unos 167k (≈64 % del contexto real), antes del relevo. Después de compactar, Qwen **se inventó** una línea mal formada en un lote que estaba perfecto.
- **Con `limit.context: 262144` y `compaction.buffer: "25%"`:** sin compactación; contexto por turno 33k → 55k → 78k → 100k → 123k → 145k → 167k → **190k (72 %) → relevo**. Nota de relevo correcta y completa, punto de guardado y frase para el usuario. **El servidor del CSIC aguantó 190k tokens sin error.**
- Incluso así, con la memoria al ~70 %, Qwen volvió a **inventarse una anomalía** en otro lote correcto. Confirma que el umbral del 70 % no es conservador de más, y que los puntos de control deben comprobarse con scripts, no con la lectura del modelo.
- **Ajuste aplicado en este Mac** (15/12/2026): `limit` en los dos modelos Qwen3.8 Flash Next y `compaction.buffer: "25%"` en `~/.config/opencode/opencode.jsonc` (copia de seguridad `opencode.jsonc.bak-20261215-110805`). El instalador debe incluir lo mismo.

## Pendiente

1. ~~**Cartel en la app de escritorio.**~~ ✅ Comprobado en OpenCode Desktop (15/12/2026): el agente se detiene, avisa y pregunta antes de tocar nada. (En modo `run`, no interactivo, sigue adelante porque no puede preguntar.)
2. **Aviso al ordenador que ya está trabajando.** Si un modo desatendido sigue en marcha en la oficina y alguien abre el proyecto en casa, se avisa en casa, pero no en la oficina. Valorar un mensaje sintético también ahí.
3. ~~**Prueba a tamaño real**~~ ✅ (ver arriba).
4. **Windows**: probar el plugin y las rutas en un PC del IESA.
5. Las API `experimental.idle` y `session.synthetic` son experimentales: fijar la versión de OpenCode en el instalador y volver a probar al actualizar.

## Detector de bucles (15/12/2026, tarde)

**Problema observado.** Probando la skill entera, Qwen3.8 Flash Next entró dos veces en un bucle durante la retro: 488 comandos «corrigiendo» la primera línea de un script que ya estaba bien, y 227 ediciones «corrigiendo» la palabra «oleada», que también estaba bien. El desencadenante en los dos casos: creer que hay una errata en un texto correcto (otra forma del becario que se inventa anomalías). Sin nada que lo corte, el bucle no termina o consume la mitad del contexto.

**Solución, en dos escalones** (hook `ctx.tool.hook("execute.after")`, que recibe `tool`, `input`, `sessionID`, `status` y `result`, y deja modificar el resultado que lee el modelo):

| Escalón | Cuándo | Qué hace | Resultado en pruebas |
|---|---|---|---|
| Aviso | 5 acciones seguidas con la misma entrada o el mismo resultado | Añade un aviso al resultado de la herramienta | A veces obedece (paró a la 5.ª), a veces lo ignora (siguió 220 veces más) |
| Corte | 12 seguidas | `ctx.session.interrupt` + mensaje sintético: parar, apuntarlo en `_agente/dudas.md`, decírselo al usuario y seguir con el siguiente paso | ✅ Corta, obedece el mensaje, apunta la duda y sigue |

Ajustes: `POQUITO_REPETICIONES` (5) y `POQUITO_CORTE` (12).

**En subagentes no se interrumpe.** Al interrumpir a un subagente, el orquestador lo recibe como `cancelled` y lanza otro igual; mientras tanto el original se reanuda con el mensaje: dos subagentes haciendo lo mismo (en el trabajo desatendido, dos escribiendo el mismo archivo). Por eso, en las sesiones hijas, el corte **bloquea sus herramientas** (`ctx.tool.hook("execute.before")` lanza un error con el aviso) hasta que devuelven su resultado. Probado: un solo intento bloqueado, el subagente devuelve «6 de 30» con la explicación y el orquestador no lanza duplicados. El bloqueo se levanta si le llega un mensaje nuevo.

**Pendiente:** probar el detector en la app de escritorio.

## Relevo dentro de la skill (15/12/2026, tarde)

Con `POQUITO_UMBRAL=0.05` en un proyecto terminado y un encargo nuevo:
- Al quedar inactiva, el plugin pidió el relevo; Qwen siguió `fases/relevo.md`: punto de guardado, nota completa (fase, hecho, pendiente, en el aire, siguiente paso, sin copiar lo que ya está en otros archivos) y la frase para el usuario, sin hablar de porcentajes. ✅
- En una conversación nueva, con la frase pegada, retomó en 5 acciones justo en la pregunta pendiente («¿Damos por bueno este resultado?»). ✅
- Mientras quedaba un subagente en vuelo, el plugin no pidió el relevo (registro: «inactiva, pero quedan tareas en segundo plano»). ✅
- Detalle corregido: la nota se llamó `…_tarde.md` en vez de llevar la hora.

## Repetición con OpenCode 2.5.1 (15/12/2026)

Con la app actualizada a 2.5.1 (`cli/2.5.1-arm64/opencode-cli`), las mismas pruebas:

| Prueba | Resultado |
|---|---|
| Plugin cargado, todos los ganchos disponibles (ningún «gancho no disponible» en el registro) | ✅ |
| Relevo al pasar el umbral: nota con fecha y hora (`2026-12-15_1310.md`), punto de guardado y frase | ✅ |
| Bucle en el orquestador: interrupción a las 6 + mensaje; apunta en `dudas.md` y sigue | ✅ |
| Bucle en un subagente: herramientas bloqueadas, devuelve su resultado, sin duplicados | ✅ |
| Skill, primer arranque: estructura, copia de skill y plugin, git y punto de guardado | ✅ |
| `@ayuda` (con `--agent ayuda`): diagnóstico correcto de un proyecto sano (solo falta la skill global, remite al instalador) | ✅ |

## Tiempo máximo por subagente (15/12/2026, OpenCode 2.5.1)

**Problema observado.** Preparando la carpeta de la demo del relevo, el subagente que investiga el tema en la exploración estuvo **26 minutos y 337 acciones** sin volver. El buscador de OpenCode le daba error (HTTP 403 del proveedor) y Qwen se puso a buscar «a mano», descargando páginas con comandos. Ninguna acción se repetía, así que el detector de bucles no lo veía.

**Arreglo.**
- Plugin: si un subagente lleva más de `POQUITO_TIEMPO_SUBAGENTE` minutos (15 por defecto) desde su primera herramienta, se bloquean sus herramientas con el mismo mecanismo que en los bucles, y devuelve lo que tenga. El orquestador no tiene límite de tiempo.
- `fases/exploracion.md`: la investigación tiene unos 10 minutos; si el buscador falla, no se busca por otros caminos y se sigue sin ella.

**Prueba.** `POQUITO_TIEMPO_SUBAGENTE=1` y un subagente con 20 comandos de 10 segundos: lo bloqueó a los 70 segundos, tras 6 comandos. Devolvió su resultado una vez («se agotó el presupuesto de tiempo; quedan 14») y el orquestador no lanzó otro. ✅

## Colchón de compactación al 7 % (15/12/2026)

Con `compaction.buffer: "25%"` la compactación automática salta al 75 %. En la práctica, un solo turno (por ejemplo, leer un archivo largo) lleva el contexto de menos del 70 % a más del 75 %: el plugin no llega a pedir el relevo antes de que OpenCode compacte. Ahora es `"7%"` (compacta al 93 %), y queda margen entre el aviso de relevo del 70 % y la compactación, que sigue como red de seguridad.
