# Lenguare · Guía de estudio para la sustentación

**Integrantes:** Sebastian Chisaba Cruz, Jeronimo Pascuas Barroso y Ariadna Valentina Ramirez Santeliz

Esta guía explica, con palabras sencillas, todo lo que hay en la base de datos y en Docker. Al final hay preguntas que probablemente haga el profesor, con su respuesta. Los archivos que se citan están en el repositorio.

---

## 1. El proyecto en un minuto

Lenguare es un diccionario y traductor web de 10 lenguas indígenas de Colombia: 311 palabras y 324 traducciones al español. También guarda pueblos, territorios, datos culturales, usuarios y lo que cada usuario busca.

La idea central es que **toda la lógica está en MySQL**:
- quién puede hacer qué;
- cómo se cifran las contraseñas;
- cómo se validan y limpian los datos;
- cómo se registra una palabra en varias tablas a la vez;
- cómo funciona el traductor.

Java (Spring Boot) es una capa delgada: recibe la petición HTTP, sabe qué usuario inició sesión y llama a un procedimiento almacenado. Todo corre en dos contenedores Docker.

| Requisito del enunciado | Lo que tenemos | Dónde |
|---|---|---|
| Mínimo 8 tablas con relación N:M | 14 tablas; 5 son tablas puente N:M | `01_esquema.sql` |
| 10 registros por tabla principal | Entre 10 y 324 por tabla | `03_datos.sql` |
| 3 vistas | 7 vistas | `02_objetos.sql`, sección 3 |
| 3 índices justificados | 6 índices | `02_objetos.sql`, sección 1 |
| 3 procedimientos (2 con transacción y rollback) | 22 procedimientos; 11 con transacción y rollback | `02_objetos.sql`, sección 4 |
| 2 funciones | 6 funciones | `02_objetos.sql`, sección 2 |
| 2 triggers | 8 triggers | `02_objetos.sql`, sección 5 |
| 3 roles con usuarios | 4 roles y 6 usuarios | `04_roles.sql` |
| 8 consultas con JOIN y agregación | 13 consultas | `consultas/consultas.sql` |
| 10 rutas HTTP y backend Java con ORM | 40 rutas; Spring Data JPA con Hibernate | `backend/` |
| Todo en GitHub | https://github.com/schisaba/Lenguare | — |

---

## 2. Las tablas

![Modelo entidad-relación](diagramas/modelo-er.png)

### 2.1 Las 9 entidades

| Tabla | Qué guarda | Datos clave |
|---|---|---|
| `Lengua` | Cada lengua indígena | Nombre único, familia lingüística, vitalidad de 0 a 100 |
| `Pueblo_indigena` | Cada pueblo | Nombre, autodenominación, población, vitalidad del pueblo y la lengua que habla (FK) |
| `Region` | Territorios | Nombre de la región y departamento |
| `Datos_culturales` | Costumbres y rasgos culturales | Tipo (agricultura, música…) y descripción |
| `Palabra` | Forma escrita de cada palabra | `escrito` |
| `Traduccion` | Cada significado en español de una palabra | Traducción, ejemplo de uso y la palabra (FK) |
| `Categoria_gramatical` | Sustantivo, verbo, adjetivo… | Nombre y abreviatura |
| `Usuario` | Cuentas del sitio | Correo único, hash y sal de la contraseña, rol, fecha de registro |
| `Historial` | Cada búsqueda de un usuario | Fecha y hora, término buscado y el usuario (FK) |

### 2.2 Las 5 tablas puente (relaciones muchos a muchos)

Una relación N:M no se puede guardar con una sola llave foránea, porque los dos lados tienen "muchos". Se crea una tabla intermedia cuya llave primaria son las dos llaves foráneas juntas (llave compuesta).

| Tabla puente | Une | Ejemplo |
|---|---|---|
| `Ubicacion` | Region ↔ Pueblo_indigena | Los nasa viven en Tierradentro y en el Norte del Cauca; en el Valle de Sibundoy viven kamëntšá e inga |
| `Curiosidades` | Pueblo_indigena ↔ Datos_culturales | El Carnaval del Perdón es de los kamëntšá y de los inga |
| `Lengua_Palabra` | Lengua ↔ Palabra | Cada palabra pertenece a una lengua (el modelo permite varias) |
| `Palabra_Cate` | Palabra ↔ Categoria_gramatical | Una palabra puede ser sustantivo y adjetivo |
| `Consulta` | Historial ↔ Palabra | Buscar "sol" encontró 7 palabras de 7 lenguas |

### 2.3 Relaciones 1 a N

- **Lengua → Pueblo_indigena:** una lengua la hablan varios pueblos (el emberá lo hablan los emberá chamí y los emberá katío); cada pueblo habla una lengua.
- **Palabra → Traduccion:** *sua* (muisca) significa "sol" y "día": dos filas en `Traduccion`.
- **Usuario → Historial:** un usuario hace muchas búsquedas.

### 2.4 Restricciones

