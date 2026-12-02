# Lenguare: base de datos de lenguas indígenas de Colombia

**Proyecto final de Bases de Datos, Universidad Nacional de Colombia, semestre 2026-II**
Profesor: David Julián Bustos Cortés

---

## 1. Introducción

Colombia tiene más de 65 lenguas nativas. Varias están en riesgo, y el muisca, lengua de los pueblos del altiplano cundiboyacense, se extinguió en el siglo XVIII. Gran parte del vocabulario de estas lenguas está disperso en diccionarios coloniales, cartillas escolares y documentos académicos difíciles de consultar.

**Lenguare** propone una base de datos relacional que reúne ese conocimiento en un solo lugar: palabras, traducciones al español, categorías gramaticales, pueblos indígenas, territorios y rasgos culturales. También registra las búsquedas de los usuarios para saber qué vocabulario interesa y cuál falta documentar.

El sistema se implementa en MySQL 8.4. La lógica de negocio vive en la base de datos: vistas, procedimientos almacenados con transacciones, funciones y triggers. Una API REST en Java con Spring Boot y Spring Data JPA (Hibernate) expone esas operaciones por HTTP.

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
7. Un **usuario** se identifica por un correo único y entra al sitio con una contraseña, guardada solo como hash BCrypt. Tiene un rol en la aplicación:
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
- `Usuario.clave_hash` guarda el hash BCrypt de la contraseña, nunca la contraseña. `Usuario.rol` se valida con `CHECK (rol IN ('lector', 'editor', 'admin'))`.
- Cada traducción guarda **un solo significado** por fila, de modo que la búsqueda exacta por significado funcione.
- La base usa `utf8mb4` con la intercalación `utf8mb4_0900_ai_ci`: buscar "maiz" encuentra "maíz", y se pueden guardar caracteres como ʉ, ꞌ o ɕ.

## 3. Modelo relacional

El diagrama EER se genera en MySQL Workbench con **Database → Reverse Engineer** sobre el esquema `lenguare`. A continuación está el mismo modelo en notación Mermaid.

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
        varchar clave_hash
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

S = SELECT, I = INSERT, U = UPDATE, D = DELETE, E = EXECUTE, — = sin acceso.

| Objeto | rol_admin | rol_editor | rol_consultor |
|---|---|---|---|
| Region, Lengua, Pueblo_indigena, Datos_culturales | S I U D | S I U | — |
| Palabra, Traduccion, Categoria_gramatical | S I U D | S I U | — |
| Ubicacion, Curiosidades, Lengua_Palabra, Palabra_Cate | S I U D | S I | — |
| Usuario, Historial, Consulta | S I U D | — | — |
| Vistas (`vw_*`) | S | S | S |
| sp_registrar_palabra, sp_registrar_pueblo, sp_asociar_dato_cultural, sp_eliminar_palabra | E | E | — |
| sp_buscar_palabra, sp_traducir | E | E | E |
| sp_registrar_busqueda | E | — | E |
| fn_nivel_riesgo | E | E | E |
| fn_total_palabras_lengua | E | E | — |
| fn_tasa_exito_usuario | E | — | — |
| Crear/alterar tablas, vistas, rutinas, índices y triggers | Sí | — | — |

| Usuario MySQL | Rol | Quién es |
|---|---|---|
| admin_lenguare | rol_admin | Administrador de la base |
| app_lenguare | rol_admin | Backend Spring Boot |
| linguista_ana, linguista_jose | rol_editor | Lingüistas que documentan vocabulario |
| consultor_web, consultor_invitado | rol_consultor | Acceso público de solo consulta |

El consultor no tiene permiso directo sobre `Historial`, pero puede registrar búsquedas porque `sp_registrar_busqueda` se ejecuta con los privilegios de su creador (`SQL SECURITY DEFINER`). Así, la única forma de escribir en el historial es a través del procedimiento, que valida los datos.

### 4.1 Perfiles de la aplicación web

Los roles de MySQL controlan las conexiones a la base. Las personas que usan el sitio tienen otro nivel de permisos: el rol de la aplicación, guardado en `Usuario.rol`. El backend lo revisa en cada petición con un interceptor (`ControlAcceso`) antes de llamar a la base:

