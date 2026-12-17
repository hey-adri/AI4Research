@echo off
rem Instalador de la IA del CSIC + poquito-a-poco para Windows.
rem Doble clic en este archivo. Si Windows avisa ("Windows protegio su PC"):
rem "Mas informacion" -> "Ejecutar de todas formas".
rem El trabajo lo hace PowerShell con el codigo que va debajo de la marca de inicio.
chcp 65001 >nul
powershell -NoProfile -ExecutionPolicy Bypass -Command "$t = Get-Content -Raw -Encoding UTF8 -LiteralPath '%~f0'; $i = $t.IndexOf('#PS' + 'INICIO'); Invoke-Expression $t.Substring($i)"
echo.
pause
exit /b

#PSINICIO
# ─────────────────────────────────────────────────────────────────────────────
# Qué hace, en orden:
#   1. Instala OpenCode (la última versión oficial), si no está.
#   2. Instala git (el programa de los puntos de guardado), si no está. Sin administrador.
#   3. Te pide tu clave del CSIC y la deja en la configuración de OpenCode.
#   4. Instala las skills (poquito-a-poco…) y los agentes (@ayuda…) del kit.
# Deja un registro en %USERPROFILE%\poquito-a-poco-instalacion.log por si hay que pedir ayuda.
#
# Variables para probar (no hacen falta para instalar):
#   POQUITO_ZIP, POQUITO_SIN_APP, POQUITO_SIN_GIT, POQUITO_CLAVE  (como en el de Mac)
# ─────────────────────────────────────────────────────────────────────────────
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'   # descargas mucho más rápidas
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$Repo        = 'hey-adri/AI4Research'
$PaqueteUrl  = "https://github.com/$Repo/releases/latest/download/AI4Research.zip"
$OpenCodeUrl = 'https://opencode.ai/update/api/latest/desktop/opencode'
$ServicioUrl = 'https://llm.iiia.es/v1'
$Contacto    = 'CientIA (cientia@csic.es)'