| Restricción | Dónde | Para qué |
|---|---|---|
| `PRIMARY KEY` | Todas las tablas | Identifica cada fila. En las puentes es compuesta, así no se repite un mismo vínculo. |
| `FOREIGN KEY` | Columnas `id_…` que apuntan a otra tabla | No deja guardar un vínculo hacia algo que no existe. |
| `UNIQUE` | `Lengua.nombre_lengua`, `Usuario.correo` | No hay dos lenguas con el mismo nombre ni dos cuentas con el mismo correo. |
| `CHECK` | Vitalidad entre 0 y 100, población ≥ 0, rol en (`lector`, `editor`, `admin`) | MySQL rechaza valores fuera de rango aunque se inserten a mano. |
| `ON DELETE CASCADE` | Las 5 tablas puente y `Historial` | Si se borra una palabra o un usuario, sus vínculos y su historial se borran solos. |
| Sin cascada | `Traduccion → Palabra`, `Pueblo_indigena → Lengua` | No se puede borrar una lengua con pueblos. Por eso `sp_eliminar_palabra` borra primero las traducciones. |

### 2.5 Juego de caracteres

La base usa `utf8mb4` con la intercalación `utf8mb4_0900_ai_ci`:
- **`utf8mb4`** es UTF-8 completo. Guarda cualquier carácter: ʉ, ꞌ, ɕ, ë, ü. El viejo `utf8` de MySQL (`utf8mb3`) está obsoleto y no guarda caracteres de 4 bytes.
- **`ai`** (*accent insensitive*): buscar "maiz" encuentra "maíz".
- **`ci`** (*case insensitive*): buscar "SOL" encuentra "sol".

**Excepción:** al revisar si una palabra está repetida se compara en binario (`COLLATE utf8mb4_bin`). En lenguas tonales, una tilde cambia el significado, así que "á" y "a" deben contar como palabras distintas.

### 2.6 Normalización

El esquema está en **tercera forma normal**:
- cada tabla trata un solo tema;
- no hay grupos repetidos: las listas van en tablas puente;
- los atributos dependen solo de la llave.

La única "desnormalización" es de lectura: la vista `vw_diccionario` junta 5 tablas para que el buscador sea simple, pero no guarda datos.

---

## 3. Vistas (7)

Una **vista** es una consulta guardada con nombre. Se usa como si fuera una tabla, pero no guarda datos propios: cada vez que se consulta, MySQL ejecuta su `SELECT` sobre las tablas reales. Sirve para:
- no repetir JOINs largos;
- ocultar columnas (seguridad);
- dar permisos sobre la vista y no sobre la tabla.

| Vista | Qué muestra | Técnicas |
|---|---|---|
| `vw_diccionario` | Una fila por significado: palabra, lengua, familia, categorías y traducción | JOIN de 5 tablas + subconsulta con `GROUP_CONCAT` |
| `vw_estado_lenguas` | Vitalidad, nivel de riesgo, total de palabras y total de pueblos de cada lengua | Llama a 2 funciones + subconsulta con `COUNT` |
| `vw_pueblos_territorio` | Cada pueblo con su lengua, riesgo y territorios | `LEFT JOIN` + `GROUP BY` + `GROUP_CONCAT` |
| `vw_ranking_busquedas` | Palabras más buscadas, usuarios distintos y última fecha | `COUNT`, `COUNT(DISTINCT)`, `MAX` |
| `vw_usuarios` | Cuentas **sin** contraseña | Proyección: oculta `clave_hash` y `clave_sal` |
| `vw_historial_detalle` | Cada búsqueda con su usuario y las palabras que encontró | `JOIN` + 2 `LEFT JOIN` |
| `vw_resumen_usuarios` | Por usuario: búsquedas, con resultado, palabras distintas, tasa de éxito | `LEFT JOIN` + `COUNT(DISTINCT)` + función |

**Por qué `vw_usuarios` es importante:** el usuario de MySQL del backend (`app_lenguare`) no tiene permiso sobre la tabla `Usuario`, solo sobre esta vista. Aunque el código Java tuviera un error, no podría leer las contraseñas cifradas.

---

## 4. Índices (6)

Un **índice** es una estructura ordenada (un árbol B+ en InnoDB) que permite encontrar filas sin recorrer toda la tabla, como el índice alfabético de un libro. Acelera las lecturas, pero ocupa espacio y hace un poco más lentas las escrituras, porque también hay que actualizarlo. Por eso solo se indexan las columnas por las que realmente se busca.

| Índice | Columnas | Por qué |
|---|---|---|
| `idx_palabra_escrito` | Palabra(escrito) | El buscador, el traductor, el trigger de historial y el control de duplicados buscan por la forma escrita. |
| `idx_traduccion_texto` | Traduccion(traduccion) | La pregunta más común es "¿cómo se dice sol?": filtro exacto por significado. |
| `ft_traduccion_contexto` | Traduccion(traduccion, contexto_ejemplo), **FULLTEXT** | Busca palabras sueltas dentro de los ejemplos con `MATCH … AGAINST` (consulta C13). Un `LIKE '%maíz%'` no puede usar un índice normal porque empieza con comodín. |
| `idx_historial_usuario_fecha` | Historial(id_usuario, fecha_hora), **compuesto** | "Mi historial" filtra por usuario y ordena por fecha. El índice entrega las filas ya ordenadas. |
| `idx_lengua_vitalidad` | Lengua(estado_vitalidad) | Reportes de lenguas en riesgo (vitalidad menor a X). |
| `idx_usuario_rol` | Usuario(rol) | Los triggers que protegen al último administrador cuentan `WHERE rol = 'admin'`. |

