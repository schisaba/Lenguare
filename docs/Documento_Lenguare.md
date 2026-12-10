# Lenguare: base de datos de lenguas indígenas de Colombia

**Proyecto final de Bases de Datos, Universidad Nacional de Colombia, semestre 2026-II**
Profesor: David Julián Bustos Cortés

**Integrantes:** Sebastian Chisaba Cruz, Jeronimo Pascuas Barroso y Ariadna Valentina Ramirez Santeliz

Repositorio: https://github.com/schisaba/Lenguare

---

## 1. Introducción

Colombia tiene más de 65 lenguas nativas. Varias están en riesgo, y el muisca, lengua de los pueblos del altiplano cundiboyacense, se extinguió en el siglo XVIII. Gran parte del vocabulario de estas lenguas está disperso en diccionarios coloniales, cartillas escolares y documentos académicos difíciles de consultar.

**Lenguare** propone una base de datos relacional que reúne ese conocimiento en un solo lugar: palabras, traducciones al español, categorías gramaticales, pueblos indígenas, territorios y rasgos culturales. También registra las búsquedas de los usuarios para saber qué vocabulario interesa y cuál falta documentar.

El sistema se implementa en MySQL 8.4 y **toda la lógica del programa vive en la base de datos**:
- los permisos de cada usuario;
- el cifrado y la verificación de contraseñas;
- la validación y limpieza de los datos;
- las altas que tocan varias tablas, con transacciones;
- el traductor;
- el historial de búsquedas.

Para eso usa 7 vistas, 6 índices, 22 procedimientos almacenados, 6 funciones, 8 triggers y 4 roles. Una API REST en Java con Spring Boot y Spring Data JPA (Hibernate) solo recibe las peticiones HTTP, recuerda quién inició sesión y llama a esos objetos.

Sobre la API funciona un **sitio web de diccionario virtual**. Tiene buscador, diccionario A–Z por lengua, fichas de palabra, traductor español ↔ lengua, páginas de lenguas y pueblos, y cuentas de usuario con inicio de sesión. Su diseño se inspiró en diccionarios en línea de lenguas indígenas como Living Dictionaries y el Gran Diccionario Náhuatl. Todo se ejecuta en contenedores Docker.

## 2. Descripción del negocio

### 2.1 Problema y objetivo

Una plataforma educativa quiere ofrecer un diccionario de lenguas indígenas colombianas. Lo usan estudiantes, docentes y personas interesadas en la diversidad lingüística. La plataforma necesita:

- Consultar cómo se dice un concepto ("sol", "agua") en distintas lenguas.
- Saber qué pueblo habla cada lengua, dónde vive y qué tan viva está la lengua.
- Conocer rasgos culturales de cada pueblo.
- Registrar qué buscan los usuarios para orientar la documentación de nuevas palabras.

### 2.2 Reglas de negocio

1. Una **lengua** tiene un nombre único, una familia lingüística y un **estado de vitalidad** entre 0 (extinta) y 100 (segura).
2. Un **pueblo indígena** habla una lengua principal. Una lengua puede ser hablada por varios pueblos, como el emberá, que hablan los emberá chamí y los emberá katío.
3. Un pueblo habita en una o varias **regiones**, y en una región pueden convivir varios pueblos (N:M, tabla `Ubicacion`).
4. Un **dato cultural** describe una costumbre y puede ser compartido por varios pueblos (N:M, tabla `Curiosidades`). Por ejemplo, el Carnaval del Perdón es compartido por los pueblos kamëntšá e inga.
5. Una **palabra** pertenece a una o más lenguas (N:M, `Lengua_Palabra`) y a una o más **categorías gramaticales** (N:M, `Palabra_Cate`).
6. Toda palabra tiene al menos una **traducción al español**, con un contexto o ejemplo de uso opcional. Una palabra puede tener varias traducciones: *sua* (muisca) significa "sol" y "día".
7. Un **usuario** se identifica por un correo único y entra al sitio con una contraseña. La base guarda solo un hash SHA-256 con sal, nunca la contraseña. Siempre debe existir al menos un administrador. Cada usuario tiene un rol en la aplicación:
   - **lector:** busca, traduce y consulta su historial;
   - **editor:** además agrega y corrige contenido;
   - **admin:** además borra y administra usuarios.

   Cada búsqueda de un usuario con sesión queda en el **historial** con fecha y hora exactas. El sistema vincula automáticamente la búsqueda con las palabras encontradas (N:M, `Consulta`).
8. No se almacenan imágenes ni audio: el alcance es texto y datos estructurados.

### 2.3 Fuentes de los datos de prueba

| Dato | Fuente |
|---|---|
| Vocabulario muisca | Wikipedia, artículos "Idioma muisca" y "Muisca language" |
| Vocabulario wayuunaiki | Wikipedia, "Idioma wayú" y "Wayuu language"; Radio Nacional de Colombia, "Vocabulario wayuunaiki" |
| Vocabulario namtrik | Wikipedia, "Guambiano language" y "Lenguas barbacoanas"; Living Dictionaries, "Namtrik de Totoró" |
| Vocabulario kamëntšá | Wikipedia, "Kamëntšá language" (tabla de Huber y Reed, 1992; transcripción fonética) |
| Vocabulario tikuna | Wikipedia, "Ticuna language" e "Idioma ticuna" |
| Vocabulario inga | Cultural Survival, "Cuentos cortos en inga y kichwa para niñas y niños" |
| Vocabulario emberá | Wikipedia, "Emberá languages" y "Lenguas chocó": numerales catío y formas reconstruidas del proto-emberá (Constenla y Margery, 1991), marcadas así en cada palabra |
| Vocabulario ikʉ y sikuani | Wikipedia, "Arhuaco language", "Guahibo language" y "Lenguas guahibanas" |
| Vocabulario nasa yuwe | Centro Nacional de Memoria Histórica, "Resguardo Kwe'sx Yu Kiwe. Nuestra agua y nuestra tierra"; artículos académicos sobre *Uma Kiwe* (Madre Tierra); Wiktionary, "Appendix:Páez word list", tomado de González de Pérez (2000), *Lenguas indígenas de Colombia: una visión descriptiva*, Instituto Caro y Cuervo (transcripción fonológica) |
| Población wayuu, nasa y arhuaca | DANE, Censo Nacional de Población y Vivienda 2018 |
| Estado de vitalidad | Puntaje estimado por el equipo a partir de la clasificación de la UNESCO y del número de hablantes |

