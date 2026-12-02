<#
  Ejecuta Lenguare SIN Docker, con herramientas portables (JDK 21, Maven y MySQL 8.4).

  Uso (desde la carpeta del proyecto, en PowerShell):
    .\ejecutar-local.ps1            # inicia MySQL (y carga la BD la primera vez) + compila e inicia la API
    .\ejecutar-local.ps1 -Recargar  # borra y vuelve a crear la base desde database\*.sql
    .\ejecutar-local.ps1 -Detener   # detiene la API y MySQL

  Si PowerShell bloquea el script:  powershell -ExecutionPolicy Bypass -File .\ejecutar-local.ps1
#>
param(
    [switch]$Recargar,
    [switch]$Detener,
    [string]$Herramientas = "$env:USERPROFILE\herramientas-lenguare"
)

# "Continue": en PowerShell 5 los mensajes de MySQL/Maven por stderr no deben
# detener el script; los errores reales se revisan con $LASTEXITCODE.
$ErrorActionPreference = "Continue"
$proyecto = $PSScriptRoot
$mysqlBin = Join-Path $Herramientas "mysql\bin"
$ini      = Join-Path $Herramientas "my.ini"
$datos    = Join-Path $Herramientas "mysql-data"
$env:JAVA_HOME = Join-Path $Herramientas "jdk-21"
$env:Path = "$env:JAVA_HOME\bin;$(Join-Path $Herramientas 'maven\bin');$env:Path"

function Test-MySql {
    $null = & cmd /c "`"$mysqlBin\mysql.exe`" -uroot -e `"SELECT 1`" >NUL 2>NUL"
    return ($LASTEXITCODE -eq 0)
}

if ($Detener) {
    Get-CimInstance Win32_Process -Filter "Name='java.exe'" |
        Where-Object { $_.CommandLine -like '*lenguare-api.jar*' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force }
    if (Test-MySql) { & "$mysqlBin\mysqladmin.exe" -uroot shutdown }
    Write-Host "API y MySQL detenidos."
    return
}

foreach ($ruta in @($mysqlBin, $env:JAVA_HOME, (Join-Path $Herramientas "maven"))) {
    if (-not (Test-Path $ruta)) { throw "No se encontró $ruta. Revisa la carpeta de herramientas ($Herramientas)." }
}

# 1. Configuración e inicialización de MySQL (solo la primera vez)
if (-not (Test-Path $ini)) {
    $base = (Join-Path $Herramientas "mysql") -replace '\\', '/'
    $dir  = $datos -replace '\\', '/'
    @"
[mysqld]
basedir=$base
datadir=$dir
port=3306
character-set-server=utf8mb4
collation-server=utf8mb4_0900_ai_ci
default-time-zone='-05:00'
[client]
port=3306
default-character-set=utf8mb4
"@ | Set-Content -Path $ini -Encoding ascii
}
$primeraVez = -not (Test-Path $datos)
if ($primeraVez) {
    Write-Host "Inicializando MySQL..."
    & "$mysqlBin\mysqld.exe" --defaults-file="$ini" --initialize-insecure --console
}

# 2. Iniciar MySQL
if (-not (Test-MySql)) {
    Write-Host "Iniciando MySQL en el puerto 3306..."
    Start-Process -FilePath "$mysqlBin\mysqld.exe" -ArgumentList "--defaults-file=`"$ini`"" -WindowStyle Hidden
    for ($i = 0; $i -lt 30 -and -not (Test-MySql); $i++) { Start-Sleep 1 }
    if (-not (Test-MySql)) { throw "MySQL no respondió." }
}

# 3. Cargar la base de datos
$existe = & "$mysqlBin\mysql.exe" -uroot -N -e "SELECT COUNT(*) FROM information_schema.schemata WHERE schema_name='lenguare'"
if ($Recargar -or $existe -eq "0") {
    Write-Host "Cargando la base de datos lenguare..."
    $carpeta = (Join-Path $proyecto "database") -replace '\\', '/'
    foreach ($f in "01_esquema", "02_objetos", "03_datos", "04_roles") {
        & "$mysqlBin\mysql.exe" -uroot --default-character-set=utf8mb4 -e "source $carpeta/$f.sql"
        if ($LASTEXITCODE -ne 0) { throw "Falló $f.sql" }
        Write-Host "  $f.sql OK"
    }
}

# 4. Compilar e iniciar la API
Push-Location (Join-Path $proyecto "backend")
try {
    Write-Host "Compilando la API..."
    mvn -B -q package -DskipTests
    if ($LASTEXITCODE -ne 0) { throw "Falló la compilación." }
} finally { Pop-Location }

Write-Host ""
Write-Host "Sitio web: http://localhost:8080   API: http://localhost:8080/swagger-ui.html   (Ctrl+C para detenerla)"
& java -jar (Join-Path $proyecto "backend\target\lenguare-api.jar")