$ConfigDir = Join-Path $HOME '.config\opencode'
$Log       = Join-Path $HOME 'poquito-a-poco-instalacion.log'
$Tmp       = Join-Path ([IO.Path]::GetTempPath()) ("poquito-" + [Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $Tmp | Out-Null
Start-Transcript -Path $Log -Append | Out-Null

function Titulo($texto) { Write-Host ''; Write-Host '──────────────────────────────────────────────'; Write-Host "  $texto"; Write-Host '──────────────────────────────────────────────' }
function Ok($texto)     { Write-Host "  ✔ $texto" -ForegroundColor Green }
function Fallo($texto) {
  Write-Host ''
  Write-Host "  ✘ $texto" -ForegroundColor Red
  Write-Host ''
  Write-Host '  La instalación se ha parado. No se ha perdido nada.'
  Write-Host "  Si no sabes cómo seguir, escribe a $Contacto"
  Write-Host '  y adjunta el archivo poquito-a-poco-instalacion.log de tu carpeta de usuario.'
  Stop-Transcript | Out-Null
  Remove-Item -Recurse -Force $Tmp -ErrorAction SilentlyContinue
  exit 1
}
function Descarga($url, $destino) {
  try { Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $destino } catch { return $false }
  return $true
}
function Instalado($nombre) {
  $claves = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
            'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
  return [bool](Get-ItemProperty $claves -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -like "$nombre*" })
}
$EsArm = $env:PROCESSOR_ARCHITECTURE -eq 'ARM64' -or $env:PROCESSOR_ARCHITEW6432 -eq 'ARM64'

Clear-Host
Write-Host ''
Write-Host '  Instalador de la IA del CSIC + poquito-a-poco'
Write-Host '  ─────────────────────────────────────────────'
Write-Host '  Va a instalar OpenCode, git, tu clave del CSIC, poquito-a-poco y @ayuda.'
Write-Host '  Tarda unos minutos. Ten a mano tu clave del CSIC.'
Write-Host ''
Read-Host '  Pulsa Enter para empezar (o cierra la ventana para cancelar)' | Out-Null

# ── 1. OpenCode ──────────────────────────────────────────────────────────────
Titulo '1 de 4 · OpenCode'
if ($env:POQUITO_SIN_APP) {
  Ok 'Saltado (modo de prueba).'
} elseif (Instalado 'OpenCode') {
  Ok 'OpenCode ya está instalado.'
} else {
  $exe = if ($EsArm) { 'opencode-desktop-win-arm64.exe' } else { 'opencode-desktop-win-x64.exe' }
  Write-Host '  Descargando OpenCode (unos 270 MB)…'
  if (-not (Descarga "$OpenCodeUrl/$exe" "$Tmp\opencode.exe")) { Fallo 'No se pudo descargar OpenCode. Comprueba la conexión a internet.' }
  Write-Host '  Instalando…'
  $p = Start-Process -FilePath "$Tmp\opencode.exe" -ArgumentList '/S' -Wait -PassThru
  if ($p.ExitCode -ne 0) { Fallo "El instalador de OpenCode terminó con error ($($p.ExitCode)). Si pidió permisos de administrador, pídelo a informática." }
  Ok 'OpenCode instalado.'
}

# ── 2. git ───────────────────────────────────────────────────────────────────
Titulo '2 de 4 · git (puntos de guardado)'
$GitCmd = Join-Path $env:LOCALAPPDATA 'Programs\Git\cmd'
if ($env:POQUITO_SIN_GIT) {
  Ok 'Saltado (modo de prueba).'
} elseif (Get-Command git -ErrorAction SilentlyContinue) {
  Ok 'git ya está instalado.'
} else {
  Write-Host '  Buscando la última versión de git…'
  try {
    $rel = Invoke-RestMethod -UseBasicParsing -Uri 'https://api.github.com/repos/git-for-windows/git/releases/latest'
  } catch { Fallo 'No se pudo consultar la última versión de git. Comprueba la conexión a internet.' }
  $sufijo = if ($EsArm) { '-arm64.exe' } else { '-64-bit.exe' }
  $activo = $rel.assets | Where-Object { $_.name -like 'Git-*' -and $_.name.EndsWith($sufijo) } | Select-Object -First 1
  if (-not $activo) { Fallo 'No encuentro el instalador de git para este ordenador.' }
  Write-Host "  Descargando $($activo.name)…"
  if (-not (Descarga $activo.browser_download_url "$Tmp\git.exe")) { Fallo 'No se pudo descargar git.' }
  Write-Host '  Instalando (solo para tu usuario, sin administrador)…'
  $p = Start-Process -FilePath "$Tmp\git.exe" -ArgumentList '/VERYSILENT','/NORESTART','/NOCANCEL','/SP-','/SUPPRESSMSGBOXES','/CURRENTUSER' -Wait -PassThru
  if ($p.ExitCode -ne 0) { Fallo "El instalador de git terminó con error ($($p.ExitCode)). Pide a informática que instale git." }
  # Esta ventana no ve el PATH nuevo que deja el instalador de git: se recarga a mano.
  $env:Path = "$GitCmd;" + [Environment]::GetEnvironmentVariable('Path','User') + ';' + [Environment]::GetEnvironmentVariable('Path','Machine') + ";$env:Path"
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    # No es un error: git ya está; solo hace falta una ventana nueva para que se vea.
    Write-Host ''
    Write-Host '  ✔ git se ha instalado, pero esta ventana todavía no lo ve.' -ForegroundColor Yellow
    Write-Host ''
    Write-Host '  No hace falta reiniciar el ordenador. Haz esto:'
    Write-Host '    1. Pulsa una tecla: esta ventana se cerrará.'
    Write-Host '    2. Vuelve a abrir el instalador con doble clic.'
    Write-Host '  Seguirá por donde iba: lo ya instalado no se repite.'
    Stop-Transcript | Out-Null
    Remove-Item -Recurse -Force $Tmp -ErrorAction SilentlyContinue
    exit 0
  }
  Ok 'git instalado.'
}