Los usuarios y su historial de búsquedas son ficticios.

### 2.4 Decisiones de diseño

- `Sintaxis` se reemplazó por `Categoria_gramatical`, porque las reglas gramaticales abstractas son difíciles de modelar en SQL.
- `Significado` se integró en `Traduccion` (`traduccion` y `contexto_ejemplo`).
- `Riesgo_desaparicion` pasó a ser el atributo numérico `estado_vitalidad`, validado con `CHECK` entre 0 y 100.
- Las tablas puente no tienen `AUTO_INCREMENT`: usan llave primaria compuesta y `ON DELETE CASCADE`.
- `Historial.fecha_hora` es `DATETIME` para conservar la hora exacta.
- `Usuario.correo` y `Lengua.nombre_lengua` son `UNIQUE`.
- `Usuario.clave_hash` (`CHAR(64)`) guarda el hash de la contraseña y `Usuario.clave_sal` (`CHAR(32)`) una sal aleatoria distinta por usuario. Los calcula la función `fn_hash_clave` dentro de MySQL. `Usuario.rol` se valida con `CHECK (rol IN ('lector', 'editor', 'admin'))`.
- Borrar un usuario borra su historial (`ON DELETE CASCADE` en `Historial`).
- Cada traducción guarda **un solo significado** por fila, de modo que la búsqueda exacta por significado funcione.
- La base usa `utf8mb4` con la intercalación `utf8mb4_0900_ai_ci`: buscar "maiz" encuentra "maíz", y se pueden guardar caracteres como ʉ, ꞌ o ɕ.

## 3. Modelo relacional

![Modelo entidad-relación de Lenguare](diagramas/modelo-er.png)

El diagrama está en `docs/diagramas/modelo-er.svg` (y `.png`). También se puede generar en MySQL Workbench con **Database → Reverse Engineer** sobre el esquema `lenguare`. Este es el mismo modelo en notación Mermaid:

```mermaid
erDiagram
    Region ||--o{ Ubicacion : ""
    Pueblo_indigena ||--o{ Ubicacion : ""
    Lengua ||--o{ Pueblo_indigena : "habla"
    Pueblo_indigena ||--o{ Curiosidades : ""
    Datos_culturales ||--o{ Curiosidades : ""
    Lengua ||--o{ Lengua_Palabra : ""
    Palabra ||--o{ Lengua_Palabra : ""
    Palabra ||--o{ Palabra_Cate : ""
    Categoria_gramatical ||--o{ Palabra_Cate : ""
    Palabra ||--|{ Traduccion : "se traduce"
    Usuario ||--o{ Historial : "busca"
    Historial ||--o{ Consulta : ""
    Palabra ||--o{ Consulta : ""

    Region {
        int id_region PK
        varchar nombre_region
        varchar departamento
    }
    Lengua {
        int id_lengua PK
        varchar nombre_lengua UK
        varchar familia_linguistica
        int estado_vitalidad
    }
    Pueblo_indigena {
        int id_pueblo PK
        varchar nombre_pueblo
        varchar autodenominacion
        int poblacion_estimada
        int estado_vitalidad
        int id_lengua FK
    }
    Datos_culturales {
        int id_dato PK
        varchar tipo_dato
        varchar descripcion
    }
    Palabra {
        int id_palabra PK
        varchar escrito
    }
    Traduccion {
        int id_traduccion PK
        varchar contexto_ejemplo
        varchar traduccion
        int id_palabra FK
    }
    Categoria_gramatical {
        int id_categoria PK
        varchar nombre_categoria
        varchar abreviatura
    }
    Usuario {
        int id_usuario PK
        varchar nombre
        varchar correo UK
        char clave_hash
        char clave_sal
        varchar rol
        date fecha_registro
    }
    Historial {
        int id_consulta PK
        datetime fecha_hora
        varchar termino_buscado
        int id_usuario FK
    }
    Ubicacion {
        int id_region PK,FK
        int id_pueblo PK,FK
    }
    Curiosidades {
        int id_pueblo PK,FK
        int id_dato PK,FK
    }
    Lengua_Palabra {
        int id_lengua PK,FK
        int id_palabra PK,FK
    }
    Palabra_Cate {
        int id_palabra PK,FK
        int id_categoria PK,FK
    }
    Consulta {
        int id_palabra PK,FK
        int id_consulta PK,FK
    }
```

**Resumen:** 14 tablas. Nueve son principales y cinco son intermedias (N:M): `Ubicacion`, `Curiosidades`, `Lengua_Palabra`, `Palabra_Cate` y `Consulta`.

| Tabla | Registros de prueba |
|---|---|
| Region | 17 |
| Lengua | 10 |
| Pueblo_indigena | 11 |
| Datos_culturales | 14 |
| Palabra | 311 |
| Traduccion | 324 |
| Categoria_gramatical | 12 |
| Usuario | 10 |
| Historial | 16 |

