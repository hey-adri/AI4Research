// poquito-a-poco — plugin para OpenCode (API de plugins V2, probado con 2.4.2 y 2.5.1)
//
// Hace cuatro cosas, y solo en carpetas de proyecto que tengan `_agente/`:
//   1. Aviso de contexto: antes de cada llamada al modelo calcula cuánto contexto
//      lleva la sesión (misma fórmula que el indicador de la app: tokens de la
//      última respuesta / límite de contexto del modelo). Al pasar el umbral
//      (70 % por defecto) añade una instrucción al orquestador para que haga relevo.
//      En las sesiones de subagentes no avisa: ellos terminan su tarea y aterrizan.
//   2. Cartel de «en uso»: renueva `_agente/EN_USO.txt` en cada llamada. Si al
//      arrancar encuentra un cartel reciente de OTRO ordenador, avisa al agente
//      para que se lo diga al usuario antes de tocar nada. Avisa, no bloquea.
//   3. Detector de bucles: si el agente encadena acciones iguales (o con el mismo
//      resultado), primero le avisa dentro del resultado de la herramienta; si sigue,
//      interrumpe al orquestador y le manda un mensaje, o bloquea las herramientas del
//      subagente para que termine y devuelva su resultado.
//   4. Tiempo máximo por subagente: si un subagente lleva más de 15 minutos con su
//      tarea, bloquea sus herramientas para que devuelva lo que tenga. (En pruebas, un
//      subagente de investigación al que le fallaba el buscador pasó 26 minutos y 337
//      acciones distintas intentando buscar por otros caminos; el detector de bucles
//      no lo ve porque ninguna acción se repite.)
//
// Ajustes (variables de entorno, útiles para probar):
//   POQUITO_UMBRAL       fracción de contexto que dispara el relevo (0.70)
//   POQUITO_LIMITE       tamaño de contexto si el modelo no lo declara (262144)
//   POQUITO_CADUCIDAD    minutos sin actividad tras los que el cartel caduca (30)
//   POQUITO_REPETICIONES acciones iguales seguidas tras las que se avisa (5)
//   POQUITO_CORTE        acciones iguales seguidas tras las que se interrumpe (12)
//   POQUITO_TIEMPO_SUBAGENTE minutos máximos de trabajo de un subagente (15)
//   POQUITO_LOG=1        escribe un registro en `_agente/plugin.log`

import fs from "node:fs/promises"
import os from "node:os"
import path from "node:path"

const UMBRAL = Number(process.env.POQUITO_UMBRAL ?? 0.7)
const LIMITE_POR_DEFECTO = Number(process.env.POQUITO_LIMITE ?? 262144)
const CADUCIDAD_MS = Number(process.env.POQUITO_CADUCIDAD ?? 30) * 60 * 1000
const LOG = process.env.POQUITO_LOG === "1"
const REPETICIONES = Number(process.env.POQUITO_REPETICIONES ?? 5)
const CORTE = Number(process.env.POQUITO_CORTE ?? 12)
const TIEMPO_SUBAGENTE_MS = Number(process.env.POQUITO_TIEMPO_SUBAGENTE ?? 15) * 60 * 1000

const EQUIPO = os.hostname()
const PERSONA = (() => {
  try {
    return os.userInfo().username
  } catch {
    return "desconocido"
  }
})()

const totalTokens = (t) =>
  (t?.input ?? 0) + (t?.output ?? 0) + (t?.reasoning ?? 0) + (t?.cache?.read ?? 0) + (t?.cache?.write ?? 0)