# ── 3. Clave del CSIC ────────────────────────────────────────────────────────
Titulo '3 de 4 · Tu clave del CSIC'
Write-Host '  Descargando el kit AI4Research…'
if ($env:POQUITO_ZIP) {
  Copy-Item $env:POQUITO_ZIP "$Tmp\paquete.zip"
} elseif (-not (Descarga $PaqueteUrl "$Tmp\paquete.zip")) {
  Fallo 'No se pudo descargar poquito-a-poco. Comprueba la conexión a internet.'
}
try { Expand-Archive -Path "$Tmp\paquete.zip" -DestinationPath "$Tmp\paquete" -Force } catch { Fallo 'El paquete descargado está dañado.' }
$SkillMd = Get-ChildItem -Path "$Tmp\paquete" -Recurse -Filter 'SKILL.md' | Where-Object { $_.FullName -like '*skills\poquito-a-poco\SKILL.md' } | Select-Object -First 1
if (-not $SkillMd) { Fallo 'El paquete descargado no contiene la skill.' }
$Raiz      = $SkillMd.Directory.Parent.Parent.FullName
$Plantilla = Join-Path $Raiz 'instalador\opencode.jsonc'
$Ayuda     = Join-Path $Raiz 'agentes\ayuda.md'
if (-not (Test-Path $Plantilla) -or -not (Test-Path $Ayuda)) { Fallo 'El paquete descargado está incompleto.' }

# Si ya hay una configuración con una clave del CSIC que funciona, no se toca.
$ConfigOk = $false
if (-not $env:POQUITO_CLAVE) {
  $ClaveActual = ''
  foreach ($f in 'opencode.jsonc', 'opencode.json') {
    $c = Join-Path $ConfigDir $f
    if ((Test-Path $c) -and (Select-String -Path $c -Pattern 'llm\.iiia\.es' -Quiet)) {
      $m = [regex]::Matches([IO.File]::ReadAllText($c), '"apiKey"\s*:\s*"([^"]+)"') | Where-Object { $_.Groups[1].Value -ne 'PEGA-AQUI-TU-CLAVE' } | Select-Object -First 1
      if ($m) { $ClaveActual = $m.Groups[1].Value; break }
    }
  }
  if ($ClaveActual) {
    if ($ClaveActual.StartsWith('{')) { $ConfigOk = $true; Ok 'Ya tienes una clave configurada: no toco tu configuración.' }
    else {
      $codigo = 0
      try {
        $r = Invoke-WebRequest -UseBasicParsing -Uri "$ServicioUrl/models" -Headers @{ Authorization = "Bearer $ClaveActual" }
        $codigo = [int]$r.StatusCode
      } catch { if ($_.Exception.Response) { $codigo = [int]$_.Exception.Response.StatusCode } }
      if ($codigo -in 401, 403) { Write-Host '  La clave que tienes guardada ya no funciona. Vamos a poner una nueva.' }
      else { $ConfigOk = $true; Ok 'Ya tienes tu clave configurada y funciona: no toco tu configuración.' }
    }
  }
  $ClaveActual = $null
}