## 4. Matriz de perfiles (roles y permisos)

Hay dos niveles de permisos, y los dos se controlan dentro de MySQL:

- **Roles de MySQL:** quién se conecta a la base y qué puede hacer con cada objeto (`database/04_roles.sql`).
- **Roles de la aplicación web** (`lector`, `editor`, `admin`, columna `Usuario.rol`): qué puede hacer cada persona en el sitio. Los revisa el procedimiento `sp_verificar_permiso` dentro de cada procedimiento que cambia datos.

### 4.1 Roles de MySQL

S = SELECT, I = INSERT, U = UPDATE, D = DELETE, E = EXECUTE, — = sin acceso.

| Objeto | rol_admin | rol_editor | rol_consultor | rol_aplicacion |
|---|---|---|---|---|
| Tablas de contenido: Region, Lengua, Pueblo_indigena, Datos_culturales, Palabra, Traduccion, Categoria_gramatical y sus tablas puente | S I U D | S | — | S |
| Usuario, Historial, Consulta | S I U D | — | — | — |
| `vw_diccionario`, `vw_estado_lenguas`, `vw_pueblos_territorio`, `vw_ranking_busquedas` | S | S | S | S |
| `vw_usuarios` (usuarios sin contraseña) | S | — | — | S |
| `vw_historial_detalle`, `vw_resumen_usuarios` | S | — | — | — |
| Procedimientos de contenido: `sp_registrar_palabra`, `sp_actualizar_palabra`, `sp_agregar_traduccion`, `sp_registrar_lengua`, `sp_registrar_pueblo`, `sp_asociar_dato_cultural` | E | E | — | E |
| Consulta pública: `sp_buscar_palabra`, `sp_equivalentes_palabra`, `sp_traducir` | E | E | E | E |
| Cuenta: `sp_registrar_usuario`, `sp_iniciar_sesion`, `sp_registrar_busqueda`, `sp_resultados_busqueda`, `sp_historial_usuario`, `sp_resumen_usuario` | E | — | E | E |
| Administración: `sp_eliminar_palabra`, `sp_listar_usuarios`, `sp_actualizar_usuario`, `sp_eliminar_usuario`, `sp_listar_busquedas` | E | — | — | E |
| `fn_nivel_riesgo` | E | E | E | E |
| `fn_total_palabras_lengua` | E | E | — | E |
| Demás funciones | E | — | — | E |
| Crear o alterar tablas, vistas, rutinas, índices y triggers | Sí | — | — | — |

| Usuario MySQL | Rol | Quién es |
|---|---|---|
| `admin_lenguare` | rol_admin | Administrador de la base |
| `app_lenguare` | rol_aplicacion | Backend Spring Boot |
| `linguista_ana`, `linguista_jose` | rol_editor | Lingüistas que documentan vocabulario desde Workbench |
| `consultor_web`, `consultor_invitado` | rol_consultor | Acceso público de solo consulta |

Dos decisiones de seguridad importantes:

- **El backend no puede escribir en ninguna tabla.** `rol_aplicacion` solo tiene `SELECT` sobre el contenido y `EXECUTE` sobre las rutinas. La única forma de cambiar datos es llamar a un procedimiento. Los procedimientos se ejecutan con los privilegios de quien los creó (`SQL SECURITY DEFINER`), validan los datos y revisan los permisos.
- **El backend no puede leer las contraseñas.** No tiene permiso sobre la tabla `Usuario`: lee las cuentas a través de la vista `vw_usuarios`, que no incluye `clave_hash` ni `clave_sal`.

### 4.2 Perfiles de la aplicación web

Cada procedimiento que cambia datos recibe como primer parámetro `p_actor`, el id del usuario de la web que hace la acción (`NULL` si no inició sesión). Lo primero que hace es `CALL sp_verificar_permiso(p_actor, nivel)`:

| Acción en el sitio | Anónimo | lector | editor | admin | Nivel que pide la BD |
|---|---|---|---|---|---|
| Buscar, ver diccionario, fichas, lenguas, pueblos y traductor | Sí | Sí | Sí | Sí | ninguno |
| Crear cuenta de lector, iniciar y cerrar sesión | Sí | Sí | Sí | Sí | ninguno |
| Guardar búsquedas, ver mi historial y mi resumen | — | Sí | Sí | Sí | `sesion` |
| Agregar y corregir palabras, traducciones, lenguas, pueblos y datos culturales | — | — | Sí | Sí | `editor` |
| Eliminar palabras, administrar usuarios, ver todas las búsquedas | — | — | — | Sí | `admin` |

La sesión del navegador solo guarda el id del usuario. El rol se lee de la base en cada llamada, así que un cambio de rol se aplica de inmediato.

### 4.3 Códigos de error

Los procedimientos y triggers detienen una operación con `SIGNAL SQLSTATE`. Los tres últimos dígitos del código coinciden con la respuesta HTTP que devuelve la API, y el mensaje que ve el usuario es el de la base de datos:

| SQLSTATE | HTTP | Significado | Ejemplo |
|---|---|---|---|
| `45000` | 400 | Dato inválido | Contraseña de menos de 8 caracteres |
| `45401` | 401 | Falta iniciar sesión o la contraseña es incorrecta | Agregar una palabra sin sesión |
| `45403` | 403 | El rol no tiene permiso | Un lector intenta agregar una palabra |
| `45404` | 404 | El registro no existe | Borrar una palabra que no existe |
| `45409` | 409 | Conflicto con una regla de negocio | Palabra repetida; quitar el último administrador |

