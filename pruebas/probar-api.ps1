# =====================================================================
#  Lenguare - prueba automatica de la API (PowerShell 5.1 o 7)
#  Uso:   powershell -ExecutionPolicy Bypass -File pruebas\probar-api.ps1
#  Requiere el proyecto corriendo (docker compose up -d).
#  OJO: crea datos de prueba. Para volver a los datos iniciales:
#        docker compose down -v ; docker compose up -d
# =====================================================================
param([string]$Base = "http://localhost:8080")

$ErrorActionPreference = "Stop"
$script:ok = 0
$script:fallas = 0

function Invoke-Api {
    param([string]$Metodo, [string]$Ruta, $Cuerpo = $null, $Sesion = $null)
    $p = @{ Uri = "$Base$Ruta"; Method = $Metodo; UseBasicParsing = $true; ContentType = "application/json; charset=utf-8" }
    if ($Sesion) { $p.WebSession = $Sesion }
    if ($null -ne $Cuerpo) { $p.Body = [Text.Encoding]::UTF8.GetBytes(($Cuerpo | ConvertTo-Json -Compress)) }
    try {
        $r = Invoke-WebRequest @p
        $texto = [Text.Encoding]::UTF8.GetString($r.RawContentStream.ToArray())
        $datos = $null
        if ($texto) { $datos = $texto | ConvertFrom-Json }
        return [pscustomobject]@{ Estado = [int]$r.StatusCode; Datos = $datos }
    } catch [System.Net.WebException] {
        $resp = $_.Exception.Response
        if ($null -eq $resp) { throw }
        $lector = New-Object IO.StreamReader($resp.GetResponseStream(), [Text.Encoding]::UTF8)
        $texto = $lector.ReadToEnd()
        $datos = $null
        if ($texto) { $datos = $texto | ConvertFrom-Json }
        return [pscustomobject]@{ Estado = [int]$resp.StatusCode; Datos = $datos }
    }
}

function Test-Caso {
    param([string]$Nombre, $Respuesta, [int]$Esperado, [scriptblock]$Extra = $null)
    $bien = $Respuesta.Estado -eq $Esperado
    if ($bien -and $Extra) { $bien = [bool](& $Extra $Respuesta.Datos) }
    if ($bien) { $script:ok++; Write-Host ("  OK    {0} -> {1}" -f $Nombre, $Respuesta.Estado) -ForegroundColor Green }
    else {
        $script:fallas++
        $msg = ""; if ($Respuesta.Datos -and $Respuesta.Datos.mensaje) { $msg = $Respuesta.Datos.mensaje }
        Write-Host ("  FALLA {0} -> {1} (esperado {2}) {3}" -f $Nombre, $Respuesta.Estado, $Esperado, $msg) -ForegroundColor Red
    }
}

function New-Sesion { return New-Object Microsoft.PowerShell.Commands.WebRequestSession }

$sello = Get-Date -Format "HHmmss"
$correoNuevo = "prueba$sello@example.com"

Write-Host "`n1. Consultas publicas (vistas, funciones y procedimientos de lectura)"
Test-Caso "GET lenguas"                (Invoke-Api GET "/api/lenguas") 200 { param($d) $d.Count -ge 10 }
Test-Caso "GET lenguas/estado (vista)" (Invoke-Api GET "/api/lenguas/estado") 200 { param($d) $d[0].nivelRiesgo }
Test-Caso "GET lenguas/1/riesgo (fn)"  (Invoke-Api GET "/api/lenguas/1/riesgo") 200 { param($d) $d.nivelRiesgo -and $d.totalPalabras -gt 0 }
Test-Caso "GET diccionario (vista)"    (Invoke-Api GET "/api/palabras/diccionario") 200 { param($d) $d.Count -ge 324 }
Test-Caso "GET buscar?q=sol (sp)"      (Invoke-Api GET "/api/palabras/buscar?q=sol") 200 { param($d) $d.Count -ge 7 }
Test-Caso "GET buscar vacio -> 400"    (Invoke-Api GET "/api/palabras/buscar?q=%20") 400
Test-Caso "GET ficha palabra 1"        (Invoke-Api GET "/api/palabras/1/ficha") 200 { param($d) $d.acepciones.Count -ge 1 -and $d.equivalentes.Count -ge 1 }
Test-Caso "GET ficha inexistente 404"  (Invoke-Api GET "/api/palabras/999999/ficha") 404
Test-Caso "GET traducir frase es"      (Invoke-Api GET "/api/traducir?texto=el%20sol%20y%20la%20luna&direccion=es") 200 { param($d) $d.segmentos.Count -eq 5 -and $d.segmentos[0].funcional -and $d.segmentos[1].opciones.Count -ge 7 }
Test-Caso "GET traducir 'uma kiwe' ind" (Invoke-Api GET "/api/traducir?texto=uma%20kiwe&direccion=ind") 200 { param($d) $d.segmentos.Count -eq 1 -and $d.segmentos[0].opciones[0].traduccion -eq "Madre Tierra" }
Test-Caso "GET traducir plural lunas"  (Invoke-Api GET "/api/traducir?texto=lunas&direccion=es&idLengua=6") 200 { param($d) $d.segmentos[0].opciones.Count -eq 1 }
Test-Caso "GET traducir vacio -> 400"  (Invoke-Api GET "/api/traducir?texto=%20") 400
Test-Caso "GET pueblos/territorios"    (Invoke-Api GET "/api/pueblos/territorios") 200 { param($d) $d.Count -ge 11 }
Test-Caso "GET pueblos/1/datos"        (Invoke-Api GET "/api/pueblos/1/datos-culturales") 200 { param($d) $d.Count -ge 1 }
Test-Caso "GET regiones"               (Invoke-Api GET "/api/regiones") 200
Test-Caso "GET categorias"             (Invoke-Api GET "/api/categorias") 200
Test-Caso "GET busquedas/ranking"      (Invoke-Api GET "/api/busquedas/ranking") 200 { param($d) $d.Count -ge 1 }

