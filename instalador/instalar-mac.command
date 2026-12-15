#!/bin/bash
# Instalador de la IA del CSIC + poquito-a-poco para Mac.
# Se descarga dentro de instalar-mac.zip: doble clic en el zip y luego en este archivo.
# Si el Mac no lo deja abrir: Ajustes del Sistema → Privacidad y seguridad →
# «Abrir igualmente». O bien, pega esto en la app Terminal:
#   bash <(curl -fsSL https://github.com/hey-adri/AI4Research/releases/latest/download/instalar-mac.command)
#
# Qué hace, en orden:
#   1. Instala OpenCode (la última versión oficial), si no está.
#   2. Instala git (el programa de los puntos de guardado), si no está.
#   3. Te pide tu clave del CSIC y la deja en la configuración de OpenCode.
#   4. Instala las skills (poquito-a-poco…) y los agentes (@ayuda…) del kit.
# Deja un registro en ~/poquito-a-poco-instalacion.log por si hay que pedir ayuda.
#
# Variables para probar (no hacen falta para instalar):
#   POQUITO_ZIP=/ruta/poquito-a-poco.zip   usa ese paquete en vez de descargarlo
#   POQUITO_SIN_APP=1                      no instala OpenCode
#   POQUITO_SIN_GIT=1                      no comprueba git
#   POQUITO_CLAVE=...                      no pregunta la clave

REPO="hey-adri/AI4Research"
PAQUETE_URL="https://github.com/$REPO/releases/latest/download/AI4Research.zip"
OPENCODE_URL_BASE="https://opencode.ai/update/api/latest/desktop/opencode"
SERVICIO_URL="https://llm.iiia.es/v1"
CONTACTO="CientIA (cientia@csic.es)"

CONFIG_DIR="$HOME/.config/opencode"
LOG="$HOME/poquito-a-poco-instalacion.log"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

exec > >(tee -a "$LOG") 2>&1
echo
echo "=== Instalación $(date '+%Y-%m-%d %H:%M') ==="

titulo() { echo; echo "──────────────────────────────────────────────"; echo "  $1"; echo "──────────────────────────────────────────────"; }
ok()     { echo "  ✔ $1"; }
fallo()  {
  echo
  echo "  ✘ $1"
  echo
  echo "  La instalación se ha parado. No se ha perdido nada."
  echo "  Si no sabes cómo seguir, escribe a $CONTACTO"
  echo "  y adjunta el archivo poquito-a-poco-instalacion.log de tu carpeta de usuario."
  echo
  read -r -p "  Pulsa Enter para cerrar." _
  exit 1
}

clear
cat <<'EOF'

  Instalador de la IA del CSIC + poquito-a-poco
  ─────────────────────────────────────────────
  Va a instalar OpenCode, git, tu clave del CSIC, poquito-a-poco y @ayuda.
  Tarda unos minutos. Ten a mano tu clave del CSIC.

EOF
read -r -p "  Pulsa Enter para empezar (o cierra la ventana para cancelar). " _

# ── 1. OpenCode ────────────────────────────────────────────────────────────
titulo "1 de 4 · OpenCode"
if [ -n "$POQUITO_SIN_APP" ]; then
  ok "Saltado (modo de prueba)."
elif [ -d "/Applications/OpenCode.app" ] || [ -d "$HOME/Applications/OpenCode.app" ]; then
  ok "OpenCode ya está instalado."
else
  case "$(uname -m)" in
    arm64) DMG="opencode-desktop-mac-arm64.dmg" ;;
    *)     DMG="opencode-desktop-mac-x64.dmg" ;;
  esac
  echo "  Descargando OpenCode (unos 350 MB)…"
  curl -fL --progress-bar "$OPENCODE_URL_BASE/$DMG" -o "$TMP/opencode.dmg" \
    || fallo "No se pudo descargar OpenCode. Comprueba la conexión a internet."
  echo "  Instalando…"
  VOL="$(hdiutil attach -nobrowse -readonly "$TMP/opencode.dmg" | awk -F'\t' '/\/Volumes\//{print $NF; exit}')"
  [ -d "$VOL/OpenCode.app" ] || fallo "El archivo descargado de OpenCode no es el esperado."
  DESTINO="/Applications"
  [ -w "$DESTINO" ] || { DESTINO="$HOME/Applications"; mkdir -p "$DESTINO"; }
  cp -R "$VOL/OpenCode.app" "$DESTINO/" || { hdiutil detach "$VOL" -quiet; fallo "No se pudo copiar OpenCode a $DESTINO."; }
  hdiutil detach "$VOL" -quiet
  ok "OpenCode instalado en $DESTINO."