## 5. Consultas en álgebra relacional

Notación: σ selección, π proyección, ⋈ reunión natural, ⟕ reunión externa izquierda, γ agrupación, ∩ intersección, − diferencia, ÷ división.

**C1. Diccionario muisca**
π<sub>escrito, nombre_categoria, traduccion, contexto_ejemplo</sub>( σ<sub>nombre_lengua='Muisca (Muysccubun)'</sub>(Lengua) ⋈ Lengua_Palabra ⋈ Palabra ⋈ Palabra_Cate ⋈ Categoria_gramatical ⋈ Traduccion )

**C2. Pueblos que habitan en el Cauca**
π<sub>nombre_pueblo, nombre_lengua, nombre_region, departamento</sub>( Lengua ⋈ Pueblo_indigena ⋈ Ubicacion ⋈ σ<sub>departamento='Cauca'</sub>(Region) )

**C3. Cómo se dice "sol" en cada lengua**
π<sub>nombre_lengua, escrito</sub>( σ<sub>traduccion='sol'</sub>(Traduccion) ⋈ Palabra ⋈ Lengua_Palabra ⋈ Lengua )

**C4. Palabras por lengua**
γ<sub>id_lengua, nombre_lengua, estado_vitalidad; COUNT(id_palabra)→total_palabras</sub>( Lengua ⟕ Lengua_Palabra )

**C5. Familias con más de una lengua**
σ<sub>lenguas>1</sub>( γ<sub>familia_linguistica; COUNT(*)→lenguas, AVG(estado_vitalidad)→promedio</sub>(Lengua) )

**C6. Actividad de búsqueda por usuario**
γ<sub>id_usuario, nombre; COUNT(DISTINCT Historial.id_consulta)→busquedas, COUNT(DISTINCT Consulta.id_consulta)→con_resultado</sub>( Usuario ⟕ Historial ⟕ Consulta )

**C7. Lenguas vivas en riesgo o de la familia chibcha (AND, OR, NOT)**
π<sub>nombre_lengua, familia_linguistica, estado_vitalidad</sub>( σ<sub>(estado_vitalidad<60 ∧ ¬(estado_vitalidad=0)) ∨ familia_linguistica='Chibcha'</sub>(Lengua) )

**C8. Conceptos con palabra en namtrik y en tikuna (intersección)**
π<sub>traduccion</sub>( σ<sub>nombre_lengua='Namtrik'</sub>(Lengua) ⋈ Lengua_Palabra ⋈ Traduccion ) ∩ π<sub>traduccion</sub>( σ<sub>nombre_lengua='Tikuna'</sub>(Lengua) ⋈ Lengua_Palabra ⋈ Traduccion )

**C9. Términos buscados sin resultado (diferencia)**
π<sub>termino_buscado</sub>(Historial) − π<sub>termino_buscado</sub>( Historial ⋈ Consulta )

**C10. Usuarios que consultaron todas las palabras inga (división)**
π<sub>id_usuario, id_palabra</sub>( Historial ⋈ Consulta ) ÷ π<sub>id_palabra</sub>( σ<sub>nombre_lengua='Inga'</sub>(Lengua) ⋈ Lengua_Palabra )

**C11. Pueblos con población mayor al promedio**
Sea P = γ<sub>AVG(poblacion_estimada)→prom</sub>(Pueblo_indigena).
π<sub>nombre_pueblo, poblacion_estimada</sub>( σ<sub>poblacion_estimada > prom</sub>( Pueblo_indigena × P ) )

**C12. Regiones donde conviven dos o más pueblos**
σ<sub>pueblos≥2</sub>( γ<sub>id_region, nombre_region, departamento; COUNT(id_pueblo)→pueblos</sub>( Region ⋈ Ubicacion ⋈ Pueblo_indigena ) )

**C13. Búsqueda de texto libre**
El álgebra relacional clásica no tiene un operador de relevancia. Su equivalente lógico es una selección con un predicado de contenido:
π<sub>escrito, traduccion, contexto_ejemplo</sub>( σ<sub>contiene(traduccion ∥ contexto_ejemplo, 'maíz')</sub>(Traduccion) ⋈ Palabra )

## 6. Consultas en SQL

El código completo está en `database/consultas/consultas.sql`. Resultados esperados con los datos de prueba:

| # | Tipo | Resultado esperado |
|---|---|---|
| C1 | JOIN (6 tablas) | 45 palabras muiscas en 50 filas, porque *sua*, *muysca*, *cubun*, *quyca* y *as* tienen 2 traducciones cada una |
| C2 | JOIN (4 tablas) | Nasa (Tierradentro y Norte del Cauca) y Misak (Guambía) |
| C3 | JOIN | 7 lenguas: inti, ʃínje, sua, pych, sek, iake, kaꞌi |
| C4 | Agregación + LEFT JOIN | Nasa Yuwe con 64 palabras, Kamëntšá con 47 y Muisca con 45; Inga con 3 |
| C5 | Agregación + HAVING | Chibcha: 2 lenguas, vitalidad promedio 36 |
| C6 | Agregación + función | Laura Gómez tiene 3 búsquedas, todas con resultado |
| C7 | AND / OR / NOT | Nasa Yuwe, Namtrik, Kamëntšá, Inga, Muisca e Ikʉ |
| C8 | Intersección | agua, sol, luna, perro, hombre, mujer, casa, uno, dos, tres, cuatro, cinco |
| C9 | Diferencia | arcoíris |
| C10 | División | Camila Torres |
| C11 | Subconsulta | Wayuu y Nasa |
| C12 | JOIN + HAVING | Valle de Sibundoy: Kamëntšá e Inga |
| C13 | FULLTEXT | aba, mátse, aswa, iome |