Las llaves primarias y foráneas ya tienen índice automático en InnoDB. **Cómo demostrar que se usan:** `EXPLAIN SELECT * FROM Palabra WHERE escrito = 'sua';` muestra `key: idx_palabra_escrito` (está en `demo_objetos.sql`).

---

## 5. Funciones (6)

Una **función** recibe parámetros y **devuelve un solo valor**, y se puede usar dentro de un `SELECT`. Un procedimiento, en cambio, se llama con `CALL`, puede devolver tablas completas y parámetros `OUT`, y puede manejar transacciones.

| Función | Devuelve | Para qué |
|---|---|---|
| `fn_nivel_riesgo(vitalidad)` | Texto | 0 → Extinta, <20 → Críticamente en peligro, <40 → Severamente en peligro, <60 → En peligro, <80 → Vulnerable, resto → Segura. Escala inspirada en la UNESCO. |
| `fn_total_palabras_lengua(id)` | Número | Cuenta las palabras de una lengua. |
| `fn_tasa_exito_usuario(id)` | Porcentaje | Qué porcentaje de las búsquedas del usuario encontró algo. |
| `fn_hash_clave(clave, sal)` | 64 caracteres | Cifra la contraseña (ver sección 8). |
| `fn_tiene_permiso(id, nivel)` | 1 o 0 | ¿El usuario tiene nivel `sesion`, `editor` o `admin`? |
| `fn_es_palabra_funcional(palabra)` | 1 o 0 | ¿Es "el", "la", "de", "y"…? El traductor no las busca. |

`DETERMINISTIC` significa que con los mismos datos de entrada siempre da el mismo resultado (como `fn_nivel_riesgo`). `READS SQL DATA` indica que consulta tablas.

---

## 6. Procedimientos almacenados (22)

Un **procedimiento** es un programa guardado dentro de la base. Se ejecuta con `CALL nombre(parámetros)`. Puede tener variables, `IF`, ciclos `WHILE`, transacciones y parámetros de salida (`OUT`).

### 6.1 El patrón de los procedimientos que cambian datos

```sql
CREATE PROCEDURE sp_registrar_palabra(IN p_actor INT, IN p_escrito VARCHAR(100), …, OUT p_id_palabra INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION     -- (1) si cualquier sentencia falla…
    BEGIN
        ROLLBACK;                             --     …deshace todo lo hecho
        RESIGNAL;                             --     …y relanza el mismo error
    END;

    CALL sp_verificar_permiso(p_actor, 'editor');   -- (2) ¿quién lo pide y puede?

    IF NOT EXISTS (SELECT 1 FROM Lengua WHERE id_lengua = p_id_lengua) THEN   -- (3) validar
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lengua indicada no existe';
    END IF;

    START TRANSACTION;                        -- (4) todo o nada
    INSERT INTO Palabra …;          SET p_id_palabra = LAST_INSERT_ID();
    INSERT INTO Lengua_Palabra …;
    INSERT INTO Palabra_Cate …;
    INSERT INTO Traduccion …;
    COMMIT;                                   -- (5) confirmar
END
```

1. **`EXIT HANDLER`:** si algo falla dentro del procedimiento, MySQL salta a este bloque. Hace `ROLLBACK` y con `RESIGNAL` devuelve el error original a quien llamó, con su código y mensaje.
2. **`p_actor`:** el id del usuario de la web que hace la acción. Lo pone Java a partir de la sesión; `NULL` si es anónimo.
3. **`SIGNAL SQLSTATE '45xxx'`:** lanza un error propio con un mensaje. La clase `45` es la de errores definidos por el usuario.
4. **Transacción:** las 4 inserciones forman una sola unidad. Si la cuarta falla, las tres primeras se deshacen. Esto es la **atomicidad** de ACID.
5. **`OUT p_id_palabra`:** el procedimiento devuelve el id de la palabra creada.

### 6.2 Lista completa

**Seguridad y cuentas (6)**

| Procedimiento | Transacción | Quién | Qué hace |
|---|---|---|---|
| `sp_verificar_permiso` | — | — | Lanza 45401 si no hay sesión, 45403 si el rol no alcanza |
| `sp_registrar_usuario` | Sí | Cualquiera (lector); admin para otros roles | Valida, rechaza correo repetido, genera sal y guarda el hash |
| `sp_iniciar_sesion` | — | Cualquiera | Compara el hash; devuelve el id o 45401 |
| `sp_listar_usuarios` | — | admin | Cuentas sin contraseña |
| `sp_actualizar_usuario` | Sí | admin | Cambia nombre, correo, rol o contraseña; no deja cambiar el propio rol |
| `sp_eliminar_usuario` | Sí | admin | Borra la cuenta y su historial; no deja borrarse a sí mismo |

**Contenido (7)**

| Procedimiento | Transacción | Quién | Qué hace |
|---|---|---|---|
| `sp_registrar_palabra` | Sí | editor | Palabra + Lengua_Palabra + Palabra_Cate + Traduccion (4 tablas) |
| `sp_actualizar_palabra` | Sí | editor | Corrige la forma escrita sin duplicar |
| `sp_agregar_traduccion` | Sí | editor | Otro significado para la palabra |
| `sp_eliminar_palabra` | Sí | admin | Borra traducciones y palabra; los vínculos caen por cascada |
| `sp_registrar_lengua` | Sí | editor | Lengua con nombre único y vitalidad 0–100 |
| `sp_registrar_pueblo` | Sí | editor | Pueblo_indigena + Ubicacion (2 tablas) |
| `sp_asociar_dato_cultural` | Sí | editor | Datos_culturales + Curiosidades (2 tablas) |

