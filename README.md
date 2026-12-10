# Lenguare: diccionario de lenguas indígenas de Colombia

Proyecto final de Bases de Datos, Universidad Nacional de Colombia, semestre 2026-II.

**Integrantes:** Sebastian Chisaba Cruz, Jeronimo Pascuas Barroso y Ariadna Valentina Ramirez Santeliz.

Lenguare es un **diccionario y traductor web** de lenguas indígenas colombianas. Lo respalda una base de datos relacional en MySQL con:
- vocabulario y traducciones al español;
- categorías gramaticales;
- pueblos, territorios y rasgos culturales;
- usuarios y su historial de búsquedas.

**Toda la lógica del programa vive en MySQL:**
- permisos por rol;
- cifrado de contraseñas;
- validaciones;
- transacciones;
- traductor;
- historial.

El backend en Java solo recibe las peticiones HTTP, recuerda quién inició sesión y llama a procedimientos almacenados.

![Arquitectura](docs/diagramas/arquitectura.png)

| Capa | Tecnología | Qué hace |
|---|---|---|
| Sitio web | HTML, CSS y JavaScript sin librerías | Páginas del diccionario, traductor y cuentas |
| API REST | Java 21, Spring Boot 3.3, Spring Data JPA (Hibernate) | 40 rutas HTTP; llama a la base y traduce sus errores a HTTP |
| Base de datos | MySQL 8.4 | 14 tablas, 7 vistas, 6 índices, 22 procedimientos, 6 funciones, 8 triggers y 4 roles |
| Infraestructura | Docker Compose | Dos contenedores (`lenguare-db` y `lenguare-api`) y un volumen |

## Documentación

| Archivo | Contenido |
|---|---|
| [docs/Documento_Lenguare.md](docs/Documento_Lenguare.md) | Documento del proyecto (9 secciones): negocio, modelo, roles, álgebra relacional, SQL, objetos, arquitectura y conclusiones |
| [docs/Guia_de_estudio.md](docs/Guia_de_estudio.md) | Explicación de toda la base de datos y de Docker, con preguntas probables del profesor |
| [docs/Guion_presentacion.md](docs/Guion_presentacion.md) | Guion de la exposición de 15 minutos para los tres integrantes |
| [docs/Presentacion_Lenguare.pptx](docs/Presentacion_Lenguare.pptx) | Diapositivas de la exposición |
| [docs/diagramas/modelo-er.png](docs/diagramas/modelo-er.png) | Modelo entidad-relación (también en `.svg`) |
| [docs/diagramas/arquitectura.png](docs/diagramas/arquitectura.png) | Arquitectura del sistema (también en `.svg`) |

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

Abre http://localhost:8080.

| Página | Qué ofrece | Objeto de la BD |
|---|---|---|
| **Inicio** | Buscador, palabra del día y enlaces a cada lengua | `vw_estado_lenguas`, `vw_diccionario` |
| **Resultados** | Primero las coincidencias exactas, luego las parciales; filtro por lengua | `sp_buscar_palabra` o `sp_registrar_busqueda` |
| **Diccionario** | Lista por lengua con índice A–Z y dos órdenes | `vw_diccionario` |
| **Ficha de palabra** | Significados con ejemplos y la misma idea en otras lenguas | `vw_diccionario`, `sp_equivalentes_palabra` |
| **Traductor** | Español ↔ lengua palabra por palabra | `sp_traducir` |
| **Lenguas / Pueblos** | Nivel de riesgo, vitalidad, territorios y datos culturales | `vw_estado_lenguas`, `vw_pueblos_territorio` |
| **Ingresar / Crear cuenta** | Contraseña cifrada con SHA-256 y sal dentro de MySQL | `sp_iniciar_sesion`, `sp_registrar_usuario` |
| **Mi cuenta** | Historial de búsquedas y tasa de éxito | `sp_historial_usuario`, `sp_resumen_usuario` |
| **Agregar palabra** | Solo editores y administradores | `sp_registrar_palabra` |
| **Usuarios** | Solo administradores: cambiar el rol de cada cuenta | `sp_listar_usuarios`, `sp_actualizar_usuario` |

### Cuentas de prueba

Todas usan la contraseña de prueba `Lenguare2026`. También puedes crear una cuenta nueva desde la web; las cuentas nuevas son de lector.

| Correo | Rol en la web | Puede |
|---|---|---|
| `laura.gomez@example.com` | admin | Todo: borrar palabras y administrar usuarios |
| `andres.rojas@example.com`, `camila.torres@example.com` | editor | Agregar y corregir palabras, traducciones, lenguas, pueblos y datos culturales |
| Los demás usuarios de `03_datos.sql` | lector | Buscar, traducir y ver su historial |

## Estructura

