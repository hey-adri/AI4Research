# Fase 1 — Arranque

Se hace al empezar **cada** conversación. Las partes marcadas «solo la primera vez» se saltan si `_agente/` ya existe.

## 0. Cartel de «en uso»

Si al principio del mensaje del usuario llegó un **AVISO DE POQUITO-A-POCO** sobre otro ordenador, haz solo lo que dice el aviso y espera la respuesta antes de seguir.

## 1. git

Comprueba que git responde (`git --version`).

- Responde → sigue.
- No responde → dile al usuario: «Necesito un programa llamado git para crear puntos de guardado. ¿Lo instalo?». Con su sí: en Windows `winget install --id Git.Git -e`; en Mac `xcode-select --install` (abre una ventana: pídele que pulse «Instalar» y te avise). Si pide permisos de administrador que no tiene, para y dile que lo pida a informática.

## 2. Estructura (solo la primera vez)

Crea en la carpeta del proyecto:

```
AGENTS.md                 ← copia de plantillas/AGENTS.md
.gitignore                ← copia de plantillas/gitignore
datos_originales/
trabajo/
entregables/
_agente/
  PROGRESO.md             ← copia de plantillas/PROGRESO.md
  decisiones.md  glosario.md  dudas.md  lecciones.md   ← vacíos, con su título
  relevos/  informes/  comprobaciones/
.opencode/skills/poquito-a-poco/   ← copia de TODA la carpeta de esta skill
.opencode/plugins/poquito-a-poco.js ← copia de plugin/poquito-a-poco.js
```

Así el proyecto lleva dentro su propia skill y su plugin, y funciona igual en cualquier ordenador. Pon `Fase: 2 · Datos` en `PROGRESO.md`.

## 3. Salud de git

- Sin carpeta `.git` → `git init`, y en el propio proyecto `git config user.name "poquito-a-poco"` y `git config user.email "poquito-a-poco@localhost"`. Primer punto de guardado: `git add -A` y `git commit -m "Punto de guardado: estructura inicial"`.
- Con `.git` → ejecuta `git status` y `git log -1`. Si alguno da error, git está roto (pasa a veces con SACO). Repáralo así, sin preguntar, y luego cuéntaselo al usuario en una frase:
  1. renombra `.git` a `_agente/git-roto-AAAAMMDD-HHMM` (no lo borres);
  2. `git init`, las dos líneas de `git config` de arriba, `git add -A`, `git commit -m "Punto de guardado: rehecho tras avería"`.
  Se pierde el historial de puntos de guardado; el trabajo sigue intacto.
- Si `git status` muestra cambios sin guardar en `trabajo/`, una tanda se quedó a medias (el ordenador se apagó o se suspendió). Apúntalo para la fase 6: esa tanda se repite desde el último punto de guardado.

## 4. Copias en conflicto de SACO

Busca en todo el proyecto archivos cuyo nombre contenga `conflicted copy` o `conflicto`. Si hay alguno, enséñale la lista al usuario y pregúntale cuál vale antes de seguir. Nunca los borres tú.

## 5. Versión de la skill (no la primera vez)

Comprueba si este ordenador tiene una versión más nueva de poquito-a-poco que la del proyecto. Desde la carpeta del proyecto, ejecuta la copia **instalada** del script (con el Python que corresponda, como en las reglas generales):

```
python ~/.config/opencode/skills/poquito-a-poco/scripts/actualizar.py
```

En Windows, `~` es `%USERPROFILE%`. Según la línea que imprima:

- `AL_DIA` o `SIN_INSTALAR` → sigue sin decir nada.
- `ACTUALIZADA` → punto de guardado (`git add -A`, `git commit -m "Punto de guardado: poquito-a-poco actualizado"`) y dile al usuario: «He actualizado poquito-a-poco en este proyecto. Para que se apliquen las ayudas automáticas, cierra este proyecto en OpenCode, vuelve a abrirlo y escribe @poquito-a-poco». Espera.
- `ORDENADOR_ANTIGUO` → dile al usuario: «Este ordenador tiene una versión de poquito-a-poco más vieja que la del proyecto. Funciona igual, pero conviene volver a pasar el instalador». Sigue.

## Al terminar

- Si acabas de crear la estructura: dile al usuario «He preparado la carpeta. Para activar las ayudas automáticas, cierra este proyecto en OpenCode y vuelve a abrirlo; después mete tus datos en `datos_originales` y escribe @poquito-a-poco (elígelo en el menú que aparece al teclear @)». Espera.
- Si no: lee `_agente/PROGRESO.md` y sigue en la fase que indica.