**Consultas, traductor e historial (9)**

| Procedimiento | Transacción | Quién | Qué hace |
|---|---|---|---|
| `sp_buscar_palabra` | — | Cualquiera | Búsqueda parcial; primero las exactas |
| `sp_equivalentes_palabra` | — | Cualquiera | La misma idea en otras lenguas |
| `sp_traducir` | — | Cualquiera | El traductor (ver 6.3) |
| `sp_traducir_coincidencias` | — | Interno | Auxiliar del traductor |
| `sp_registrar_busqueda` | Sí | sesión | Guarda la búsqueda; el trigger llena `Consulta` |
| `sp_resultados_busqueda` | — | sesión (dueño) | Lo que encontró una búsqueda propia |
| `sp_historial_usuario` | — | sesión | Mi historial |
| `sp_resumen_usuario` | — | sesión | Mi resumen y tasa de éxito |
| `sp_listar_busquedas` | — | admin | Todas las búsquedas |

### 6.3 El traductor (`sp_traducir`)

Recibe el texto, la lengua (o `NULL` para todas) y la dirección (`es`: español → lengua; `ind`: lengua → español).

1. **Separa el texto en palabras** con `REGEXP_SUBSTR` y una expresión regular que acepta letras con tildes y caracteres como ʉ. Las guarda en una **tabla temporal** (`tmp_tokens`). Máximo 40 palabras.
2. **Recorre de izquierda a derecha.** En cada posición prueba primero una frase de 3 palabras, luego de 2 ("uma kiwe" → "Madre Tierra").
3. **Si no hay frase, toma una palabra:**
   - si es un artículo o preposición ("el", "de"), la marca como funcional y no la busca;
   - busca la coincidencia exacta;
   - si no hay, prueba el singular: "lunas" → "luna", "flores" → "flor";
   - si tiene 4 letras o más, busca palabras que empiecen igual.
4. **Devuelve una tabla** con una fila por opción de traducción, agrupadas por `segmento`. Java solo convierte esas filas en JSON.

---

## 7. Triggers (8)

Un **trigger** se ejecuta solo, automáticamente, cuando ocurre un `INSERT`, `UPDATE` o `DELETE` en una tabla:
- **`BEFORE`** se ejecuta antes de guardar: puede corregir los datos (`SET NEW.correo = LOWER(...)`) o rechazarlos (`SIGNAL`).
- **`AFTER`** se ejecuta después de guardar: sirve para efectos en otras tablas.
- **`NEW`** son los datos nuevos y **`OLD`** los anteriores.

| Trigger | Cuándo | Qué hace |
|---|---|---|
| `trg_usuario_bi` | Antes de insertar un usuario | Quita espacios, correo en minúsculas, valida el formato del correo, pone la fecha de registro |
| `trg_usuario_bu` | Antes de actualizar un usuario | Lo mismo y **no deja quitar el rol al último administrador** |
| `trg_usuario_bd` | Antes de borrar un usuario | **No deja borrar al último administrador** |
| `trg_palabra_bi` | Antes de insertar una palabra | Quita espacios, rechaza vacías |
| `trg_palabra_bu` | Antes de actualizar una palabra | Igual |
| `trg_traduccion_bi` | Antes de insertar una traducción | Quita espacios, ejemplo vacío → `NULL`, rechaza traducción vacía |
| `trg_historial_bi` | Antes de insertar una búsqueda | Término en minúsculas y sin espacios; rechaza vacío; pone la fecha |
| `trg_historial_ai` | **Después** de insertar una búsqueda | Llena `Consulta` con todas las palabras que coinciden con el término |

**¿Por qué `trg_historial_ai` es AFTER y no BEFORE?** Porque necesita el `id_consulta` que MySQL asigna con `AUTO_INCREMENT` al guardar la fila, y porque `Consulta` tiene una llave foránea hacia `Historial`: la búsqueda ya debe existir.

**Ventaja de los triggers:** las reglas se cumplen aunque alguien escriba directamente en la tabla desde Workbench, sin pasar por la aplicación ni por un procedimiento.

---

## 8. Contraseñas

**Nunca se guarda la contraseña.** Se guarda un *hash*: un resultado de 64 caracteres que se calcula fácil a partir de la contraseña, pero del que no se puede volver a la contraseña.

- **Registro:** `sp_registrar_usuario` crea una **sal**: 16 bytes aleatorios con `RANDOM_BYTES(16)`, guardados como 32 caracteres hexadecimales. Luego guarda `fn_hash_clave(clave, sal)`.
- **`fn_hash_clave`:** aplica `SHA2(sal + clave, 256)` y luego repite `SHA2(hash + sal, 256)` 999 veces más.
- **Inicio de sesión:** `sp_iniciar_sesion` busca la sal del usuario, calcula el hash de lo que escribió y lo compara con el guardado.