Write-Host "`n2. Sin sesion: la base de datos responde 401 (sp_verificar_permiso)"
Test-Caso "POST palabras anonimo"      (Invoke-Api POST "/api/palabras" @{ escrito = "x"; idLengua = 1; idCategoria = 1; traduccion = "x" }) 401
Test-Caso "GET mi/resumen anonimo"     (Invoke-Api GET "/api/mi/resumen") 401
Test-Caso "GET usuarios anonimo"       (Invoke-Api GET "/api/usuarios") 401
Test-Caso "POST busquedas anonimo"     (Invoke-Api POST "/api/busquedas" @{ termino = "sol" }) 401

Write-Host "`n3. Cuentas: registro e inicio de sesion (cifrado SHA-256 en MySQL)"
Test-Caso "login clave incorrecta"     (Invoke-Api POST "/api/auth/login" @{ correo = "laura.gomez@example.com"; clave = "otra-clave" }) 401
Test-Caso "registro clave corta -> 400" (Invoke-Api POST "/api/auth/registro" @{ nombre = "Prueba"; correo = $correoNuevo; clave = "corta" }) 400
$lector = New-Sesion
$r = Invoke-Api POST "/api/auth/registro" @{ nombre = "Persona de prueba"; correo = $correoNuevo.ToUpper(); clave = "ClaveSegura1" } $lector
Test-Caso "registro nuevo lector"      $r 201 { param($d) $d.rol -eq "lector" -and $d.correo -eq $correoNuevo }
$idNuevo = $r.Datos.idUsuario
Test-Caso "registro correo repetido"   (Invoke-Api POST "/api/auth/registro" @{ nombre = "Otra"; correo = $correoNuevo; clave = "ClaveSegura1" }) 409
Test-Caso "sesion del lector"          (Invoke-Api GET "/api/auth/sesion" $null $lector) 200 { param($d) $d.autenticado }

Write-Host "`n4. Lector: busca y ve su cuenta, pero no edita"
Test-Caso "POST busqueda 'sol' (trigger)" (Invoke-Api POST "/api/busquedas" @{ termino = "  SOL " } $lector) 201 { param($d) $d.coincidencias -eq 7 -and $d.resultados.Count -ge 7 }
Test-Caso "GET mi/historial"           (Invoke-Api GET "/api/mi/historial" $null $lector) 200 { param($d) @($d).Count -eq 1 -and $d[0].terminoBuscado -eq "sol" -and $d[0].palabrasEncontradas.Count -eq 7 }
Test-Caso "GET mi/resumen (vista)"     (Invoke-Api GET "/api/mi/resumen" $null $lector) 200 { param($d) $d.totalBusquedas -eq 1 -and $d.tasaExito -eq 100 }
Test-Caso "POST palabras lector -> 403" (Invoke-Api POST "/api/palabras" @{ escrito = "x"; idLengua = 1; idCategoria = 1; traduccion = "x" } $lector) 403
Test-Caso "GET usuarios lector -> 403" (Invoke-Api GET "/api/usuarios" $null $lector) 403

