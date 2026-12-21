# AI4Research

Kit para trabajar con un **agente de IA** en tu ordenador usando el **servicio de LLMs del CSIC** y [OpenCode](https://opencode.ai). Está pensado para personal de investigación y de gestión que no es técnico: no hace falta saber programar.

Incluye:

- **`@poquito-a-poco`**: una skill que convierte un encargo («codifica estas respuestas abiertas», «resume estos informes») en trabajo ordenado. Tú decides en una entrevista breve, el agente trabaja solo y comprueba lo que hace, y al final lo revisáis juntos.
- **`@ayuda`**: un agente que explica cómo se usa todo, revisa si algo falla en tu proyecto y lo arregla, siempre pidiéndote permiso antes.
- **Instaladores** para Windows y Mac que lo dejan todo listo con un doble clic.

> No es un servicio oficial del CSIC. Es un proyecto personal, de código abierto, hecho en el IESA-CSIC.

## Antes de empezar: tu clave

Necesitas una clave personal del servicio de LLMs del CSIC. Pídela en [console.llm.iiia.es](https://console.llm.iiia.es); suele llegar en menos de un día. La clave solo se ve una vez: cópiala y guárdala como una contraseña.

## Instalación

1. Entra en la [última versión publicada](https://github.com/hey-adri/AI4Research/releases/latest) y descarga el instalador de tu sistema:
   - **Windows**: `instalar-windows.bat`
   - **Mac**: `instalar-mac.zip`. Ábrelo con doble clic: aparece `instalar-mac.command`.
2. Abre el instalador con doble clic y sigue las instrucciones. Te pedirá la clave, salvo que ya la tengas configurada y funcione.
   - Si Windows avisa de que «protegió su PC»: **Más información → Ejecutar de todas formas**.
   - Si el Mac dice que no puede verificarlo: ciérralo, ve a **Ajustes del Sistema → Privacidad y seguridad**, baja hasta «Seguridad» y pulsa **Abrir igualmente**. O pega esto en la app Terminal:
     ```bash
     bash <(curl -fsSL https://github.com/hey-adri/AI4Research/releases/latest/download/instalar-mac.command)
     ```

El instalador pone OpenCode (la última versión), git (para los puntos de guardado), tu clave, las skills y los agentes. Si ya tienes una clave del CSIC configurada y funciona, no toca tu configuración; si la cambia, guarda antes una copia. Si algo falla, se para y deja un registro en tu carpeta de usuario: `poquito-a-poco-instalacion.log`.

## Uso

1. Abre OpenCode y abre una carpeta de trabajo.
2. Escribe `@poquito-a-poco`, elígelo en el menú y pulsa Enter. La primera vez prepara la carpeta:
   ```
   MiProyecto/
   ├── datos_originales/   ← tus datos; nunca se modifican
   ├── trabajo/            ← el resultado en curso
   ├── entregables/        ← las versiones que apruebas (v01, v02…) con su metodología
   └── _agente/            ← la memoria del trabajo
   ```
3. Mete tus datos en `datos_originales/` y vuelve a escribir `@poquito-a-poco`.
4. El agente mira los datos, te hace una entrevista (una pregunta cada vez, con su recomendación), propone un plan y trabaja solo. Cuando termina verás **HE TERMINADO. Revisemos.**
5. Revisáis juntos: cifras, dudas y una muestra al azar que miras tú. Lo que apruebes se guarda en `entregables/`.

Si en algún momento te pide abrir una conversación nueva y pegar un texto, hazlo tal cual: es el **relevo**, para que no pierda detalle en trabajos largos. Para seguir otro día, o en otro ordenador, abre la misma carpeta y escribe `@poquito-a-poco`.

¿Dudas o algo raro? Escribe `@ayuda`.

## Para practicar

Descarga la [carpeta de prácticas](https://github.com/hey-adri/AI4Research/releases/latest/download/practicas.zip) (datos inventados). Dentro, `LEEME.txt` trae cinco ejercicios, de mirar sin tocar a un trabajo completo con `@poquito-a-poco`.

## Actualizar

Vuelve a pasar el instalador. Cada proyecto lleva su propia copia de la skill; la próxima vez que escribas `@poquito-a-poco` en un proyecto, la pone al día y te pide escribir `/reload`. Solo actualiza hacia versiones más nuevas: si abres el proyecto en otro ordenador sin actualizar, no lo estropea, solo te avisa. (Los proyectos creados antes de la versión 0.1.3 no saben actualizarse solos: escribe `@ayuda` en ellos.)

## Privacidad

Lo que escribes y lo que el agente lee de tus archivos se envía al servicio de LLMs del CSIC, no a un proveedor comercial. Cuando el agente busca en internet para entender un tema, sí sale fuera: por eso la skill solo busca palabras del tema, nunca contenido de tus datos.

Si el encargo se beneficia de **datos públicos españoles** (INE, Eurostat, BOE, Congreso, presupuestos, ayuntamientos, precio del alquiler…), `@poquito-a-poco` añade al proyecto la fuente que haga falta, te avisa y te pide escribir `/reload`. Vienen de [reforma-digital.es](https://reforma-digital.es/developers/mcp), un proyecto independiente y experimental, no oficial: en las consultas van solo palabras del tema y en los resultados se cita la fuente original.

## Lo que conviene saber

- El modelo puede equivocarse, y a veces con mucha seguridad. Por eso la skill comprueba con scripts todo lo que se puede contar, y el informe final separa lo **verificado** de lo **NO verificado**.
- `datos_originales/` no se modifica nunca. Cada paso aceptado queda en un punto de guardado (git) y se puede volver atrás.
- Si la carpeta está en SACO (Nextcloud), no trabajes en ella desde dos ordenadores a la vez. El cartel de «en uso» te avisa.

## Contenido del repositorio

| Carpeta | Qué hay |
|---|---|
| `skills/poquito-a-poco/` | La skill: `SKILL.md`, una guía por fase, plantillas, scripts de comprobación y el plugin de OpenCode (relevo, cartel de «en uso», detector de bucles). |
| `agentes/ayuda.md` | El agente `@ayuda`. |
| `instalador/` | Instaladores y plantilla de configuración de OpenCode. |
| `practicas/` | Carpeta de prácticas con datos inventados y sus ejercicios (`LEEME.txt`). Se publica como `practicas.zip`. |
| `docs/` | Notas de las pruebas del plugin. |

Para añadir una skill nueva, crea su carpeta en `skills/`; para un agente, su archivo en `agentes/`. Los instaladores instalan todo lo que haya.

Para publicar una versión: cambia el número en `skills/*/VERSION` y luego `git tag vX.Y.Z && git push --tags`. Si el número no coincide con la etiqueta, la publicación se para. Un flujo de GitHub Actions crea la release con `AI4Research.zip` y los dos instaladores.

## Créditos

Algunas ideas de `poquito-a-poco` se adaptaron al español a partir de skills de **Matt Pocock** (licencia MIT): `grilling` (la entrevista), `domain-modeling` (el glosario), `research` (la investigación del tema) y `handoff` (la nota de relevo). Gracias.

## Licencia

[MIT](LICENSE).