| Pregunta | Respuesta |
|---|---|
| ¿Para qué la sal? | Dos personas con la misma contraseña quedan con hashes distintos, y no sirven tablas precalculadas de hashes ("rainbow tables"). |
| ¿Para qué 1000 vueltas? | Hacen 1000 veces más lento probar contraseñas por fuerza bruta. |
| ¿Por qué no MD5? | MD5 y SHA-1 están rotos y son muy rápidos de calcular. |
| ¿Es lo mejor posible? | Para producción se usaría bcrypt o Argon2, que están diseñados para contraseñas, pero MySQL no los trae. La idea es la misma: sal y cálculo lento. |
| ¿Y si el correo no existe? | `sp_iniciar_sesion` igual calcula un hash, para que la respuesta tarde lo mismo y no revele qué correos están registrados. El mensaje es siempre "Correo o contraseña incorrectos". |

---

## 9. Roles y permisos

### 9.1 Dos niveles

1. **Roles de MySQL:** controlan **quién se conecta** a la base y qué puede hacer con cada objeto (`GRANT`).
2. **Roles de la aplicación** (`lector`, `editor`, `admin`, en `Usuario.rol`): controlan **qué puede hacer cada persona en el sitio web**. Los revisa `sp_verificar_permiso`.

### 9.2 Roles de MySQL (`04_roles.sql`)

| Rol | Usuario(s) | Puede |
|---|---|---|
| `rol_admin` | `admin_lenguare` | Todo en el esquema `lenguare` |
| `rol_aplicacion` | `app_lenguare` (backend) | `SELECT` sobre el contenido y `vw_usuarios`, `EXECUTE` sobre las rutinas. **Nada de `INSERT`, `UPDATE` ni `DELETE`.** Sin acceso a `Usuario`, `Historial` ni `Consulta` |
| `rol_editor` | `linguista_ana`, `linguista_jose` | Leer el contenido y ejecutar los procedimientos de registro de contenido |
| `rol_consultor` | `consultor_web`, `consultor_invitado` | Vistas públicas, búsqueda, traductor y procedimientos de cuenta |

- **`CREATE ROLE` / `GRANT … TO rol` / `GRANT rol TO usuario`:** los permisos se dan al rol y el rol al usuario. Si cambia el rol, cambia para todos sus usuarios.
- **`SET DEFAULT ROLE ALL`:** en MySQL 8 un rol concedido no se activa solo al conectarse. Esta línea lo deja activo por defecto.

### 9.3 Si el backend no puede escribir, ¿cómo guarda datos?

Con **`SQL SECURITY DEFINER`**, el comportamiento por defecto de los procedimientos: se ejecutan con los permisos de quien los **creó** (root), no de quien los llama. El backend solo tiene permiso de **ejecutar** el procedimiento; adentro, el procedimiento sí puede insertar.

Así, la única puerta para cambiar datos es un procedimiento, y todo procedimiento valida y revisa permisos antes de escribir.

---

## 10. Recorrido completo de tres acciones

**Iniciar sesión**

1. El navegador envía `POST /api/auth/login` con `{correo, clave}`.
2. `AuthController` ejecuta `CALL sp_iniciar_sesion(correo, clave, @id)`.
3. MySQL normaliza el correo, calcula el hash y lo compara. Si no coincide: `SIGNAL 45401`, y la API responde 401 "Correo o contraseña incorrectos".
4. Si coincide, Java guarda el id en la sesión (cookie `LENGUARE_SESION`) y lee el nombre y el rol desde `vw_usuarios`.

**Agregar una palabra (editor)**

1. `POST /api/palabras` con la cookie.
2. `SesionUsuario` lee la cookie y sabe que es Andrés (id 2).
3. `CALL sp_registrar_palabra(2, 'escrito', idLengua, idCategoria, 'traducción', 'ejemplo', @id)`.
4. MySQL:
   - `sp_verificar_permiso(2, 'editor')`: Andrés es editor, sigue;
   - valida la lengua, la categoría y los duplicados;
   - abre la transacción e inserta en 4 tablas;
   - los triggers `trg_palabra_bi` y `trg_traduccion_bi` limpian los espacios;
   - hace `COMMIT`.
5. La API responde 201 con la palabra. Si era un lector: 403. Si estaba repetida: 409 y `ROLLBACK`.

**Buscar con sesión iniciada**

1. `POST /api/busquedas {termino: "  SOL "}`.
2. `CALL sp_registrar_busqueda(4, '  SOL ', @id, @n)`.
3. `trg_historial_bi` deja el término como "sol" y pone la fecha.
4. `INSERT` en `Historial`. Luego `trg_historial_ai` inserta en `Consulta` las 7 palabras que significan "sol".
5. El procedimiento cuenta las filas de `Consulta`: `@n = 7`.
6. Java llama a `sp_resultados_busqueda` para mostrar las 7 palabras.

---

## 11. Docker explicado

### 11.1 Conceptos

| Concepto | Qué es | En Lenguare |
|---|---|---|
| **Imagen** | Plantilla de solo lectura con un sistema y un programa listos | `mysql:8.4` (oficial) y la imagen de la API que construimos |
| **Contenedor** | Una imagen en ejecución, aislada del resto del PC | `lenguare-db` y `lenguare-api` |
| **Volumen** | Carpeta administrada por Docker que sobrevive cuando el contenedor se borra | `lenguare-data`, montado en `/var/lib/mysql` |
| **Puerto publicado** | Conecta un puerto del PC con uno del contenedor | `3307 → 3306` (MySQL), `8080 → 8080` (API) |
| **Red** | Compose crea una red interna donde cada servicio se llama por su nombre | La API se conecta a `db:3306` |
| **Docker Compose** | Archivo YAML que describe varios contenedores y los levanta con un comando | `docker-compose.yml` |

