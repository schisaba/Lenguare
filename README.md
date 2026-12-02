# Lenguare: catálogo de lenguas indígenas de Colombia

Proyecto final de Bases de Datos, Universidad Nacional de Colombia, semestre 2026-II.

Lenguare es un **diccionario y traductor web** de lenguas indígenas colombianas. Lo respalda una base de datos relacional en MySQL con:
- vocabulario y traducciones al español;
- categorías gramaticales;
- pueblos, territorios y rasgos culturales;
- usuarios y su historial de búsquedas.

Tiene tres capas:
- **Sitio web:** HTML, CSS y JavaScript sin librerías externas.
- **API REST:** Java 21, Spring Boot 3 y Spring Data JPA (Hibernate).
- **Base de datos:** MySQL 8.4.

La lógica de negocio vive en la base de datos (procedimientos, funciones, triggers y vistas). El backend solo la consume.

## Vocabulario

El diccionario tiene **311 palabras y 324 traducciones** en 10 lenguas:

| Lengua | Palabras | Lengua | Palabras |
|---|---|---|---|
| Nasa Yuwe | 64 | Tikuna | 28 |
| Kamëntšá | 47 | Namtrik | 20 |
| Muisca | 45 | Sikuani | 15 |
| Wayuunaiki | 44 | Ikʉ | 7 |
| Emberá | 38 | Inga | 3 |

Cada palabra se copió tal como aparece en una fuente publicada. Las fuentes están al inicio de cada bloque en `03_datos.sql` y en la sección 2.3 del documento. Algunas palabras tienen una escritura particular:
- **Nasa yuwe y kamëntšá:** parte del vocabulario usa la transcripción fonológica de la fuente, no la ortografía escolar.
- **Emberá:** varias palabras son formas reconstruidas del proto-emberá; cada una lo indica en su nota.

El inga se mantiene con 3 palabras porque no se encontró una fuente accesible con más vocabulario.

## El sitio web

Abre http://localhost:8080. Sus páginas siguen el modelo de diccionarios en línea de lenguas indígenas como Living Dictionaries, el Gran Diccionario Náhuatl o los traductores de dos paneles:

| Página | Qué ofrece |
|---|---|
| **Inicio** | Página limpia: buscador, palabra del día y enlaces a cada lengua |
| **Resultados** | Primero las coincidencias exactas, luego las parciales; filtro por lengua |
| **Diccionario** | Lista por lengua con índice A–Z, filtro y dos órdenes: lengua → español y español → lengua |
| **Ficha de palabra** | Significados con ejemplos, la misma idea en otras lenguas y datos de la lengua |
| **Traductor** | Español ↔ lengua palabra por palabra; también muestra todas las lenguas a la vez, con glosas |
| **Lenguas / Pueblos** | Nivel de riesgo, vitalidad, territorios y datos culturales |
| **Ingresar / Crear cuenta** | Inicio de sesión con contraseña cifrada (BCrypt) y sesión por cookie |
| **Mi cuenta** | Historial de búsquedas, palabras encontradas y tasa de éxito (`fn_tasa_exito_usuario`) |
| **Agregar palabra** | Solo editores y administradores; usa `sp_registrar_palabra` |
| **Usuarios** | Solo administradores: cambiar el rol de cada cuenta |

Con la sesión iniciada, cada búsqueda queda en el historial: `sp_registrar_busqueda` la guarda y el trigger `trg_historial_ai` llena `Consulta`.

### Cuentas de prueba

Todas usan la contraseña de prueba `Lenguare2026`. También puedes crear una cuenta nueva desde la web; las cuentas nuevas son de lector.

| Correo | Rol en la web | Puede |
|---|---|---|
| `laura.gomez@example.com` | admin | Todo: borrar palabras y administrar usuarios |
| `andres.rojas@example.com`, `camila.torres@example.com` | editor | Agregar y corregir palabras, traducciones y datos culturales |
| Los demás usuarios de `03_datos.sql` | lector | Buscar, traducir y ver su historial |

## Estructura

```
Lenguare/
├── database/
│   ├── 01_esquema.sql        # base de datos y 14 tablas
│   ├── 02_objetos.sql        # 5 índices, 3 funciones, 4 vistas, 7 procedimientos, 5 triggers
│   ├── 03_datos.sql          # datos de prueba (las tablas intermedias se llenan con SP y triggers)
│   ├── 04_roles.sql          # 3 roles y 6 usuarios de MySQL
│   └── consultas/
│       └── consultas.sql     # 13 consultas de negocio (no se ejecutan al iniciar)
├── backend/                  # API Spring Boot
│   └── src/main/resources/static/   # sitio web (index.html, css, js)
├── docs/Documento_Lenguare.md
├── docker-compose.yml
└── ejecutar-local.ps1        # ejecución sin Docker (Windows)
```

## Cómo ejecutarlo

### Opción A: Docker (recomendada)

