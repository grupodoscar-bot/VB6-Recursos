# generar-manifiesto.ps1
# Regenera comun/manifiesto.txt (control de versiones por HASH) y lo sube.
# El comun (DescargarRecursos) baja este manifiesto y descarga solo lo cambiado.
# Ejecutar cuando se anada/actualice un recurso distribuible.
#
#   -SinSubir   genera el manifiesto y NO toca git. Lo usa publicar-ayuda.ps1, que hace el
#               commit el mismo porque tiene que meter en el mismo commit los exes de la ayuda.
param([switch]$SinSubir)

$ErrorActionPreference = 'Stop'

$repo       = 'Z:\VB6-Recursos'
$manifiesto = Join-Path $repo 'comun\manifiesto.txt'

# --- Recursos bajo control de version (anadir aqui los que queramos distribuir) ---
#   ruta      : ruta dentro del repo (y de la URL raw)
#   destino   : APP  (App.Path del programa)  |  APP\sub  (subcarpeta)
#   programas : *  (todos)  |  lista  bar,gestion,peluqueria,taller,tpv,carpintero,cristaleria
$recursos = @(
    @{ ruta = 'comun/reparaBasedatos.exe'; destino = 'APP'; programas = '*' }
    @{ ruta = 'comun/utilidades/CompartirDoscar.bat'; destino = 'APP'; programas = '*' }
    # Kit raices SSL/TLS Sectigo para TicketBAI (se descarga a App.Path\certificados-tbai en TODOS).
    @{ ruta = 'comun/certificados-tbai/instalar-raices-sectigo.bat'; destino = 'APP\certificados-tbai'; programas = '*' }
    @{ ruta = 'comun/certificados-tbai/instalar-raices-sectigo.ps1'; destino = 'APP\certificados-tbai'; programas = '*' }
    @{ ruta = 'comun/certificados-tbai/SectigoPublicServerAuthenticationRootR46.cer'; destino = 'APP\certificados-tbai'; programas = '*' }
    @{ ruta = 'comun/certificados-tbai/SectigoPublicServerAuthenticationRootE46.cer'; destino = 'APP\certificados-tbai'; programas = '*' }
    @{ ruta = 'comun/certificados-tbai/LEEME.txt'; destino = 'APP\certificados-tbai'; programas = '*' }
    @{ ruta = 'comun/certificados-tbai/VERSION.txt'; destino = 'APP\certificados-tbai'; programas = '*' }
    # Asistencia remota (TeamViewer QuickSupport). Hasta ahora el boton de asistencia
    # solo lo bajaba si NO estaba en la carpeta, asi que nunca se actualizaba; por el
    # manifiesto llega a los 7 y se renueva solo cuando cambie el hash. OJO: 34 MB,
    # descarga bloqueante al arrancar, pero UNA sola vez.
    @{ ruta = 'comun/remoto/REMOTO.exe'; destino = 'APP'; programas = '*' }
    # LA AYUDA. Un visor por programa, y NO va en el comun: cada uno lleva DENTRO la ayuda de SU
    # programa, asi que el de taller no le sirve de nada al del bar. Por eso cada entrada va
    # filtrada a su programa y vive en su carpeta del repo.
    # OJO: el nombre corto del bar en el filtro es 'bar', no 'barRestaurante' (ProgramaCortoActual,
    # en vb6LIbreriasComunes\modFuncionesClaude.bas).
    @{ ruta = 'gestion/AyudaGestion.exe'; destino = 'APP'; programas = 'gestion' }
    @{ ruta = 'tpv/AyudaTpv.exe'; destino = 'APP'; programas = 'tpv' }
    @{ ruta = 'barRestaurante/AyudaBarRestaurante.exe'; destino = 'APP'; programas = 'bar' }
    @{ ruta = 'peluqueria/AyudaPeluqueria.exe'; destino = 'APP'; programas = 'peluqueria' }
    @{ ruta = 'taller/AyudaTaller.exe'; destino = 'APP'; programas = 'taller' }
    @{ ruta = 'carpintero/AyudaCarpintero.exe'; destino = 'APP'; programas = 'carpintero' }
    @{ ruta = 'cristaleria/AyudaCristaleria.exe'; destino = 'APP'; programas = 'cristaleria' }
    # @{ ruta = 'comun/recursos/verifactu.bmp'; destino = 'APP'; programas = '*' }
    # @{ ruta = 'comun/otro.exe';               destino = 'APP'; programas = 'bar,gestion' }
)

# NOTA: los esquemas de referencia de la estructura NO se distribuyen por este
# manifiesto del común. Se gestionarán APARTE, por el propio reparaBasedatos.exe,
# más adelante. Los .json siguen en comun/esquemas/ como fuente, pero el arranque
# de los programas solo baja el exe.

$lineas = @('# Manifiesto de recursos VB6-Recursos (generado por generar-manifiesto.ps1).',
    '# Formato:  hash|rutaRepo|destino|programas   (hash = SHA1 corto del fichero)')

foreach ($r in $recursos) {
    $f = Join-Path $repo ($r.ruta -replace '/', '\')
    if (-not (Test-Path $f)) { Write-Warning "No existe, se omite: $f"; continue }
    $h = (Get-FileHash $f -Algorithm SHA1).Hash.Substring(0, 12).ToLower()
    $lineas += ('{0}|{1}|{2}|{3}' -f $h, $r.ruta, $r.destino, $r.programas)
    Write-Host ("  {0}  {1}" -f $h, $r.ruta)
}

[System.IO.File]::WriteAllText($manifiesto, (($lineas -join "`n") + "`n"), (New-Object System.Text.UTF8Encoding($false)))
Write-Host ("Manifiesto -> " + $manifiesto) -ForegroundColor Green

if ($SinSubir) {
    Write-Host 'Manifiesto generado; no se sube (-SinSubir).' -ForegroundColor Yellow
    return
}

# Subir (y limpiar el version.txt obsoleto del esquema anterior, si existe)
$tok = (Get-Content 'Z:\_buildqueue\token.txt' -Raw).Trim()
git config --global --add safe.directory '*' | Out-Null
Push-Location $repo
$verObsoleto = 'comun/reparaBasedatos.version.txt'
if (Test-Path (Join-Path $repo ($verObsoleto -replace '/', '\'))) { git rm -q $verObsoleto | Out-Null }
git add 'comun/manifiesto.txt' 'comun/esquemas'
git commit -m 'manifiesto + esquemas de referencia actualizados' | Out-Null
$remote = 'https://grupodoscar-bot:' + $tok + '@github.com/grupodoscar-bot/VB6-Recursos.git'
git push $remote HEAD:main
Pop-Location
Write-Host 'LISTO: manifiesto publicado en VB6-Recursos/comun.' -ForegroundColor Green