### 11.2 El archivo `docker-compose.yml`, parte por parte

```yaml
services:
  db:
    image: mysql:8.4                        # imagen oficial de MySQL
    container_name: lenguare-db
    environment:
      MYSQL_ROOT_PASSWORD: Root#Lenguare2026  # contraseña de root (de prueba)
      TZ: America/Bogota                    # hora de Colombia para NOW()
    command:                                # opciones del servidor
      - --character-set-server=utf8mb4
      - --collation-server=utf8mb4_0900_ai_ci
    ports:
      - "3307:3306"                         # PC:3307 → contenedor:3306
    volumes:
      - ./database:/docker-entrypoint-initdb.d:ro   # scripts de arranque (solo lectura)
      - lenguare-data:/var/lib/mysql                # datos persistentes
    healthcheck:                            # ¿la base ya está lista?
      test: mysql -h 127.0.0.1 -uapp_lenguare … -e 'SELECT 1 FROM lenguare.Palabra LIMIT 1'
      interval: 5s
      retries: 30
  api:
    build: ./backend                        # se construye con backend/Dockerfile
    depends_on:
      db:
        condition: service_healthy          # espera a que la base esté sana
    environment:
      DB_URL: jdbc:mysql://db:3306/lenguare?…   # "db" es el nombre del servicio
      DB_USER: app_lenguare
    ports:
      - "8080:8080"
volumes:
  lenguare-data:
```

- **¿Por qué 3307?** Si alguien ya tiene MySQL instalado en el PC, ese usa el 3306 y habría conflicto. Dentro de Docker sigue siendo 3306.
- **Scripts de arranque:** la imagen de MySQL, al arrancar con el volumen vacío, ejecuta en orden alfabético los `.sql` de `/docker-entrypoint-initdb.d`. Por eso los archivos se llaman `01_`, `02_`, `03_` y `04_`. La subcarpeta `consultas/` se ignora.
- **Solo la primera vez:** si el volumen ya tiene datos, los scripts no se vuelven a ejecutar. Para aplicar un cambio en los `.sql` hay que borrar el volumen con `docker compose down -v`.
- **Healthcheck:** mientras MySQL corre los scripts no acepta conexiones TCP, así que el chequeo falla. Cuando termina, `app_lenguare` (creado en `04_roles.sql`) puede leer `Palabra` y el contenedor pasa a `healthy`. Si fallara un script, nunca quedaría sano.
- **`depends_on` con `service_healthy`:** la API no arranca hasta que la base está lista. Así no falla al conectarse.

### 11.3 El `Dockerfile` de la API (dos etapas)

```dockerfile
FROM maven:3.9-eclipse-temurin-21 AS build   # etapa 1: imagen grande con Maven y JDK
COPY pom.xml . ; RUN mvn dependency:go-offline   # descarga dependencias (queda en caché)
COPY src ./src ; RUN mvn package -DskipTests     # compila el .jar

FROM eclipse-temurin:21-jre                  # etapa 2: solo el entorno de ejecución de Java
COPY --from=build /app/target/lenguare-api.jar app.jar
ENTRYPOINT ["java", "-jar", "app.jar"]
```

La imagen final no trae Maven ni el código fuente: es más liviana y segura. Copiar primero `pom.xml` permite que Docker reutilice la capa de dependencias si solo cambia el código.

### 11.4 Comandos que hay que saber

| Comando | Para qué |
|---|---|
| `docker compose up --build -d` | Construye y levanta todo en segundo plano |
| `docker compose ps` | Ver si los contenedores están `running` y `healthy` |
| `docker compose logs -f db` / `api` | Ver los mensajes de cada contenedor |
| `docker compose down` | Apagar y borrar los contenedores (los datos quedan en el volumen) |
| `docker compose down -v` | Lo mismo y además borrar el volumen: la base vuelve a los datos iniciales |
| `docker exec -it lenguare-db mysql -uroot -p lenguare` | Entrar a la consola de MySQL del contenedor |
| `docker volume ls` | Ver los volúmenes (`lenguare_lenguare-data`) |

### 11.5 Problemas comunes

| Síntoma | Causa | Solución |
|---|---|---|
| `failed to connect to the docker API` | Docker Desktop está cerrado | Abrir Docker Desktop y esperar a que diga *Engine running* |
| `port is already allocated` | Otro programa usa el 8080 o el 3307 | Cerrarlo o cambiar el puerto del PC en `ports` |
| Cambié un `.sql` y no se nota | Los scripts solo corren con el volumen vacío | `docker compose down -v` y luego `up -d` |
| Cambié el sitio o Java y no se nota | La imagen de la API no se reconstruyó | `docker compose up --build -d` |

### 11.6 Conectarse con MySQL Workbench

Host `127.0.0.1`, puerto `3307`, usuario `admin_lenguare`, contraseña `Admin#Lenguare2026`. Para la demostración se puede abrir `database/consultas/demo_objetos.sql` y ejecutarlo bloque por bloque.

---

## 12. Demostración en vivo (lista de verificación)