if (-not $ConfigOk) {
if ($env:POQUITO_CLAVE) {
  $Clave = $env:POQUITO_CLAVE
} else {
  Write-Host ''
  Write-Host '  Copia tu clave de console.llm.iiia.es y pégala aquí (clic derecho pega).'
  Write-Host '  Mientras la pegas solo verás asteriscos: es normal.'
  $Clave = ''
  foreach ($intento in 1..3) {
    $seguro = Read-Host '  Clave' -AsSecureString
    $ptr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($seguro)
    $Clave = ([Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)) -replace '\s', ''
    [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    if (-not $Clave) { Write-Host '  No has pegado nada. Prueba otra vez.'; continue }
    $codigo = 0
    try {
      $r = Invoke-WebRequest -UseBasicParsing -Uri "$ServicioUrl/models" -Headers @{ Authorization = "Bearer $Clave" }
      $codigo = [int]$r.StatusCode
    } catch {
      if ($_.Exception.Response) { $codigo = [int]$_.Exception.Response.StatusCode }
    }
    if ($codigo -eq 200) { Ok 'Clave comprobada: funciona.'; break }
    elseif ($codigo -in 401, 403) { Write-Host '  ✘ El servicio dice que esa clave no es válida. Cópiala otra vez.' -ForegroundColor Red; $Clave = '' }
    else { Write-Host "  ⚠ No he podido comprobar la clave ahora (código $codigo); la guardo igualmente." -ForegroundColor Yellow; break }
  }
  if (-not $Clave) { Fallo 'No se ha guardado ninguna clave válida.' }
}

New-Item -ItemType Directory -Force -Path $ConfigDir | Out-Null
$Sello = Get-Date -Format 'yyyyMMdd-HHmmss'
foreach ($f in 'opencode.jsonc', 'opencode.json') {
  $ruta = Join-Path $ConfigDir $f
  if (Test-Path $ruta) {
    Move-Item $ruta "$ruta.antes-de-poquito-$Sello"
    Ok "Tu configuración anterior está guardada como $f.antes-de-poquito-$Sello"
  }
}
$texto = [IO.File]::ReadAllText($Plantilla).Replace('PEGA-AQUI-TU-CLAVE', $Clave)
[IO.File]::WriteAllText((Join-Path $ConfigDir 'opencode.jsonc'), $texto, (New-Object Text.UTF8Encoding($false)))
$Clave = $null; $texto = $null; Remove-Item Env:POQUITO_CLAVE -ErrorAction SilentlyContinue
if (Select-String -Path (Join-Path $ConfigDir 'opencode.jsonc') -Pattern 'PEGA-AQUI-TU-CLAVE' -Quiet) { Fallo 'La clave no quedó guardada en la configuración.' }
Ok 'Clave guardada en la configuración de OpenCode.'
}

# ── 4. poquito-a-poco y @ayuda ───────────────────────────────────────────────
Titulo '4 de 4 · Skills y agentes'
$SkillsDir = Join-Path $ConfigDir 'skills'
$AgentsDir = Join-Path $ConfigDir 'agents'
New-Item -ItemType Directory -Force -Path $SkillsDir, $AgentsDir | Out-Null
foreach ($dir in Get-ChildItem -Directory (Join-Path $Raiz 'skills')) {
  Remove-Item -Recurse -Force (Join-Path $SkillsDir $dir.Name) -ErrorAction SilentlyContinue
  try { Copy-Item -Recurse $dir.FullName (Join-Path $SkillsDir $dir.Name) } catch { Fallo "No se pudo instalar la skill $($dir.Name)." }
  Ok "Skill @$($dir.Name) instalada."
}
foreach ($a in Get-ChildItem -File (Join-Path $Raiz 'agentes') -Filter '*.md') {
  try { Copy-Item $a.FullName (Join-Path $AgentsDir $a.Name) -Force } catch { Fallo "No se pudo instalar el agente @$($a.BaseName)." }
  Ok "Agente @$($a.BaseName) instalado."
}

Write-Host ''
Write-Host '  ──────────────────────────────────────────────'
Write-Host '   ¡Listo! Todo instalado.' -ForegroundColor Green
Write-Host '  ──────────────────────────────────────────────'
Write-Host '   1. Si OpenCode estaba abierto, ciérralo del todo.'
Write-Host '   2. Abre OpenCode y abre una carpeta de trabajo.'
Write-Host '   3. Escribe @poquito-a-poco (elígelo en el menú que aparece) y pulsa Enter.'
Write-Host '   ¿Dudas o algo raro? Escribe @ayuda en el chat.'
Stop-Transcript | Out-Null
Remove-Item -Recurse -Force $Tmp -ErrorAction SilentlyContinue