fi

# ── 2. git ─────────────────────────────────────────────────────────────────
titulo "2 de 4 · git (puntos de guardado)"
if [ -n "$POQUITO_SIN_GIT" ]; then
  ok "Saltado (modo de prueba)."
elif xcode-select -p >/dev/null 2>&1; then
  ok "git ya está instalado."
else
  cat <<'EOF'
  Ahora aparecerá una ventana de Apple que pregunta si quieres instalar
  las «herramientas de línea de comandos». Pulsa «Instalar» y acepta.
  Tarda unos minutos. Esta ventana esperará a que termine.

  Si el Mac pide una contraseña de administrador y no la tienes,
  cierra esto y pide a informática que instale git.
EOF
  xcode-select --install >/dev/null 2>&1
  for _ in $(seq 1 180); do           # espera hasta 30 minutos
    xcode-select -p >/dev/null 2>&1 && break
    sleep 10
  done
  xcode-select -p >/dev/null 2>&1 || fallo "git no se ha instalado. Si fue por falta de permisos de administrador, pídelo a informática."
  ok "git instalado."
fi

# ── 3. Clave del CSIC ──────────────────────────────────────────────────────
titulo "3 de 4 · Tu clave del CSIC"
echo "  Descargando el kit AI4Research…"
if [ -n "$POQUITO_ZIP" ]; then
  cp "$POQUITO_ZIP" "$TMP/paquete.zip" || fallo "No encuentro el paquete $POQUITO_ZIP."
else
  curl -fsSL "$PAQUETE_URL" -o "$TMP/paquete.zip" || fallo "No se pudo descargar poquito-a-poco. Comprueba la conexión a internet."
fi
mkdir -p "$TMP/paquete" && unzip -q "$TMP/paquete.zip" -d "$TMP/paquete" || fallo "El paquete descargado está dañado."
SKILL_MD="$(find "$TMP/paquete" -path '*/skills/poquito-a-poco/SKILL.md' | head -1)"
[ -n "$SKILL_MD" ] || fallo "El paquete descargado no contiene la skill."
RAIZ="$(dirname "$(dirname "$(dirname "$SKILL_MD")")")"
PLANTILLA="$RAIZ/instalador/opencode.jsonc"
[ -f "$PLANTILLA" ] && [ -f "$RAIZ/agentes/ayuda.md" ] || fallo "El paquete descargado está incompleto."

# Si ya hay una configuración con una clave del CSIC que funciona, no se toca.
CONFIG_OK=""
if [ -z "$POQUITO_CLAVE" ]; then
  CLAVE_ACTUAL=""
  for f in opencode.jsonc opencode.json; do
    c="$CONFIG_DIR/$f"
    if [ -f "$c" ] && grep -q 'llm\.iiia\.es' "$c"; then
      CLAVE_ACTUAL="$(sed -nE 's/.*"apiKey"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/p' "$c" | grep -v 'PEGA-AQUI-TU-CLAVE' | head -1)"
      [ -n "$CLAVE_ACTUAL" ] && break
    fi
  done
  if [ -n "$CLAVE_ACTUAL" ]; then
    case "$CLAVE_ACTUAL" in
      "{"*) CONFIG_OK=1; ok "Ya tienes una clave configurada: no toco tu configuración." ;;
      *)
        CODIGO="$(curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $CLAVE_ACTUAL" "$SERVICIO_URL/models")"
        if [ "$CODIGO" = 401 ] || [ "$CODIGO" = 403 ]; then
          echo "  La clave que tienes guardada ya no funciona. Vamos a poner una nueva."
        else
          CONFIG_OK=1; ok "Ya tienes tu clave configurada y funciona: no toco tu configuración."
        fi ;;
    esac
  fi
  unset CLAVE_ACTUAL