Antes de la exposición:
1. Abrir Docker Desktop.
2. `docker compose down -v` y `docker compose up --build -d` para empezar con datos limpios.
3. Esperar `docker compose ps` → `healthy`.
4. Abrir http://localhost:8080 y Workbench conectado al puerto 3307.

Durante la demostración:
1. **Web:** buscar "agua" sin sesión → 8 resultados.
2. **Web:** traductor, escribir "el sol y la luna" → "el", "y" y "la" quedan igual (palabras funcionales); "sol" y "luna" se traducen.
3. **Web:** ingresar como `andres.rojas@example.com` / `Lenguare2026` y agregar una palabra.
4. **Workbench:** `SELECT * FROM vw_diccionario WHERE escrito = '…'` → ya aparece, con los espacios limpiados por el trigger.
5. **Workbench:** `CALL sp_registrar_palabra(4, 'x', 1, 1, 'y', NULL, @x);` → error 45403 (un lector no puede).
6. **Workbench:** `UPDATE Usuario SET rol = 'lector' WHERE id_usuario = 1;` → error "Debe quedar al menos un administrador".
7. **Workbench:** `EXPLAIN SELECT * FROM Palabra WHERE escrito = 'sua';` → usa `idx_palabra_escrito`.
8. **Workbench:** `SELECT clave_hash, clave_sal FROM Usuario LIMIT 2;` → la contraseña no se ve.

---

## 13. Preguntas probables del profesor

**1. ¿Por qué pusieron toda la lógica en la base de datos?**
Porque así las reglas se cumplen para cualquier cliente: la web, Workbench o una futura app. Además, el backend no tiene permisos de escritura, entonces un error en Java no puede saltarse una validación. Es la idea de la materia: que la base de datos proteja la integridad de sus propios datos.

**2. ¿Qué hace exactamente Java entonces?**
Cuatro cosas: recibe las peticiones HTTP, guarda en la sesión el id del usuario que inició sesión, llama a los procedimientos pasando ese id y convierte los errores de MySQL en códigos HTTP. También sirve las páginas web. Usa JPA/Hibernate como ORM para leer tablas y vistas y para llamar procedimientos (`StoredProcedureQuery`).

**3. ¿Qué pasa si falla la tercera inserción de `sp_registrar_palabra`?**
El `EXIT HANDLER FOR SQLEXCEPTION` captura el error, hace `ROLLBACK` (se deshacen las dos primeras inserciones) y `RESIGNAL` devuelve el error. No queda una palabra sin traducción ni sin lengua.

**4. ¿Diferencia entre procedimiento y función?**
La función devuelve un solo valor y se usa dentro de un `SELECT` (`SELECT fn_nivel_riesgo(35)`). El procedimiento se llama con `CALL`, puede devolver tablas y parámetros `OUT`, y puede manejar transacciones.

**5. ¿Diferencia entre vista y tabla?**
La tabla guarda datos. La vista es una consulta guardada que no guarda datos: se calcula cada vez que se consulta. MySQL no tiene vistas materializadas.

**6. ¿Por qué eligieron esos índices y no otros?**
Porque son las columnas por las que se busca: forma escrita, significado, historial por usuario y fecha, vitalidad y rol. Indexar todo haría más lentas las escrituras y ocuparía espacio sin beneficio. Se puede demostrar con `EXPLAIN`.

**7. ¿Qué es un índice FULLTEXT?**
Un índice que divide el texto en palabras, como el índice de un buscador. Permite `MATCH(...) AGAINST('maíz')` para encontrar una palabra dentro de un texto largo, cosa que un `LIKE '%maíz%'` hace recorriendo toda la tabla.

**8. ¿Por qué el índice del historial es compuesto?**
Porque la consulta filtra por `id_usuario` y ordena por `fecha_hora`. Con el índice (id_usuario, fecha_hora) MySQL encuentra las filas del usuario ya ordenadas por fecha. El orden de las columnas importa: primero la del filtro de igualdad.

**9. ¿BEFORE o AFTER? ¿Por qué `trg_historial_ai` es AFTER?**
`BEFORE` sirve para corregir o rechazar datos antes de guardarlos. `trg_historial_ai` es `AFTER` porque necesita el `id_consulta` generado por `AUTO_INCREMENT` y porque `Consulta` apunta con llave foránea a una búsqueda que ya debe existir.

**10. ¿Cómo guardan las contraseñas?**
Como hash SHA-256 con sal aleatoria por usuario y 1000 vueltas, calculado dentro de MySQL con `fn_hash_clave`. Ver la sección 8.

**11. ¿Cómo hace el backend para insertar si no tiene permiso de `INSERT`?**
Los procedimientos son `SQL SECURITY DEFINER`: se ejecutan con los permisos de quien los creó. El backend solo puede ejecutarlos, y adentro está toda la validación.

**12. ¿Qué impide que alguien llame `CALL sp_eliminar_palabra(1, 5)` haciéndose pasar por el admin?**
Solo pueden ejecutar procedimientos los usuarios de MySQL con permiso `EXECUTE`: el backend y el personal interno. El backend toma el `p_actor` de la sesión ya verificada con contraseña, nunca de lo que envía el navegador. Es una limitación conocida: un usuario de MySQL con `EXECUTE` podría pasar otro id. En un sistema real se agregaría una tabla de sesiones con tokens que la base valide.