## 7. Objetos de la base de datos

Todos están en `database/02_objetos.sql`, ordenados así: índices, funciones, vistas, procedimientos y triggers. En total hay 7 vistas, 6 índices, 22 procedimientos, 6 funciones y 8 triggers.

### 7.1 Vistas

| Vista | Para qué sirve | La usa |
|---|---|---|
| `vw_diccionario` | Una fila por traducción: palabra, lengua, familia, categorías (`GROUP_CONCAT`) y significado. Une 5 tablas. | Buscador, diccionario, ficha, traductor |
| `vw_estado_lenguas` | Vitalidad, nivel de riesgo (`fn_nivel_riesgo`), total de palabras (`fn_total_palabras_lengua`) y total de pueblos por lengua. | Página de lenguas |
| `vw_pueblos_territorio` | Pueblo, lengua, riesgo y la lista de territorios donde habita (`LEFT JOIN` + `GROUP_CONCAT`). | Página de pueblos |
| `vw_ranking_busquedas` | Palabras más consultadas, cuántos usuarios distintos las buscaron y la última consulta. | `GET /api/busquedas/ranking` |
| `vw_usuarios` | Las cuentas **sin** `clave_hash` ni `clave_sal`. Es lo único que el backend puede leer de `Usuario`. | Sesión, administración de usuarios |
| `vw_historial_detalle` | Cada búsqueda con su usuario y las palabras que encontró (una fila por palabra). | `sp_historial_usuario`, `sp_listar_busquedas` |
| `vw_resumen_usuarios` | Por usuario: total de búsquedas, búsquedas con resultado, palabras distintas encontradas y tasa de éxito. | Página "Mi cuenta" (`sp_resumen_usuario`) |

### 7.2 Índices

| Índice | Tabla(columnas) | Justificación |
|---|---|---|
| `idx_palabra_escrito` | Palabra(escrito) | El trigger de historial, el buscador, el traductor y la validación de duplicados filtran por la forma escrita. Sin índice, cada búsqueda recorre toda la tabla. |
| `idx_traduccion_texto` | Traduccion(traduccion) | La consulta más común es "¿cómo se dice X?", que filtra por el significado exacto. La usan el traductor y el trigger de historial. |
| `ft_traduccion_contexto` | Traduccion(traduccion, contexto_ejemplo), FULLTEXT | Permite buscar palabras sueltas dentro de los ejemplos de uso con `MATCH ... AGAINST`. Un `LIKE '%x%'` no puede aprovechar un índice B-Tree. |
| `idx_historial_usuario_fecha` | Historial(id_usuario, fecha_hora) | El historial de un usuario se pide filtrado por usuario y ordenado por fecha. El índice compuesto resuelve ambas cosas sin ordenar en memoria. |
| `idx_lengua_vitalidad` | Lengua(estado_vitalidad) | Reportes de lenguas en riesgo por rango de vitalidad. |
| `idx_usuario_rol` | Usuario(rol) | Los triggers que protegen al último administrador cuentan `WHERE rol = 'admin'` en cada cambio de usuario. |

Las llaves primarias y foráneas ya tienen índice automático en InnoDB, por eso no se repiten. `EXPLAIN` muestra que se usan: por ejemplo, `EXPLAIN SELECT * FROM Palabra WHERE escrito = 'sua'` indica `key: idx_palabra_escrito`.

### 7.3 Funciones

| Función | Retorna | Descripción |
|---|---|---|
| `fn_nivel_riesgo(vitalidad)` | VARCHAR | Convierte el puntaje en una categoría inspirada en la UNESCO: Extinta (0), Críticamente en peligro (<20), Severamente en peligro (<40), En peligro (<60), Vulnerable (<80) o Segura. |
| `fn_total_palabras_lengua(id_lengua)` | INT | Cuenta las palabras registradas de una lengua. |
| `fn_tasa_exito_usuario(id_usuario)` | DECIMAL | Porcentaje de búsquedas del usuario que encontraron al menos una palabra. |
| `fn_hash_clave(clave, sal)` | CHAR(64) | Cifra una contraseña: SHA-256 de (sal + clave) y luego 999 veces más sobre el resultado. |
| `fn_tiene_permiso(id_usuario, nivel)` | 1 / 0 | Indica si el usuario tiene el nivel `sesion`, `editor` o `admin`. |
| `fn_es_palabra_funcional(palabra)` | 1 / 0 | Indica si es un artículo, preposición o conjunción del español ("el", "de", "y"…). El traductor no las busca. |

### 7.4 Procedimientos almacenados

Los que cambian datos tienen transacción con `ROLLBACK`. Todos usan este patrón:

```sql
DECLARE EXIT HANDLER FOR SQLEXCEPTION
BEGIN
    ROLLBACK;
    RESIGNAL;   -- el error llega al backend con su código y mensaje originales
END;
CALL sp_verificar_permiso(p_actor, 'editor');   -- 45401 / 45403
-- validaciones con SIGNAL SQLSTATE '45000' / '45404' / '45409'
START TRANSACTION;
  -- inserciones en varias tablas
COMMIT;
```

**Seguridad y cuentas**