| Acción en el sitio / ruta | Anónimo | lector | editor | admin |
|---|---|---|---|---|
| Buscar, ver diccionario, fichas, lenguas, pueblos, traductor (`GET`) | Sí | Sí | Sí | Sí |
| Crear cuenta, iniciar y cerrar sesión (`/api/auth/**`) | Sí | Sí | Sí | Sí |
| Guardar búsquedas en el historial, ver mi cuenta (`POST /api/busquedas`, `/api/mi/**`) | — | Sí | Sí | Sí |
| Agregar palabras, traducciones, pueblos y datos culturales (`POST`, `PUT`) | — | — | Sí | Sí |
| Eliminar (`DELETE`), administrar usuarios, ver todo el historial | — | — | — | Sí |

Sin sesión, una ruta protegida responde `401`; sin el rol necesario, `403`. La sesión solo guarda el id del usuario, y el rol se relee de la base en cada petición, así que un cambio de rol se aplica de inmediato.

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

Todos están en `database/02_objetos.sql`.

### 7.1 Vistas

| Vista | Para qué sirve |
|---|---|
| `vw_diccionario` | Una fila por traducción: palabra, lengua, familia, categorías y significado. Es la base del buscador. |
| `vw_estado_lenguas` | Vitalidad, nivel de riesgo (función), total de palabras (función) y total de pueblos por lengua. |
| `vw_pueblos_territorio` | Pueblo, lengua, riesgo y la lista de territorios donde habita (`GROUP_CONCAT`). |
| `vw_ranking_busquedas` | Palabras más consultadas, cuántos usuarios distintos las buscaron y la última consulta. |

### 7.2 Índices

| Índice | Tabla(columnas) | Justificación |
|---|---|---|
| `idx_palabra_escrito` | Palabra(escrito) | El trigger de historial, el buscador y la validación de duplicados filtran por la forma escrita. Sin índice, cada búsqueda recorre toda la tabla. |
| `idx_traduccion_texto` | Traduccion(traduccion) | La consulta más común es "¿cómo se dice X?", que filtra por el significado exacto. |
| `ft_traduccion_contexto` | Traduccion(traduccion, contexto_ejemplo), FULLTEXT | Permite buscar palabras sueltas dentro de los ejemplos de uso con `MATCH ... AGAINST`. Un `LIKE '%x%'` no puede aprovechar un índice B-Tree. |
| `idx_historial_usuario_fecha` | Historial(id_usuario, fecha_hora) | El historial de un usuario se pide filtrado por usuario y ordenado por fecha. El índice compuesto resuelve ambas cosas sin ordenar en memoria. |
| `idx_lengua_vitalidad` | Lengua(estado_vitalidad) | Reportes de lenguas en riesgo por rango de vitalidad. |

Las llaves foráneas ya tienen índice automático en InnoDB, por eso no se repiten.

### 7.3 Procedimientos almacenados

| Procedimiento | Transacción | Qué hace |
|---|---|---|
| `sp_registrar_palabra` | Sí, con ROLLBACK | Inserta en `Palabra`, `Lengua_Palabra`, `Palabra_Cate` y `Traduccion`. Valida que existan la lengua y la categoría, y que la palabra no esté repetida en esa lengua (comparación binaria, porque en lenguas tonales una tilde cambia la palabra). |
| `sp_registrar_pueblo` | Sí, con ROLLBACK | Inserta el pueblo y su primera región (`Ubicacion`). |
| `sp_asociar_dato_cultural` | Sí, con ROLLBACK | Crea el dato cultural y lo vincula al pueblo (`Curiosidades`). |
| `sp_registrar_busqueda` | Sí, con ROLLBACK | Guarda la búsqueda en `Historial`. Devuelve el id de la consulta y cuántas palabras se encontraron. |
| `sp_eliminar_palabra` | Sí, con ROLLBACK | Borra las traducciones y la palabra. Los vínculos se borran por cascada. |
| `sp_buscar_palabra` | No (solo lectura) | Búsqueda parcial por forma escrita o significado sobre `vw_diccionario`. |
| `sp_traducir` | No (solo lectura) | Base del traductor. Busca un texto en una dirección: `'es'` (significado en español) o `'ind'` (forma escrita indígena), en una lengua o en todas. Primero intenta la coincidencia exacta; si no hay, busca por prefijo. |