Requisito: [Docker Desktop](https://www.docker.com/products/docker-desktop/).

```powershell
docker compose up --build
```

- El sitio web queda en http://localhost:8080 y la documentación interactiva de la API en http://localhost:8080/swagger-ui.html
- MySQL queda en `localhost:3307` (usuario `admin_lenguare`, contraseña `Admin#Lenguare2026`). Puedes conectarte con MySQL Workbench.
- Los scripts de `database/` se ejecutan **solo la primera vez** que se crea el volumen. Para recargarlos desde cero:

```powershell
docker compose down -v
```

### Opción B: sin Docker, con herramientas portables (Windows)

El script [ejecutar-local.ps1](ejecutar-local.ps1) usa un JDK 21, Maven 3.9.9 y MySQL 8.4.11 en versión portable, ubicados en `%USERPROFILE%\herramientas-lenguare`. No requiere instalación ni permisos de administrador.

```powershell
powershell -ExecutionPolicy Bypass -File .\ejecutar-local.ps1
```

El script inicia MySQL en el puerto 3306, carga la base la primera vez, compila la aplicación y deja el sitio en http://localhost:8080. Otras opciones:

```powershell
powershell -ExecutionPolicy Bypass -File .\ejecutar-local.ps1 -Recargar
```

```powershell
powershell -ExecutionPolicy Bypass -File .\ejecutar-local.ps1 -Detener
```

`-Recargar` borra la base y la crea de nuevo desde los scripts. `-Detener` apaga la API y MySQL.

### Opción C: con tus propias instalaciones

1. En MySQL Workbench (8.0.31 o superior), ejecuta en orden `01_esquema.sql`, `02_objetos.sql`, `03_datos.sql` y `04_roles.sql`.
2. Con JDK 21 y Maven instalados:

```powershell
cd backend; mvn spring-boot:run
```

La API se conecta por defecto a `localhost:3306` con el usuario `app_lenguare`. Para cambiarlo, usa las variables `DB_URL`, `DB_USER` y `DB_PASSWORD`.

## Pruebas realizadas

Se probó con Docker Desktop 4.101 (MySQL 8.4.13 en Linux, que distingue mayúsculas en los nombres de tabla) y también sin Docker (MySQL 8.4.11 con JDK 21). Se verificó lo siguiente:
- Los 4 scripts cargan sin errores.
- Las 13 consultas devuelven los resultados esperados del documento.
- Cada error de los procedimientos hace `ROLLBACK`, sin dejar datos a medias.
- Los triggers normalizan usuarios y búsquedas y llenan `Consulta`.
- Los permisos de los 3 roles funcionan.
- Las 32 pruebas de rutas HTTP pasan en los contenedores: CRUD, procedimientos, funciones, vistas, errores 400/404/409 y Swagger UI.
- Las 35 pruebas de cuentas y permisos pasan:
  - registro, inicio y cierre de sesión;
  - 401 sin sesión y 403 por rol;
  - correo duplicado (409) y contraseña corta (400);
  - historial propio, traductor y ficha de palabra.
- El sitio se revisó en el navegador en escritorio y en móvil: inicio, búsqueda, diccionario, ficha, traductor, pueblo, ingreso y mi cuenta. No hubo errores en la consola.
- Los textos con tildes y caracteres especiales (ʉ, ꞌ, ɕ) se guardan en UTF-8 sin daños.

## Rutas HTTP

### Permisos de la API

Los permisos se aplican por rol de la aplicación, guardado en la columna `Usuario.rol`:
- **Públicas:** todas las consultas `GET` y `/api/auth/**`.
- **Con sesión iniciada:** `/api/mi/**` y `POST /api/busquedas`.
- **Editor o admin:** cualquier `POST` o `PUT` de contenido.
- **Solo admin:** cualquier `DELETE`, `/api/usuarios/**` y `GET /api/busquedas`.

Sin sesión la respuesta es `401`; sin el rol necesario, `403`.

| Método | Ruta | Qué hace | Objeto de BD |
|---|---|---|---|
| POST | `/api/auth/registro` | Crear cuenta de lector e iniciar sesión | tabla `Usuario` + `trg_usuario_bi` |
| POST | `/api/auth/login`, `/api/auth/logout` | Iniciar / cerrar sesión | tabla `Usuario` (BCrypt) |
| GET | `/api/auth/sesion` | Usuario con sesión iniciada | tabla `Usuario` |
| GET | `/api/mi/historial`, `/api/mi/resumen` | Mis búsquedas y mi tasa de éxito | `Historial`, `Consulta`, `fn_tasa_exito_usuario` |
| GET | `/api/traducir?texto=sol y luna&direccion=es&idLengua=4` | Traductor palabra por palabra | `sp_traducir` |
| GET | `/api/palabras/{id}/ficha` | Significados y equivalentes en otras lenguas | vista `vw_diccionario` |
| GET | `/api/pueblos/{id}/datos-culturales` | Datos culturales de un pueblo | `Datos_culturales` + `Curiosidades` |
| GET/POST | `/api/lenguas` | Listar / crear lenguas | tabla `Lengua` |
| GET/PUT/DELETE | `/api/lenguas/{id}` | Obtener / editar / borrar | tabla `Lengua` |
| GET | `/api/lenguas/estado?vitalidadMenorA=60` | Estado y riesgo de las lenguas | vista `vw_estado_lenguas` |
| GET | `/api/lenguas/{id}/riesgo` | Nivel de riesgo y total de palabras | `fn_nivel_riesgo`, `fn_total_palabras_lengua` |
| GET/POST, GET/PUT/DELETE `{id}` | `/api/regiones` | CRUD de regiones | tabla `Region` |
| GET/POST, GET/PUT/DELETE `{id}` | `/api/categorias` | CRUD de categorías gramaticales | tabla `Categoria_gramatical` |
| GET/POST, GET/PUT/DELETE `{id}` | `/api/datos-culturales` | CRUD de datos culturales | tabla `Datos_culturales` |
| GET/POST, GET/PUT/DELETE `{id}` | `/api/pueblos` | CRUD de pueblos | tabla `Pueblo_indigena` |
| POST | `/api/pueblos/registro` | Pueblo + región en una transacción | `sp_registrar_pueblo` |
| POST | `/api/pueblos/{id}/datos-culturales` | Dato cultural + vínculo | `sp_asociar_dato_cultural` |
| GET | `/api/pueblos/territorios` | Pueblos con lengua y territorios | vista `vw_pueblos_territorio` |
| GET/POST, GET/PUT/DELETE `{id}` | `/api/usuarios` | CRUD de usuarios | tabla `Usuario` + `trg_usuario_bi/bu` |
| GET | `/api/usuarios/{id}/historial` | Búsquedas del usuario | tabla `Historial` |
| GET | `/api/usuarios/{id}/tasa-exito` | % de búsquedas con resultado | `fn_tasa_exito_usuario` |
| GET | `/api/palabras`, `/api/palabras/{id}` | Palabras con traducciones | tablas `Palabra`, `Traduccion` |
| POST | `/api/palabras` | Palabra + lengua + categoría + traducción | `sp_registrar_palabra` |
| PUT | `/api/palabras/{id}` | Corregir la forma escrita | tabla `Palabra` |
| DELETE | `/api/palabras/{id}` | Borrar la palabra y sus vínculos | `sp_eliminar_palabra` |
| POST | `/api/palabras/{id}/traducciones` | Agregar otra traducción | tabla `Traduccion` |
| GET | `/api/palabras/diccionario?idLengua=1` | Diccionario | vista `vw_diccionario` |
| GET | `/api/palabras/buscar?q=agua` | Búsqueda parcial | `sp_buscar_palabra` |
| POST | `/api/busquedas` | Registrar una búsqueda del usuario con sesión | `sp_registrar_busqueda` + `trg_historial_ai` |
| GET | `/api/busquedas` | Historial completo (admin) | tabla `Historial` |
| GET | `/api/busquedas/ranking` | Palabras más consultadas | vista `vw_ranking_busquedas` |

### Ejemplos

```json
POST /api/palabras
{ "escrito": "kiwe thegna", "idLengua": 3, "idCategoria": 1,
  "traduccion": "guardián del territorio", "contextoEjemplo": "Kiwe Thegnas: guardia indígena." }

POST /api/auth/login
{ "correo": "andres.rojas@example.com", "clave": "Lenguare2026" }

POST /api/busquedas        (con la cookie de sesión)
{ "termino": "luna" }

POST /api/pueblos
{ "nombrePueblo": "Kogui", "autodenominacion": "Kággaba", "estadoVitalidad": 80,
  "lengua": { "idLengua": 9 } }
```

Los errores de la base de datos (por ejemplo, `SIGNAL` de un procedimiento) llegan como `400` con el mensaje original. Las violaciones de llave foránea o de unicidad llegan como `409`.

## Roles de base de datos

| Rol | Usuarios | Permisos |
|---|---|---|
| `rol_admin` | `admin_lenguare`, `app_lenguare` (backend) | Todo sobre el esquema `lenguare` |
| `rol_editor` | `linguista_ana`, `linguista_jose` | Leer y editar el contenido lingüístico y cultural, sin borrar; procedimientos de registro |
| `rol_consultor` | `consultor_web`, `consultor_invitado` | Solo vistas, `sp_buscar_palabra` y `sp_registrar_busqueda` |

Las contraseñas están en `database/04_roles.sql` y son valores de prueba.

Hay dos niveles de permisos:
- **Roles de MySQL:** controlan quién se conecta a la base y qué puede hacer.
- **Roles de la aplicación web** (`lector`, `editor`, `admin`): controlan qué puede hacer cada persona en el sitio.

En Swagger UI las rutas protegidas piden sesión: primero ejecuta `POST /api/auth/login` y luego prueba las demás.