| Procedimiento | Transacción | Permiso | Qué hace |
|---|---|---|---|
| `sp_verificar_permiso` | — | — | Lanza 45401 si no hay sesión y 45403 si el rol no alcanza. Lo llaman los demás procedimientos. |
| `sp_registrar_usuario` | Sí | Público para lectores; admin para otros roles | Valida nombre, correo y contraseña (8 a 72 caracteres), rechaza correos repetidos, genera una sal aleatoria y guarda el hash. |
| `sp_iniciar_sesion` | — | Público | Compara el hash de la contraseña escrita con el guardado. Devuelve el id o 45401. Si el correo no existe igual calcula un hash, para que el tiempo de respuesta no delate qué correos están registrados. |
| `sp_listar_usuarios` | — | admin | Lista las cuentas desde `vw_usuarios`. |
| `sp_actualizar_usuario` | Sí | admin | Cambia nombre, correo, rol o contraseña. No deja que el administrador cambie su propio rol. |
| `sp_eliminar_usuario` | Sí | admin | Borra la cuenta y su historial (cascada). No deja que el administrador se borre a sí mismo. |

**Contenido**

| Procedimiento | Transacción | Permiso | Qué hace |
|---|---|---|---|
| `sp_registrar_palabra` | Sí | editor | Inserta en `Palabra`, `Lengua_Palabra`, `Palabra_Cate` y `Traduccion`. Valida lengua, categoría y que la palabra no esté repetida en esa lengua (comparación binaria, porque en lenguas tonales una tilde cambia la palabra). |
| `sp_actualizar_palabra` | Sí | editor | Corrige la forma escrita sin chocar con otra palabra igual de la misma lengua. |
| `sp_agregar_traduccion` | Sí | editor | Agrega otro significado a una palabra; rechaza significados repetidos. |
| `sp_eliminar_palabra` | Sí | admin | Borra las traducciones y la palabra. Los vínculos se borran por cascada. |
| `sp_registrar_lengua` | Sí | editor | Crea una lengua con nombre único y vitalidad entre 0 y 100. |
| `sp_registrar_pueblo` | Sí | editor | Inserta el pueblo y su primer territorio (`Ubicacion`). |
| `sp_asociar_dato_cultural` | Sí | editor | Crea el dato cultural y lo vincula al pueblo (`Curiosidades`). |

**Consultas, traductor e historial**

| Procedimiento | Transacción | Permiso | Qué hace |
|---|---|---|---|
| `sp_buscar_palabra` | — | Público | Búsqueda parcial por forma escrita o significado. Primero las coincidencias exactas. |
| `sp_equivalentes_palabra` | — | Público | Palabras de otras lenguas con el mismo significado (sección "La misma idea en otras lenguas" de la ficha). |
| `sp_traducir` | — | Público | El traductor completo (ver 7.6). |
| `sp_traducir_coincidencias` | — | Interno | Auxiliar de `sp_traducir`: copia a una tabla temporal las acepciones que coinciden. |
| `sp_registrar_busqueda` | Sí | sesión | Guarda la búsqueda en `Historial`; el trigger llena `Consulta`. Devuelve el id y cuántas palabras encontró. |
| `sp_resultados_busqueda` | — | sesión (dueño) | Acepciones de las palabras que encontró una búsqueda. Solo el dueño puede verlas. |
| `sp_historial_usuario` | — | sesión | Historial propio, del más reciente al más antiguo. |
| `sp_resumen_usuario` | — | sesión | Fila propia de `vw_resumen_usuarios`. |
| `sp_listar_busquedas` | — | admin | Todas las búsquedas de todos los usuarios con su número de resultados. |

**Requisito de transacciones:** 11 procedimientos tienen transacción con `ROLLBACK`. En la demostración se usan `sp_registrar_palabra` (4 tablas) y `sp_registrar_pueblo` (2 tablas).

### 7.5 Triggers

| Trigger | Evento | Qué hace |
|---|---|---|
| `trg_usuario_bi` | BEFORE INSERT en Usuario | Quita espacios, pasa el correo a minúsculas, rechaza nombres vacíos, valida el formato del correo y asigna `fecha_registro` si viene vacía. |
| `trg_usuario_bu` | BEFORE UPDATE en Usuario | Misma normalización al editar y **no deja quitar el rol al último administrador**. |
| `trg_usuario_bd` | BEFORE DELETE en Usuario | **No deja borrar al último administrador.** |
| `trg_palabra_bi` | BEFORE INSERT en Palabra | Quita espacios y rechaza palabras vacías. |
| `trg_palabra_bu` | BEFORE UPDATE en Palabra | Lo mismo al corregir una palabra. |
| `trg_traduccion_bi` | BEFORE INSERT en Traduccion | Quita espacios, guarda el ejemplo vacío como `NULL` y rechaza traducciones vacías. |
| `trg_historial_bi` | BEFORE INSERT en Historial | Pasa el término a minúsculas sin espacios, lo rechaza si está vacío y asigna la fecha actual si no viene. |
| `trg_historial_ai` | AFTER INSERT en Historial | **Llena la tabla `Consulta`** con todas las palabras cuya forma escrita o traducción coincide con el término. Buscar "sol" vincula 7 palabras de 7 lenguas. |

Las reglas de los triggers se cumplen aunque alguien escriba directamente en las tablas desde Workbench, sin pasar por la aplicación.

### 7.6 El traductor dentro de MySQL

`sp_traducir(texto, id_lengua, direccion)` traduce palabra por palabra. `direccion = 'es'` va del español a la lengua indígena y `'ind'` de la lengua al español; con `id_lengua = NULL` busca en todas.