Todos los procedimientos de escritura usan este patrón:

```sql
DECLARE EXIT HANDLER FOR SQLEXCEPTION
BEGIN
    ROLLBACK;
    RESIGNAL;   -- el error llega al backend con su mensaje original
END;
START TRANSACTION;
  -- validaciones con SIGNAL SQLSTATE '45000'
  -- inserciones en varias tablas
COMMIT;
```

### 7.4 Funciones

| Función | Retorna | Descripción |
|---|---|---|
| `fn_nivel_riesgo(vitalidad)` | VARCHAR | Convierte el puntaje en una categoría: Extinta (0), Críticamente en peligro (<20), Severamente en peligro (<40), En peligro (<60), Vulnerable (<80) o Segura. |
| `fn_total_palabras_lengua(id_lengua)` | INT | Cuenta las palabras registradas de una lengua. |
| `fn_tasa_exito_usuario(id_usuario)` | DECIMAL | Porcentaje de búsquedas del usuario que encontraron al menos una palabra. |

### 7.5 Triggers

| Trigger | Evento | Qué hace |
|---|---|---|
| `trg_usuario_bi` | BEFORE INSERT en Usuario | Quita espacios, pasa el correo a minúsculas, valida su formato y asigna `fecha_registro = CURDATE()` si viene vacía. |
| `trg_usuario_bu` | BEFORE UPDATE en Usuario | Aplica la misma normalización y validación al editar. |
| `trg_palabra_bi` | BEFORE INSERT en Palabra | Quita espacios y rechaza palabras vacías. |
| `trg_historial_bi` | BEFORE INSERT en Historial | Normaliza el término, lo rechaza si está vacío y asigna la fecha actual si no viene. |
| `trg_historial_ai` | AFTER INSERT en Historial | **Llena la tabla `Consulta`** con todas las palabras cuya forma escrita o traducción coincide con el término. Por ejemplo, buscar "sol" vincula 7 palabras de 7 lenguas. |

**Cómo se llenan las tablas intermedias.** Nadie escribe a mano en `Lengua_Palabra`, `Palabra_Cate`, `Ubicacion`, `Curiosidades` ni `Consulta`. Las llenan los procedimientos y el trigger anteriores. Por eso `02_objetos.sql` se ejecuta antes que `03_datos.sql`.

## 8. Vistas arquitectónicas

### 8.1 Vista de descomposición

```mermaid
flowchart TB
    S[Sistema Lenguare]
    S --> WEB[Sitio web]
    S --> BD[Base de datos MySQL]
    S --> API[Backend Spring Boot]
    S --> INF[Infraestructura Docker]

    WEB --> W1[index.html: estructura y navegación]
    WEB --> W2[css/estilos.css: diseño responsivo]
    WEB --> W3[js/app.js: páginas, rutas con # y llamadas a la API]

    BD --> BD1[Esquema: 14 tablas]
    BD --> BD2[Objetos: vistas, índices, SP, funciones, triggers]
    BD --> BD3[Seguridad: roles y usuarios]
    BD --> BD4[Datos de prueba]

    API --> A1[web: controladores REST, AuthController, ControlAcceso y manejo de errores]
    API --> A2[service: BaseDatosService y TraductorService, llamada a SP y funciones]
    API --> A3[repository: Spring Data JPA]
    API --> A4[model: entidades JPA y entidades de vistas]
    API --> A5[dto: peticiones y respuestas]

    INF --> I1[Contenedor lenguare-db]
    INF --> I2[Contenedor lenguare-api]
```

### 8.2 Vista de componentes y conectores