```
Lenguare/
├── database/                 # se ejecuta en este orden al crear el contenedor
│   ├── 01_esquema.sql        # base de datos y 14 tablas
│   ├── 02_objetos.sql        # TODA la lógica: 6 índices, 6 funciones, 7 vistas, 22 procedimientos, 8 triggers
│   ├── 03_datos.sql          # datos de prueba (cargados con los mismos procedimientos)
│   ├── 04_roles.sql          # 4 roles y 6 usuarios de MySQL
│   └── consultas/
│       ├── consultas.sql     # 13 consultas de negocio
│       └── demo_objetos.sql  # demostración en vivo de vistas, SP, triggers, índices y roles
├── backend/                  # API Spring Boot (capa delgada)
│   └── src/main/resources/static/   # sitio web (index.html, css, js)
├── docs/                     # documento, guía de estudio, guion, presentación y diagramas
├── pruebas/probar-api.ps1    # 53 pruebas automáticas de la API
├── docker-compose.yml
└── ejecutar-local.ps1        # ejecución sin Docker (Windows)
```

## Cómo ejecutarlo

### Opción A: Docker (recomendada)

Requisito: [Docker Desktop](https://www.docker.com/products/docker-desktop/) abierto.

```powershell
docker compose up --build -d
```

- El sitio web queda en http://localhost:8080 y la documentación interactiva de la API en http://localhost:8080/swagger-ui.html
- MySQL queda en `localhost:3307` (usuario `admin_lenguare`, contraseña `Admin#Lenguare2026`). Puedes conectarte con MySQL Workbench.
- Los scripts de `database/` se ejecutan **solo la primera vez** que se crea el volumen. Para volver a los datos iniciales:

```powershell
docker compose down -v
```

```powershell
docker compose up --build -d
```

Para probar todas las rutas de la API (crea datos de prueba):

```powershell
powershell -ExecutionPolicy Bypass -File .\pruebas\probar-api.ps1
```

### Opción B: sin Docker, con herramientas portables (Windows)

El script [ejecutar-local.ps1](ejecutar-local.ps1) usa un JDK 21, Maven 3.9.9 y MySQL 8.4.11 en versión portable, ubicados en `%USERPROFILE%\herramientas-lenguare`. No requiere instalación ni permisos de administrador.

```powershell
powershell -ExecutionPolicy Bypass -File .\ejecutar-local.ps1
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

Se probó con Docker Desktop (MySQL 8.4 en Linux, que distingue mayúsculas en los nombres de tabla):
- Los 4 scripts cargan sin errores y el contenedor queda `healthy`.
- Las 13 consultas devuelven los resultados esperados del documento.
- Las **53 pruebas de `pruebas/probar-api.ps1` pasan**:
  - consultas públicas, traductor y ficha;
  - 401 sin sesión y 403 por rol;
  - registro, inicio de sesión y contraseña incorrecta;
  - duplicados (409) y datos inválidos (400);
  - altas de editor y borrados de administrador;
  - protección del último administrador.
- Cada error de los procedimientos hace `ROLLBACK`, sin dejar datos a medias.
- El usuario `app_lenguare` no puede hacer `INSERT` en ninguna tabla ni leer la tabla `Usuario` (error 1142).
- El sitio se revisó en el navegador (inicio, búsqueda, diccionario, ficha, traductor, pueblo, ingreso, mi cuenta y usuarios) sin errores en la consola.

## Rutas HTTP

Los permisos los decide la base de datos: cada procedimiento recibe el id del usuario con sesión y llama a `sp_verificar_permiso`. Los errores de MySQL llegan así:

| SQLSTATE | HTTP | Significado |
|---|---|---|
| `45000` | 400 | Dato inválido |
| `45401` | 401 | Falta iniciar sesión o credenciales incorrectas |
| `45403` | 403 | El rol no tiene permiso |
| `45404` | 404 | El registro no existe |
| `45409` | 409 | Conflicto: duplicado o regla de negocio |

| Método | Ruta | Quién | Objeto de la BD |
|---|---|---|---|
| GET | `/api/lenguas`, `/api/lenguas/{id}` | Público | tabla `Lengua` |
| GET | `/api/lenguas/estado?vitalidadMenorA=60` | Público | vista `vw_estado_lenguas` |
| GET | `/api/lenguas/{id}/riesgo` | Público | `fn_nivel_riesgo`, `fn_total_palabras_lengua` |
| POST | `/api/lenguas` | Editor | `sp_registrar_lengua` |
| GET | `/api/palabras`, `/api/palabras/{id}` | Público | tablas `Palabra`, `Traduccion` |
| GET | `/api/palabras/diccionario?idLengua=1` | Público | vista `vw_diccionario` |
| GET | `/api/palabras/buscar?q=agua` | Público | `sp_buscar_palabra` |
| GET | `/api/palabras/{id}/ficha` | Público | `vw_diccionario`, `sp_equivalentes_palabra` |
| POST | `/api/palabras` | Editor | `sp_registrar_palabra` (4 tablas, transacción) |
| PUT | `/api/palabras/{id}` | Editor | `sp_actualizar_palabra` |
| POST | `/api/palabras/{id}/traducciones` | Editor | `sp_agregar_traduccion` |
| DELETE | `/api/palabras/{id}` | Admin | `sp_eliminar_palabra` |
| GET | `/api/traducir?texto=sol y luna&direccion=es&idLengua=4` | Público | `sp_traducir` |
| GET | `/api/pueblos`, `/api/pueblos/{id}` | Público | tabla `Pueblo_indigena` |
| GET | `/api/pueblos/territorios` | Público | vista `vw_pueblos_territorio` |
| GET | `/api/pueblos/{id}/datos-culturales` | Público | `Datos_culturales` + `Curiosidades` |
| POST | `/api/pueblos/registro` | Editor | `sp_registrar_pueblo` (2 tablas, transacción) |
| POST | `/api/pueblos/{id}/datos-culturales` | Editor | `sp_asociar_dato_cultural` |
| GET | `/api/regiones`, `/api/regiones/{id}` | Público | tabla `Region` |
| GET | `/api/categorias`, `/api/categorias/{id}` | Público | tabla `Categoria_gramatical` |
| GET | `/api/datos-culturales`, `/api/datos-culturales/{id}` | Público | tabla `Datos_culturales` |
| POST | `/api/auth/registro` | Público | `sp_registrar_usuario` + `trg_usuario_bi` |
| POST | `/api/auth/login` | Público | `sp_iniciar_sesion` (`fn_hash_clave`) |
| POST | `/api/auth/logout` | Público | — |
| GET | `/api/auth/sesion` | Público | vista `vw_usuarios` |
| GET | `/api/mi/historial` | Sesión | `sp_historial_usuario` |
| GET | `/api/mi/resumen` | Sesión | `sp_resumen_usuario` (`vw_resumen_usuarios`) |
| POST | `/api/busquedas` | Sesión | `sp_registrar_busqueda` + `trg_historial_ai` |
| GET | `/api/busquedas` | Admin | `sp_listar_busquedas` |
| GET | `/api/busquedas/ranking` | Público | vista `vw_ranking_busquedas` |
| GET | `/api/usuarios` | Admin | `sp_listar_usuarios` |
| POST | `/api/usuarios` | Admin | `sp_registrar_usuario` |
| PUT | `/api/usuarios/{id}` | Admin | `sp_actualizar_usuario` + `trg_usuario_bu` |
| DELETE | `/api/usuarios/{id}` | Admin | `sp_eliminar_usuario` + `trg_usuario_bd` |

### Ejemplos

```json
POST /api/auth/login
{ "correo": "andres.rojas@example.com", "clave": "Lenguare2026" }

POST /api/palabras        (con la cookie de sesión de un editor)
{ "escrito": "kiwe thegna", "idLengua": 3, "idCategoria": 1,
  "traduccion": "guardián del territorio", "contextoEjemplo": "Kiwe Thegnas: guardia indígena." }

POST /api/pueblos/registro
{ "nombrePueblo": "Emberá Dóbida", "estadoVitalidad": 70, "idLengua": 8, "idRegion": 17 }

POST /api/busquedas       (con la cookie de sesión)
{ "termino": "luna" }
```

En Swagger UI las rutas protegidas piden sesión: primero ejecuta `POST /api/auth/login` y luego prueba las demás.

## Roles de base de datos

| Rol | Usuarios | Permisos |
|---|---|---|
| `rol_admin` | `admin_lenguare` | Todo sobre el esquema `lenguare` |
| `rol_aplicacion` | `app_lenguare` (backend) | `SELECT` sobre el contenido y `vw_usuarios`; `EXECUTE` sobre las rutinas. **Sin `INSERT`, `UPDATE` ni `DELETE`**, y sin acceso a `Usuario`, `Historial` ni `Consulta` |
| `rol_editor` | `linguista_ana`, `linguista_jose` | Leer el contenido y ejecutar los procedimientos de registro y consulta |
| `rol_consultor` | `consultor_web`, `consultor_invitado` | Vistas públicas, búsqueda, traductor y procedimientos de cuenta |

Las contraseñas están en `database/04_roles.sql` y son valores de prueba.

Hay dos niveles de permisos y los dos los controla MySQL:
- **Roles de MySQL:** quién se conecta a la base y qué puede hacer.
- **Roles de la aplicación web** (`lector`, `editor`, `admin`): qué puede hacer cada persona en el sitio. Los revisa `sp_verificar_permiso`.