fi

if [ -z "$CONFIG_OK" ]; then
if [ -n "$POQUITO_CLAVE" ]; then
  CLAVE="$POQUITO_CLAVE"
else
  echo
  echo "  Copia tu clave de console.llm.iiia.es y pégala aquí."
  echo "  (Mientras la pegas no se verá nada: es normal.)"
  for intento in 1 2 3; do
    read -r -s -p "  Clave: " CLAVE; echo
    CLAVE="$(printf '%s' "$CLAVE" | tr -d '[:space:]')"
    if [ -z "$CLAVE" ]; then echo "  No has pegado nada. Prueba otra vez."; continue; fi
    CODIGO="$(curl -s -o /dev/null -w '%{http_code}' -H "Authorization: Bearer $CLAVE" "$SERVICIO_URL/models")"
    case "$CODIGO" in
      200) ok "Clave comprobada: funciona."; break ;;
      401|403) echo "  ✘ El servicio dice que esa clave no es válida. Cópiala otra vez."; CLAVE="" ;;
      *) echo "  ⚠ No he podido comprobar la clave ahora (código $CODIGO); la guardo igualmente."; break ;;
    esac
  done
  [ -n "$CLAVE" ] || fallo "No se ha guardado ninguna clave válida."
fi

mkdir -p "$CONFIG_DIR"
SELLO="$(date +%Y%m%d-%H%M%S)"
for f in opencode.jsonc opencode.json; do
  if [ -f "$CONFIG_DIR/$f" ]; then
    mv "$CONFIG_DIR/$f" "$CONFIG_DIR/$f.antes-de-poquito-$SELLO"
    ok "Tu configuración anterior está guardada como $f.antes-de-poquito-$SELLO"
  fi
done
CLAVE="$CLAVE" awk '{ gsub(/PEGA-AQUI-TU-CLAVE/, ENVIRON["CLAVE"]); print }' "$PLANTILLA" > "$CONFIG_DIR/opencode.jsonc" \
  || fallo "No se pudo escribir la configuración."
chmod 600 "$CONFIG_DIR/opencode.jsonc"
grep -q 'PEGA-AQUI-TU-CLAVE' "$CONFIG_DIR/opencode.jsonc" && fallo "La clave no quedó guardada en la configuración."
unset CLAVE POQUITO_CLAVE
ok "Clave guardada en la configuración de OpenCode."
fi

# ── 4. poquito-a-poco y @ayuda ─────────────────────────────────────────────
titulo "4 de 4 · Skills y agentes"
mkdir -p "$CONFIG_DIR/skills" "$CONFIG_DIR/agents"
for dir in "$RAIZ"/skills/*/; do
  nombre="$(basename "$dir")"
  rm -rf "$CONFIG_DIR/skills/$nombre"
  cp -R "$dir" "$CONFIG_DIR/skills/$nombre" || fallo "No se pudo instalar la skill $nombre."
  ok "Skill @$nombre instalada."
done
for archivo in "$RAIZ"/agentes/*.md; do
  nombre="$(basename "$archivo" .md)"
  cp "$archivo" "$CONFIG_DIR/agents/$nombre.md" || fallo "No se pudo instalar el agente @$nombre."
  ok "Agente @$nombre instalado."
done

cat <<'EOF'

  ──────────────────────────────────────────────
   ¡Listo! Todo instalado.
  ──────────────────────────────────────────────
   1. Si OpenCode estaba abierto, ciérralo del todo (Cmd+Q).
   2. Abre OpenCode y abre una carpeta de trabajo.
   3. Escribe @poquito-a-poco (elígelo en el menú que aparece) y pulsa Enter.
   ¿Dudas o algo raro? Escribe @ayuda en el chat.

EOF
read -r -p "  Pulsa Enter para cerrar." _