```mermaid
flowchart LR
    C[Navegador: sitio web, Swagger UI o Postman]
    subgraph api [Contenedor lenguare-api :8080]
        ST[Archivos estáticos del sitio]
        CA[ControlAcceso: sesión y rol]
        CT[Controladores REST]
        SV[BaseDatosService]
        RP[Repositorios JPA]
        HB[Hibernate ORM + HikariCP]
    end
    subgraph db [Contenedor lenguare-db :3306]
        T[(Tablas)]
        V[Vistas]
        P[Procedimientos y funciones]
        TR[Triggers]
    end
    C -- HTTP: HTML, CSS, JS --> ST
    C -- HTTP/JSON + cookie de sesión --> CA
    CA --> CT
    CT --> SV
    CT --> RP
    SV -- StoredProcedureQuery / SQL nativo --> HB
    RP -- JPQL / CRUD --> HB
    HB -- JDBC, usuario app_lenguare --> T
    HB -- JDBC --> V
    HB -- CALL / SELECT fn --> P
    P --> T
    V --> T
    TR -. se disparan al insertar .-> T
```

**Conectores:**

- Navegador ↔ sitio:
  - El mismo servidor entrega `index.html`, la hoja de estilos y el JavaScript.
  - La página cambia de sección con rutas `#/...` sin recargar.
  - Los datos se piden a la API con `fetch`.
- Navegador ↔ API:
  - HTTP con cuerpos JSON.
  - La sesión viaja en la cookie `LENGUARE_SESION` (`HttpOnly`, `SameSite=Lax`).
  - Swagger UI documenta las rutas.
- API ↔ MySQL: JDBC (MySQL Connector/J) a través de Hibernate y un pool de conexiones HikariCP, con el usuario `app_lenguare`.
- Las operaciones simples (CRUD) usan repositorios JPA. Las que tocan varias tablas llaman procedimientos almacenados (`StoredProcedureQuery`). Los reportes leen vistas mapeadas como entidades de solo lectura (`@Immutable`).

### 8.3 Vista de modelado

El modelo de datos está en la sección 3. El modelo de clases del backend refleja ese esquema:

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
        Integer idUsuario
        String nombre
        String correo
        String claveHash
        String rol
        LocalDate fechaRegistro
    }
    class Historial {
        Integer idConsulta
        LocalDateTime fechaHora
        String terminoBuscado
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
    Historial "*" --> "1" Usuario : usuario
    Historial "*" --> "*" Palabra : palabrasEncontradas
```

Las relaciones N:M `Ubicacion`, `Curiosidades`, `Lengua_Palabra` y `Palabra_Cate` no se mapean en las entidades. Así, un `PUT` de la API no puede borrar esos vínculos por accidente. Se leen a través de las vistas y se escriben con los procedimientos almacenados.

## 9. Conclusiones

- Separar **lengua** y **pueblo** permitió representar casos reales: una lengua hablada por varios pueblos (emberá) y pueblos que hoy no hablan su lengua ancestral (muisca, con vitalidad 0 en la lengua y 30 como pueblo).
- Las tablas intermedias no requieren inserciones manuales: los procedimientos almacenados y el trigger `trg_historial_ai` las mantienen consistentes. Así se evitan vínculos huérfanos o incompletos.
- Las transacciones con `ROLLBACK` garantizan que una palabra no quede registrada sin su lengua, su categoría o su traducción.
- Usar `utf8mb4` con una intercalación que ignora tildes fue clave: las lenguas indígenas usan caracteres especiales (ʉ, ꞌ, ɕ, ü), y los usuarios suelen escribir sin tildes.
- Poner la lógica en la base de datos hizo que el backend fuera delgado: solo traduce HTTP a llamadas SQL. Cualquier otro cliente (Workbench o una app móvil) obtiene las mismas reglas.
- El sitio web muestra para qué sirve la base de datos:
  - el buscador usa `sp_buscar_palabra`;
  - el traductor, `sp_traducir`;
  - las fichas, `vw_diccionario`;
  - las tarjetas de lenguas, `vw_estado_lenguas` con `fn_nivel_riesgo`;
  - la cuenta del usuario, `Historial`, `Consulta` y `fn_tasa_exito_usuario`.
- El traductor es palabra por palabra. Sirve para aprender vocabulario, pero no maneja gramática: orden de las palabras, conjugaciones ni sufijos.
- **Limitación:** el vocabulario de prueba proviene de fuentes secundarias. Para un uso real debe validarse con hablantes y con diccionarios especializados de cada comunidad.