**13. ¿Qué pasa si borran un usuario?**
`sp_eliminar_usuario` lo borra y, por `ON DELETE CASCADE`, se borra su historial y, en cascada, las filas de `Consulta`. Si es el último administrador, `trg_usuario_bd` lo impide.

**14. ¿Qué es `SIGNAL SQLSTATE '45403'`?**
Es la forma de lanzar un error propio en MySQL. La clase `45` está reservada para errores definidos por el usuario. Usamos los tres últimos dígitos igual al código HTTP para que Java solo tenga que traducirlo: 45403 → 403 Prohibido.

**15. ¿Por qué `utf8mb4_0900_ai_ci`?**
`utf8mb4` guarda cualquier carácter Unicode (ʉ, ꞌ, ɕ). `ai_ci` ignora tildes y mayúsculas al comparar, porque los usuarios escriben "maiz" o "SOL". Para detectar palabras repetidas usamos comparación binaria, porque en lenguas tonales la tilde cambia la palabra.

**16. ¿La base está normalizada?**
Sí, en tercera forma normal. Las relaciones N:M están en tablas puente, no hay listas en una columna y cada atributo depende solo de la llave de su tabla.

**17. ¿Por qué una tabla puente tiene llave primaria compuesta?**
Porque lo que identifica un vínculo es la pareja (pueblo, región). La llave compuesta impide guardar dos veces el mismo vínculo y no necesita un id extra.

**18. ¿Qué es ACID?**
- **Atomicidad:** la transacción se hace completa o no se hace.
- **Consistencia:** respeta todas las restricciones.
- **Aislamiento:** las transacciones simultáneas no se ven a medias.
- **Durabilidad:** lo confirmado no se pierde.

InnoDB, el motor que usamos, cumple ACID.

**19. Si dos editores registran la misma palabra al mismo tiempo, ¿qué pasa?**
El procedimiento revisa duplicados antes de insertar. Dos transacciones exactamente simultáneas podrían pasar las dos esa revisión, porque el duplicado se mide entre dos tablas y no hay un `UNIQUE` que lo cubra. Se resolvería con un bloqueo (`SELECT … FOR UPDATE` sobre la lengua) o guardando la lengua en `Palabra` con un `UNIQUE (id_lengua, escrito)`.

**20. ¿Qué diferencia hay entre una imagen y un contenedor?**
La imagen es la plantilla (como una clase); el contenedor es una instancia en ejecución (como un objeto). De una imagen se pueden crear varios contenedores.

**21. ¿Dónde quedan los datos si apago Docker?**
En el volumen `lenguare-data`. Sobreviven a `docker compose down` y a reiniciar el PC. Solo se pierden con `docker compose down -v`.

**22. ¿Cómo se crea la base dentro del contenedor?**
La imagen oficial de MySQL ejecuta los `.sql` de `/docker-entrypoint-initdb.d` la primera vez que el volumen está vacío, en orden alfabético. Montamos ahí la carpeta `database/`.

**23. ¿Cómo sabe la API dónde está la base?**
Por la variable `DB_URL=jdbc:mysql://db:3306/lenguare`. Compose crea una red interna donde el servicio `db` se resuelve por su nombre. Desde el PC se entra por `localhost:3307`.

**24. ¿Para qué sirve el healthcheck?**
Para que la API no arranque antes de que la base termine de cargar los scripts. El chequeo solo pasa cuando `app_lenguare` puede leer `Palabra`, lo que ocurre al final del último script.

**25. ¿Cuál es el ORM y cómo se usa?**
Spring Data JPA con Hibernate. Las entidades (`@Entity`) mapean tablas y vistas y son de solo lectura (`@Immutable`). Los repositorios hacen las lecturas simples. Las escrituras se hacen llamando procedimientos con `StoredProcedureQuery`, que también es parte de JPA.

**26. ¿Cómo probaron que todo funciona?**
Con `pruebas/probar-api.ps1`, que corre 53 pruebas sobre todas las rutas, permisos y errores, y con `database/consultas/demo_objetos.sql`, que muestra cada objeto en Workbench. También se revisó el sitio en el navegador sin errores en la consola.

---

## 14. Glosario rápido

| Término | Significado |
|---|---|
| PK / FK | Llave primaria / llave foránea |
| N:M | Relación muchos a muchos; necesita tabla puente |
| Vista | Consulta guardada con nombre; no guarda datos |
| Índice | Estructura que acelera las búsquedas por una columna |
| Procedimiento (SP) | Programa guardado en la base; se llama con `CALL` |
| Función | Rutina que devuelve un valor; se usa en `SELECT` |
| Trigger | Código que se ejecuta solo al insertar, actualizar o borrar |
| Transacción | Grupo de operaciones que se hacen todas o ninguna |
| `ROLLBACK` / `COMMIT` | Deshacer / confirmar una transacción |
| `SIGNAL` / `RESIGNAL` | Lanzar un error / relanzar el error capturado |
| `DEFINER` | El procedimiento corre con los permisos de su creador |
| Hash y sal | Resultado irreversible de cifrar / valor aleatorio que se mezcla con la contraseña |
| ORM | Mapea tablas a clases (aquí: Hibernate vía JPA) |
| Contenedor / imagen / volumen | Programa aislado en ejecución / su plantilla / su almacenamiento persistente |