export default {
  id: "poquito-a-poco",
  async setup(ctx) {
    const raiz = ctx.location?.directory ?? process.cwd()
    const carpetaAgente = path.join(raiz, "_agente")
    const archivoCartel = path.join(carpetaAgente, "EN_USO.txt")
    const archivoLog = path.join(carpetaAgente, "plugin.log")

    const log = async (...partes) => {
      if (!LOG) return
      const linea = `${new Date().toISOString()} ${partes.map((p) => (typeof p === "string" ? p : JSON.stringify(p))).join(" ")}\n`
      await fs.appendFile(archivoLog, linea).catch(() => {})
    }

    // Las API de plugins de OpenCode cambian entre versiones (algunas son experimentales).
    // Si falta un gancho, se salta esa parte y el resto sigue funcionando.
    const engancha = async (objeto, nombre, funcion) => {
      try {
        await objeto.hook(nombre, funcion)
      } catch (e) {
        await log(`gancho «${nombre}» no disponible en esta versión de OpenCode`, String(e))
      }
    }

    const esProyecto = () =>
      fs
        .stat(carpetaAgente)
        .then((s) => s.isDirectory())
        .catch(() => false)

    // Sesiones que ya han recibido el aviso de otro ordenador (solo se avisa una vez).
    const avisadasCartel = new Set()
    // Caché de si una sesión es raíz (orquestador) o hija (subagente).
    const esRaiz = new Map()

    const sesionEsRaiz = async (sessionID) => {
      if (esRaiz.has(sessionID)) return esRaiz.get(sessionID)
      let raizSesion = true
      try {
        const s = await ctx.session.get({ sessionID })
        const info = s?.data ?? s
        raizSesion = !info?.parentID
      } catch (e) {
        await log("session.get falló", String(e))
      }
      esRaiz.set(sessionID, raizSesion)
      return raizSesion
    }

    const limiteContexto = async (model) => {
      try {
        const m = await ctx.model.get?.(model)
        const info = m?.data ?? m
        if (info?.limit?.context) return info.limit.context
      } catch (e) {
        await log("model.get falló", String(e))
      }
      return LIMITE_POR_DEFECTO
    }

    const usoContexto = async (sessionID, model) => {
      try {
        const r = await ctx.session.context({ sessionID })
        const mensajes = r?.data ?? r ?? []
        for (let i = mensajes.length - 1; i >= 0; i--) {
          const m = mensajes[i]
          if (m?.type === "assistant" && m.tokens) {
            const total = totalTokens(m.tokens)
            const limite = await limiteContexto(model)
            return { total, limite, fraccion: total / limite }
          }
        }
      } catch (e) {
        await log("session.context falló", String(e))
      }
      return null
    }

    // Lee el cartel; devuelve un aviso si otro ordenador lo ha usado hace poco.
    // Después lo renueva con este ordenador.
    const gestionarCartel = async (sessionID) => {
      let aviso = null
      try {
        const texto = await fs.readFile(archivoCartel, "utf8")
        const equipo = /^equipo: (.*)$/m.exec(texto)?.[1]
        const persona = /^persona: (.*)$/m.exec(texto)?.[1]
        const ultima = Date.parse(/^ultima_actividad: (.*)$/m.exec(texto)?.[1] ?? "")
        const reciente = Number.isFinite(ultima) && Date.now() - ultima < CADUCIDAD_MS
        if (equipo && equipo !== EQUIPO && reciente && !avisadasCartel.has(sessionID)) {
          avisadasCartel.add(sessionID)
          const minutos = Math.round((Date.now() - ultima) / 60000)
          aviso =
            `AVISO DE POQUITO-A-POCO (proyecto en uso en otro ordenador): ` +
            `este proyecto ha tenido actividad hace ${minutos} min en el ordenador «${equipo}» (usuario ${persona}). ` +
            `Si se trabaja en dos ordenadores a la vez, SACO puede estropear los archivos. ` +
            `Antes de modificar NADA y antes de hacer lo que pide el mensaje, díselo al usuario con palabras sencillas y pregúntale si ya cerró el trabajo en ese ordenador. ` +
            `No hagas nada más en esta respuesta: espera a que te conteste.`
        }
      } catch {
        // No hay cartel todavía.
      }
      await renovarCartel()
      return aviso
    }

    const renovarCartel = async () => {
      const contenido =
        `Proyecto en uso. Archivo automático de poquito-a-poco: no lo borres ni lo edites.\n` +
        `equipo: ${EQUIPO}\n` +
        `persona: ${PERSONA}\n` +
        `ultima_actividad: ${new Date().toISOString()}\n`
      await fs.writeFile(archivoCartel, contenido).catch((e) => log("no se pudo escribir el cartel", String(e)))
    }

    // Último modelo usado por cada sesión (el hook de inactividad no lo trae).
    const ultimoModelo = new Map()
    // Sesiones a las que ya se ha pedido el relevo (se pide una sola vez).
    const relevoPedido = new Set()

    const TEXTO_RELEVO =
      `[Mensaje automático de poquito-a-poco] Has acumulado mucho trabajo en esta conversación y a partir de aquí ` +
      `rendirías peor. Haz ahora el relevo, sin empezar nada nuevo, siguiendo fases/relevo.md de la skill poquito-a-poco. ` +
      `Si no puedes leerlo: 1) crea un punto de guardado; ` +
      `2) escribe la nota de relevo en _agente/relevos/AAAA-MM-DD_HHMM.md (fase actual, hecho, pendiente, en el aire, siguiente paso); ` +
      `3) dile al usuario, sin mencionar porcentajes ni tokens: «Llevo mucho trabajo acumulado; para no perder detalle, seguimos en una conversación nueva. ` +
      `Abre una conversación nueva y pega este texto:» seguido de la línea «Sigue con poquito a poco desde la nota _agente/relevos/<nombre de la nota>».`

    // 0) Al llegar un mensaje del usuario: si otro ordenador está trabajando en el proyecto,
    //    el aviso va DELANTE del mensaje (un modelo pequeño ignora las instrucciones de
    //    sistema que interrumpen su tarea, pero obedece lo que llega en el mensaje).
    await engancha(ctx.session, "prompt", async (p) => {
      if (!(await esProyecto())) return
      bloqueadas.delete(p.sessionID)
      inicioSubagente.delete(p.sessionID)
      const aviso = await gestionarCartel(p.sessionID)
      if (!aviso) return
      p.prompt.text = `${aviso}\n\n--- Mensaje del usuario ---\n${p.prompt.text}`
      await log("aviso de cartel añadido al mensaje", { sessionID: p.sessionID })
    })

    // 1) Antes de cada llamada al modelo: cartel de «en uso» y aviso suave de contexto.
    await engancha(ctx.session, "context", async (c) => {
      if (!(await esProyecto())) return

      await renovarCartel()

      if (!(await sesionEsRaiz(c.sessionID))) return // los subagentes no hacen relevo
      ultimoModelo.set(c.sessionID, c.model)

      const uso = await usoContexto(c.sessionID, c.model)
      await log("contexto", { sessionID: c.sessionID, uso })
      if (!uso || uso.fraccion < UMBRAL) return

      // Aviso suave: que no lance tandas nuevas. El relevo firme llega al quedar inactiva.
      c.system.unshift({
        type: "text",
        text:
          `AVISO DE POQUITO-A-POCO: tu memoria de trabajo está casi llena. No lances tandas ni tareas nuevas: ` +
          `termina lo que esté en curso y espera a que vuelvan los subagentes. En cuanto acabes, se te pedirá el relevo.`,
      })
    })

    // 2) Justo antes de quedar inactiva: si ya no queda ningún subagente trabajando y se ha
    //    pasado el umbral, se envía la petición de relevo como mensaje (los modelos pequeños
    //    obedecen un mensaje mucho mejor que una instrucción de sistema).
    await engancha(ctx.session, "experimental.idle", async (e) => {
      if (!(await esProyecto())) return
      if (!(await sesionEsRaiz(e.sessionID))) return
      if (relevoPedido.has(e.sessionID)) return
      if (e.background?.length) {
        await log("inactiva, pero quedan tareas en segundo plano", { n: e.background.length })
        return // al aterrizar el último subagente este hook vuelve a saltar
      }
      const uso = await usoContexto(e.sessionID, ultimoModelo.get(e.sessionID))
      await log("inactiva", { sessionID: e.sessionID, uso })
      if (!uso || uso.fraccion < UMBRAL) return
      relevoPedido.add(e.sessionID)
      try {
        await ctx.session.synthetic({
          sessionID: e.sessionID,
          text: TEXTO_RELEVO,
          description: "poquito-a-poco: relevo",
        })
        await log("relevo pedido", { sessionID: e.sessionID })
      } catch (err) {
        relevoPedido.delete(e.sessionID)
        await log("no se pudo pedir el relevo", String(err))
      }
    })

    // 3) Detector de bucles: los modelos pequeños a veces repiten la misma acción sin fin
    //    (visto en pruebas: 488 comandos seguidos reescribiendo la misma línea). Si una
    //    sesión encadena REPETICIONES llamadas iguales (misma herramienta y misma entrada,
    //    o mismo resultado), el aviso se añade al resultado de la herramienta, que el
    //    modelo sí lee como parte de su tarea.
    const rastro = new Map() // sessionID -> { firma, salida, veces }
    const textoResultado = (r) => {
      if (!r) return ""
      if (typeof r.output === "string") return r.output
      if (Array.isArray(r.content)) return r.content.map((c) => (typeof c?.text === "string" ? c.text : "")).join("\n")
      return typeof r.content === "string" ? r.content : ""
    }
    const anadirAviso = (r, aviso) => {
      if (Array.isArray(r.content)) r.content = [...r.content, { type: "text", text: aviso }]
      else if (typeof r.content === "string") r.content = `${r.content}\n\n${aviso}`
      if (typeof r.output === "string") r.output = `${r.output}\n\n${aviso}`
    }

    // Subagentes bloqueados (por bucle o por tiempo): cada herramienta que intenten falla
    // con un aviso. Se desbloquean si les llega un mensaje nuevo (el orquestador les pide algo más).
    const MOTIVOS = {
      bucle: `estabas en un bucle, repitiendo la misma acción`,
      tiempo: `se te acabó el tiempo: llevas más de ${Math.round(TIEMPO_SUBAGENTE_MS / 60000)} minutos con esta tarea`,
    }
    const bloqueadas = new Map() // sessionID → motivo
    const inicioSubagente = new Map() // sessionID → momento de su primera herramienta
    await engancha(ctx.tool, "execute.before", async (t) => {
      if (!bloqueadas.has(t.sessionID)) {
        if (!(await esProyecto()) || (await sesionEsRaiz(t.sessionID))) return
        const inicio = inicioSubagente.get(t.sessionID) ?? Date.now()
        inicioSubagente.set(t.sessionID, inicio)
        if (Date.now() - inicio <= TIEMPO_SUBAGENTE_MS) return
        bloqueadas.set(t.sessionID, "tiempo")
        await log("subagente sin tiempo: herramientas bloqueadas", { sessionID: t.sessionID })
      }
      await log("herramienta bloqueada", { sessionID: t.sessionID, tool: t.tool, motivo: bloqueadas.get(t.sessionID) })
      throw new Error(
        `[poquito-a-poco] Herramienta bloqueada: ${MOTIVOS[bloqueadas.get(t.sessionID)]}. ` +
          `No uses más herramientas. Termina ya y devuelve tu resultado al orquestador: qué hiciste, ` +
          `qué quedó sin hacer y en qué te atascaste.`,
      )
    })

    await engancha(ctx.tool, "execute.after", async (t) => {
      if (!(await esProyecto())) return
      const firma = `${t.tool}|${JSON.stringify(t.input ?? null)}`
      const salida = t.status === "completed" ? `${t.tool}|${textoResultado(t.result).slice(0, 2000)}` : null
      const previo = rastro.get(t.sessionID)
      const repite = previo && (previo.firma === firma || (salida !== null && previo.salida === salida))
      const veces = repite ? previo.veces + 1 : 1
      rastro.set(t.sessionID, { firma, salida, veces })

      if (veces >= CORTE) {
        // Los avisos dentro del resultado no bastan (en pruebas, Qwen siguió 200 veces más).
        rastro.delete(t.sessionID)
        const sessionID = t.sessionID
        if (!(await sesionEsRaiz(sessionID))) {
          // Subagente: interrumpirlo hace que el orquestador lo vea «cancelado» y lance otro
          // igual (visto en pruebas). En su lugar se bloquean sus herramientas hasta que
          // devuelva su resultado: termina de forma normal.
          bloqueadas.set(sessionID, "bucle")
          await log("bucle en subagente: herramientas bloqueadas", { sessionID, veces })
          return
        }
        // Orquestador: se corta la sesión y se le habla con un mensaje. Fuera del hook,
        // para no interrumpir la herramienta desde dentro de sí misma.
        setTimeout(async () => {
          try {
            await ctx.session.interrupt({ sessionID })
            await ctx.session.synthetic({
              sessionID,
              text:
                `[Mensaje automático de poquito-a-poco] Te he detenido: llevabas ${veces} acciones seguidas iguales ` +
                `o con el mismo resultado. Lo que intentabas o ya está hecho o no se puede hacer así: no lo repitas. ` +
                `Apunta en _agente/dudas.md, en una línea, en qué te atascaste; díselo al usuario en una frase ` +
                `y sigue con el siguiente paso de la fase en la que estás.`,
              description: "poquito-a-poco: bucle",
            })
            await log("bucle cortado", { sessionID, veces })
          } catch (err) {
            await log("no se pudo cortar el bucle", String(err))
          }
        }, 0)
        return
      }

      if (veces < REPETICIONES || t.status !== "completed" || !t.result) return
      anadirAviso(
        t.result,
        `[Mensaje automático de poquito-a-poco] Llevas ${veces} acciones seguidas iguales o con el mismo resultado: ` +
          `estás en un bucle y repetir no va a cambiar nada. Para ahora. Lo que intentabas o ya está hecho o no se ` +
          `puede hacer así. No vuelvas a intentarlo: cuéntale al usuario en una frase en qué te has atascado y ` +
          `sigue con el siguiente paso de la fase en la que estás.`,
      )
      await log("bucle detectado", { sessionID: t.sessionID, tool: t.tool, veces })
    })

    await log("plugin cargado", { raiz, equipo: EQUIPO, umbral: UMBRAL })
  },
}