Write-Host "`n5. Editor: agrega y corrige contenido"
$editor = New-Sesion
Test-Caso "login editor"               (Invoke-Api POST "/api/auth/login" @{ correo = " Andres.Rojas@example.com"; clave = "Lenguare2026" } $editor) 200 { param($d) $d.rol -eq "editor" }
$r = Invoke-Api POST "/api/palabras" @{ escrito = "  palabra$sello "; idLengua = 1; idCategoria = 1; traduccion = " prueba$sello "; contextoEjemplo = "" } $editor
Test-Caso "POST palabra (sp transaccional)" $r 201 { param($d) $d.escrito -eq "palabra$sello" }
$idPalabra = $r.Datos.idPalabra
Test-Caso "POST palabra repetida -> 409" (Invoke-Api POST "/api/palabras" @{ escrito = "sua"; idLengua = 1; idCategoria = 1; traduccion = "sol" } $editor) 409
Test-Caso "POST palabra sin lengua -> 400" (Invoke-Api POST "/api/palabras" @{ escrito = "otra$sello"; idLengua = 999; idCategoria = 1; traduccion = "x" } $editor) 400
Test-Caso "PUT palabra"                (Invoke-Api PUT "/api/palabras/$idPalabra" @{ escrito = "palabra$sello-b" } $editor) 200 { param($d) $d.escrito -eq "palabra$sello-b" }
Test-Caso "POST traduccion extra"      (Invoke-Api POST "/api/palabras/$idPalabra/traducciones" @{ traduccion = "otra$sello" } $editor) 201
Test-Caso "POST traduccion repetida 409" (Invoke-Api POST "/api/palabras/$idPalabra/traducciones" @{ traduccion = "otra$sello" } $editor) 409
Test-Caso "POST dato cultural"         (Invoke-Api POST "/api/pueblos/1/datos-culturales" @{ tipoDato = "Prueba"; descripcion = "Dato $sello" } $editor) 201
Test-Caso "POST lengua"                (Invoke-Api POST "/api/lenguas" @{ nombreLengua = "Lengua $sello"; familiaLinguistica = "Prueba"; estadoVitalidad = 50 } $editor) 201
Test-Caso "POST lengua vitalidad 150 -> 400" (Invoke-Api POST "/api/lenguas" @{ nombreLengua = "Otra $sello"; estadoVitalidad = 150 } $editor) 400
Test-Caso "DELETE palabra editor -> 403" (Invoke-Api DELETE "/api/palabras/$idPalabra" $null $editor) 403

Write-Host "`n6. Administrador: usuarios y borrados"
$admin = New-Sesion
Test-Caso "login admin"                (Invoke-Api POST "/api/auth/login" @{ correo = "laura.gomez@example.com"; clave = "Lenguare2026" } $admin) 200 { param($d) $d.rol -eq "admin" }
Test-Caso "GET usuarios (sin claves)"  (Invoke-Api GET "/api/usuarios" $null $admin) 200 { param($d) $d.Count -ge 11 -and -not ($d[0].PSObject.Properties.Name -contains "claveHash") }
Test-Caso "PUT rol del nuevo -> editor" (Invoke-Api PUT "/api/usuarios/$idNuevo" @{ rol = "editor" } $admin) 200 { param($d) $d.rol -eq "editor" }
Test-Caso "PUT propio rol -> 409"      (Invoke-Api PUT "/api/usuarios/1" @{ rol = "lector" } $admin) 409
Test-Caso "GET todas las busquedas"    (Invoke-Api GET "/api/busquedas" $null $admin) 200 { param($d) $d.Count -ge 17 }
Test-Caso "DELETE palabra admin"       (Invoke-Api DELETE "/api/palabras/$idPalabra" $null $admin) 204
Test-Caso "DELETE palabra otra vez 404" (Invoke-Api DELETE "/api/palabras/$idPalabra" $null $admin) 404
Test-Caso "DELETE propia cuenta -> 409" (Invoke-Api DELETE "/api/usuarios/1" $null $admin) 409
Test-Caso "DELETE usuario de prueba"   (Invoke-Api DELETE "/api/usuarios/$idNuevo" $null $admin) 204
Test-Caso "sesion del borrado se cierra" (Invoke-Api GET "/api/auth/sesion" $null $lector) 200 { param($d) -not $d.autenticado }
Test-Caso "logout admin"               (Invoke-Api POST "/api/auth/logout" $null $admin) 204

Write-Host ("`nResultado: {0} pruebas correctas, {1} fallas" -f $script:ok, $script:fallas)
if ($script:fallas -gt 0) { exit 1 }