1. Divide el texto en palabras con `REGEXP_SUBSTR` (acepta tildes, ʉ, ë, apóstrofos y guiones; máximo 40 palabras) y las guarda en una tabla temporal.
2. De izquierda a derecha, prueba frases de 3 y de 2 palabras (por ejemplo "uma kiwe" → "Madre Tierra").
3. Si no hay frase, toma la palabra sola:
   - en español, salta artículos y preposiciones (`fn_es_palabra_funcional`);
   - busca la coincidencia exacta;
   - en español, prueba el singular ("lunas" → "luna", "flores" → "flor");
   - si tiene 4 letras o más, busca palabras que empiezan igual.
4. Devuelve una fila por opción encontrada, agrupadas por `segmento`. El backend solo agrupa esas filas en JSON.

### 7.7 Contraseñas

- Al crear la cuenta, `sp_registrar_usuario` genera una sal aleatoria de 16 bytes (`RANDOM_BYTES`) y guarda `fn_hash_clave(clave, sal)`.
- La sal hace que dos personas con la misma contraseña tengan hashes distintos.
- Las 1000 vueltas de SHA-256 hacen más lento adivinar contraseñas por fuerza bruta.
- Al iniciar sesión, `sp_iniciar_sesion` vuelve a calcular el hash con la sal guardada y lo compara. La contraseña nunca se guarda ni sale de la base.
- Para un sistema real se usaría un algoritmo diseñado para contraseñas (bcrypt o Argon2), que MySQL no trae. La idea es la misma: sal y muchas vueltas.

### 7.8 Cómo se llenan las tablas intermedias

Nadie escribe a mano en `Lengua_Palabra`, `Palabra_Cate`, `Ubicacion`, `Curiosidades` ni `Consulta`. Las llenan los procedimientos y el trigger `trg_historial_ai`. Por eso `02_objetos.sql` se ejecuta antes que `03_datos.sql`: los datos de prueba se cargan con los mismos procedimientos que usa la aplicación.

## 8. Vistas arquitectónicas

![Arquitectura de Lenguare](diagramas/arquitectura.png)

### 8.1 Vista de descomposición

```mermaid
flowchart TB
    S[Sistema Lenguare]
    S --> WEB[Sitio web]
    S --> BD[Base de datos MySQL: toda la lógica]
    S --> API[Backend Spring Boot: capa delgada]
    S --> INF[Infraestructura Docker]

    WEB --> W1[index.html: estructura y navegación]
    WEB --> W2[css/estilos.css: diseño responsivo]
    WEB --> W3[js/app.js: páginas, rutas con # y llamadas a la API]

    BD --> BD1[01_esquema: 14 tablas]
    BD --> BD2[02_objetos: 6 índices, 6 funciones, 7 vistas, 22 SP, 8 triggers]
    BD --> BD3[03_datos: datos de prueba]
    BD --> BD4[04_roles: 4 roles y 6 usuarios]

    API --> A1[web: controladores REST, SesionUsuario y ManejadorErrores]
    API --> A2[service: BaseDatosService, llamadas a SP y funciones]
    API --> A3[repository: Spring Data JPA, solo lectura]
    API --> A4[model: entidades JPA de tablas y vistas]
    API --> A5[dto: peticiones y respuestas]

    INF --> I1[Contenedor lenguare-db]
    INF --> I2[Contenedor lenguare-api]
    INF --> I3[Volumen lenguare-data]
```

### 8.2 Vista de componentes y conectores

```mermaid
flowchart LR
    C[Navegador: sitio web, Swagger UI o Postman]
    subgraph api [Contenedor lenguare-api :8080]
        ST[Archivos estáticos del sitio]
        SU[SesionUsuario: quién hace la petición]
        CT[Controladores REST]
        SV[BaseDatosService]
        RP[Repositorios JPA de lectura]
        ME[ManejadorErrores: 45xxx a HTTP]
        HB[Hibernate ORM + HikariCP]
    end
    subgraph db [Contenedor lenguare-db :3306]
        P[Procedimientos y funciones]
        V[Vistas]
        TR[Triggers]
        T[(Tablas)]
    end
    C -- HTTP: HTML, CSS, JS --> ST
    C -- HTTP/JSON + cookie de sesión --> SU
    SU --> CT
    CT --> SV
    CT --> RP
    CT -.errores.-> ME
    SV -- StoredProcedureQuery --> HB
    RP -- SELECT --> HB
    HB -- JDBC, usuario app_lenguare --> P
    HB -- JDBC --> V
    P --> T
    V --> T
    TR -. se disparan al escribir .-> T
```

**Conectores:**

- Navegador ↔ sitio: el mismo servidor entrega `index.html`, la hoja de estilos y el JavaScript. La página cambia de sección con rutas `#/...` sin recargar y pide los datos con `fetch`.
- Navegador ↔ API: HTTP con cuerpos JSON. La sesión viaja en la cookie `LENGUARE_SESION` (`HttpOnly`, `SameSite=Lax`). Swagger UI documenta las rutas en `/swagger-ui.html`.
- API ↔ MySQL: JDBC (MySQL Connector/J) a través de Hibernate y un pool HikariCP, con el usuario `app_lenguare`.
  - **Todo cambio de datos** es un `CALL` a un procedimiento (`StoredProcedureQuery` de JPA). El backend pasa el id del usuario con sesión como `p_actor`.
  - **Las lecturas simples** usan repositorios JPA sobre tablas y vistas mapeadas como entidades de solo lectura (`@Immutable`).
  - **Los errores** de la base (`SIGNAL 45xxx`) se convierten en respuestas HTTP 4xx con el mismo mensaje (sección 4.3).

### 8.3 Vista de despliegue (Docker)

`docker-compose.yml` levanta dos contenedores en una red interna:

| Elemento | Detalle |
|---|---|
| `lenguare-db` | Imagen oficial `mysql:8.4`, `utf8mb4` y zona horaria de Bogotá. Puerto 3306 dentro de Docker, publicado como **3307** en el PC para no chocar con un MySQL local. |
| Scripts de arranque | La carpeta `database/` se monta en `/docker-entrypoint-initdb.d`. La primera vez que se crea el volumen, MySQL ejecuta en orden alfabético `01_esquema`, `02_objetos`, `03_datos` y `04_roles`. |
| Volumen `lenguare-data` | Guarda `/var/lib/mysql`. Los datos sobreviven a `docker compose down` y a reinicios. `docker compose down -v` borra el volumen y la próxima vez la base se crea de nuevo desde los scripts. |
| Healthcheck | Cada 5 s intenta `SELECT 1 FROM lenguare.Palabra` como `app_lenguare` por TCP. Solo responde cuando terminaron los cuatro scripts. |
| `lenguare-api` | Se construye con `backend/Dockerfile` en dos etapas: una imagen de Maven compila el `.jar` y una imagen liviana con Java 21 (JRE) lo ejecuta. Puerto **8080**. |
| `depends_on: service_healthy` | La API espera a que la base esté sana antes de arrancar. Se conecta a `db:3306`: dentro de la red de Docker, el nombre del servicio funciona como nombre de host. |

Comandos principales:

| Comando | Qué hace |
|---|---|
| `docker compose up --build -d` | Compila la API, crea los contenedores y los deja corriendo en segundo plano. |
| `docker compose ps` | Muestra el estado de los contenedores (`healthy`). |
| `docker compose logs -f api` | Muestra los mensajes de la API. |
| `docker compose down` | Apaga y borra los contenedores; conserva los datos. |
| `docker compose down -v` | También borra el volumen: vuelve a los datos iniciales. |
| `docker exec -it lenguare-db mysql -uroot -p lenguare` | Abre la consola de MySQL dentro del contenedor. |

### 8.4 Vista de modelado

El modelo de datos está en la sección 3. Las entidades JPA del backend reflejan ese esquema, pero son **de solo lectura** (`@Immutable`, sin métodos para modificar): Hibernate no puede escribir en la base aunque se intente.

```mermaid
classDiagram
    class Lengua {
        Integer idLengua
        String nombreLengua
        String familiaLinguistica
        Integer estadoVitalidad
    }
    class PuebloIndigena {
        Integer idPueblo
        String nombrePueblo
        String autodenominacion
        Integer poblacionEstimada
        Integer estadoVitalidad
    }
    class Region {
        Integer idRegion
        String nombreRegion
        String departamento
    }
    class DatoCultural {
        Integer idDato
        String tipoDato
        String descripcion
    }
    class Palabra {
        Integer idPalabra
        String escrito
    }
    class Traduccion {
        Integer idTraduccion
        String traduccion
        String contextoEjemplo
    }
    class CategoriaGramatical {
        Integer idCategoria
        String nombreCategoria
        String abreviatura
    }
    class Usuario {
        <<view vw_usuarios>>
        Integer idUsuario
        String nombre
        String correo
        String rol
        LocalDate fechaRegistro
    }
    class VistaDiccionario {
        <<view>>
    }
    class VistaEstadoLengua {
        <<view>>
    }
    class VistaPuebloTerritorio {
        <<view>>
    }
    class VistaRankingBusqueda {
        <<view>>
    }

    PuebloIndigena "*" --> "1" Lengua : lengua
    Palabra "1" --> "*" Traduccion : traducciones
```

`Usuario` se mapea sobre la vista `vw_usuarios`, no sobre la tabla, para que el backend nunca tenga la contraseña. El historial no tiene entidad: se lee con `sp_historial_usuario` y `sp_resumen_usuario`. Las relaciones N:M no se mapean en las entidades; se leen a través de las vistas y se escriben con los procedimientos.

## 9. Conclusiones

- Separar **lengua** y **pueblo** permitió representar casos reales: una lengua hablada por varios pueblos (emberá) y pueblos que hoy no hablan su lengua ancestral (muisca, con vitalidad 0 en la lengua y 30 como pueblo).
- **Poner toda la lógica en la base de datos** hace que las reglas se cumplan sin importar quién se conecte: la web, Workbench o una futura app móvil. Los permisos, el cifrado, las validaciones y el traductor están en un solo lugar.
- El backend quedó delgado y sin permisos de escritura: aunque tuviera un error, no podría saltarse una regla, porque solo puede llamar a procedimientos.
- Las tablas intermedias no requieren inserciones manuales: los procedimientos y el trigger `trg_historial_ai` las mantienen consistentes, sin vínculos huérfanos.
- Las transacciones con `ROLLBACK` garantizan que una palabra no quede registrada sin su lengua, su categoría o su traducción.
- Los códigos `SIGNAL 45xxx` permitieron que cada error de la base llegue al usuario con el código HTTP y el mensaje correctos.
- Usar `utf8mb4` con una intercalación que ignora tildes fue clave: las lenguas indígenas usan caracteres especiales (ʉ, ꞌ, ɕ, ü), y los usuarios suelen escribir sin tildes.
- Docker permite que cualquier integrante o el profesor levante el proyecto completo con un comando y con los mismos datos.
- **Limitaciones:**
  - el traductor es palabra por palabra: sirve para aprender vocabulario, pero no maneja el orden de las palabras, las conjugaciones ni los sufijos;
  - el vocabulario proviene de fuentes secundarias: para un uso real debe validarse con hablantes y con diccionarios de cada comunidad;
  - el cifrado con SHA-256 y sal es adecuado para el curso, pero en producción se usaría bcrypt o Argon2.
