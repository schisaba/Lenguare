# Guion de la presentación — Lenguare

**Duración:** 15 minutos (5 por expositor) · **Diapositivas:** [Presentacion_Lenguare.pptx](Presentacion_Lenguare.pptx) (16)
**Integrantes:** Sebastian Chisaba Cruz · Jeronimo Pascuas Barroso · Ariadna Valentina Ramirez Santeliz

El texto de cada diapositiva también está en las **notas del orador** del PowerPoint. En modo presentador
(`Alt + F5`) cada uno ve sus notas en su pantalla y el público solo ve la diapositiva.

> **La idea que todos deben repetir:** toda la lógica del programa vive en MySQL; Java solo la llama.

---

## 1. Reparto del tiempo

| # | Diapositiva | Expone | Tiempo | Acumulado |
|---|---|---|---|---|
| 1 | Portada | Sebastian | 0:20 | 0:20 |
| 2 | Cómo vamos a presentar | Sebastian | 0:30 | 0:50 |
| 3 | El problema: lenguas en riesgo | Sebastian | 1:00 | 1:50 |
| 4 | Qué hace Lenguare | Sebastian | 0:50 | 2:40 |
| 5 | Modelo entidad-relación | Sebastian | 1:30 | 4:10 |
| 6 | Decisiones del modelo | Sebastian | 0:50 | **5:00** |
| 7 | Toda la lógica vive en MySQL | Jeronimo | 0:50 | 5:50 |
| 8 | Vistas e índices | Jeronimo | 1:00 | 6:50 |
| 9 | Procedimientos: todo o nada | Jeronimo | 1:10 | 8:00 |
| 10 | Triggers, funciones y el traductor | Jeronimo | 1:00 | 9:00 |
| 11 | Seguridad dentro de la base | Jeronimo | 1:00 | **10:00** |
| 12 | Arquitectura | Ariadna | 0:50 | 10:50 |
| 13 | Docker: todo con un comando | Ariadna | 1:00 | 11:50 |
| 14 | Demostración en vivo | Ariadna | 2:20 | 14:10 |
| 15 | Conclusiones | Ariadna | 0:40 | 14:50 |
| 16 | ¡Gracias! / ¿Preguntas? | Ariadna | 0:10 | **15:00** |

Si van atrasados, el lugar para recortar es la demostración: hacer solo los pasos 1, 2 y 4.

---

## 2. Preparación (30 minutos antes)

1. Abrir **Docker Desktop** y esperar a que diga *Engine running*.
2. En la carpeta del proyecto, dejar la base con los datos iniciales:

   ```powershell
   docker compose down -v
   ```

   ```powershell
   docker compose up --build -d
   ```

   ```powershell
   docker compose ps
   ```

   Los dos contenedores deben decir `healthy` / `running`.
3. Abrir el navegador en `http://localhost:8080`, **sin sesión iniciada**.
4. Abrir **MySQL Workbench** con una conexión a `localhost`, puerto `3307`, usuario `admin_lenguare`
   (la contraseña está en `database/04_roles.sql`). Abrir el archivo `database/consultas/demo_objetos.sql`.
5. Abrir la presentación en modo presentador y probar que cambian las diapositivas.
6. Tener una terminal abierta en la carpeta del proyecto por si hay que mirar `docker compose logs api`.

---

## 3. Parte 1 — Sebastian (5:00)

**Diapositiva 1 · Portada (0:20)**
> Buenos días. Somos Sebastian Chisaba, Jeronimo Pascuas y Ariadna Ramirez, y les presentamos Lenguare:
> un diccionario y traductor de lenguas indígenas de Colombia. A la derecha ven la palabra «sol» en cinco
> lenguas: sua en muisca, sek en nasa yuwe, inti en inga. Ese es el tipo de información que guarda nuestra base.

**Diapositiva 2 · Cómo vamos a presentar (0:30)**
> La exposición tiene tres partes de cinco minutos. Yo explico el problema y el modelo de datos. Jeronimo
> explica toda la lógica que pusimos dentro de MySQL. Ariadna muestra la arquitectura, Docker y una
> demostración en vivo. La idea central: toda la lógica vive en la base de datos.

**Diapositiva 3 · El problema (1:00)**
> Colombia tiene más de 65 lenguas nativas. Varias están en peligro y el muisca dejó de hablarse en el
> siglo XVIII. Su vocabulario está disperso en diccionarios coloniales, cartillas y artículos. Nuestro
> objetivo fue reunirlo en una base de datos relacional y ofrecerlo como diccionario y traductor web.
> Hoy tenemos 10 lenguas, 311 palabras y 324 traducciones tomadas de fuentes publicadas.

**Diapositiva 4 · Qué hace Lenguare (0:50)**
> El sistema hace cuatro cosas: buscar por la palabra indígena o por su significado; traducir frases cortas
> palabra por palabra; mostrar los pueblos con su lengua, nivel de riesgo y territorios; y guardar el
> historial de búsquedas. Debajo de cada tarjeta está el objeto de MySQL que lo hace. Hay tres perfiles:
> lector, editor y administrador.

**Diapositiva 5 · Modelo entidad-relación (1:30)**
> Este es el modelo: 14 tablas en tres grupos. En verde, territorio y cultura: Region, Pueblo_indigena y
> Datos_culturales. En rojo, el vocabulario: Lengua, Palabra, Traduccion y Categoria_gramatical. En azul,
> Usuario e Historial.
> Las tablas con borde punteado son tablas puente para relaciones muchos a muchos. Por ejemplo, Ubicacion:
> un pueblo vive en varias regiones y en una región viven varios pueblos. Consulta une cada búsqueda con
> las palabras que encontró.
> Y hay relaciones uno a muchos: una lengua la hablan varios pueblos, y una palabra puede tener varias
> traducciones; sua significa sol y también día.

**Diapositiva 6 · Decisiones del modelo (0:50)**
> Cuatro decisiones. Las cinco tablas puente usan llave primaria compuesta, para que un vínculo no se
> repita, y se borran en cascada. Usamos restricciones: UNIQUE en el correo, CHECK para que la vitalidad
> esté entre 0 y 100. Usamos utf8mb4 para guardar letras como la ʉ, con una intercalación que ignora
> tildes al buscar. Y el esquema está en tercera forma normal.
> **Transición:** Ahora Jeronimo les explica cómo pusimos toda la lógica dentro de MySQL.

---

## 4. Parte 2 — Jeronimo (5:00)

**Diapositiva 7 · Toda la lógica vive en MySQL (0:50)**
> Gracias, Sebastian. La decisión más importante del proyecto es que toda la lógica vive en MySQL: 7 vistas,
> 6 índices, 22 procedimientos, 6 funciones, 8 triggers y 4 roles. Java no valida, no cifra contraseñas y
> no decide permisos: recibe la petición, sabe quién inició sesión y llama a un procedimiento. Así las
> reglas se cumplen igual si alguien entra por la web, por Workbench o por otra aplicación.

**Diapositiva 8 · Vistas e índices (1:00)**
> Una vista es una consulta guardada que se usa como tabla. vw_diccionario une cinco tablas y es la base del
> buscador. vw_estado_lenguas calcula el nivel de riesgo con una función. vw_usuarios muestra las cuentas
> sin contraseña, y el backend solo tiene permiso sobre esa vista, nunca sobre la tabla.
> Los índices los elegimos según las búsquedas reales: por la palabra, por el significado, un FULLTEXT para
> buscar dentro de los ejemplos y uno compuesto para el historial por usuario y fecha. Con EXPLAIN se ve
> que MySQL los usa.

**Diapositiva 9 · Procedimientos: todo o nada (1:10)**
> Un procedimiento almacenado es un programa dentro de la base. El ejemplo es sp_registrar_palabra. Primero
> verifica que el usuario sea editor. Luego valida que existan la lengua y la categoría y que la palabra no
> esté repetida. Después abre una transacción e inserta en cuatro tablas.
> Si cualquier paso falla, el manejador de errores hace ROLLBACK, que deshace todo, y RESIGNAL devuelve el
> error original. Así nunca queda una palabra sin traducción. Once de los 22 procedimientos funcionan así.

**Diapositiva 10 · Triggers, funciones y el traductor (1:00)**
> Los triggers se ejecutan solos cuando se escribe en una tabla. trg_historial_ai, cuando se guarda una
> búsqueda, llena la tabla puente Consulta: buscar «sol» la vincula con 7 palabras. Otros dos impiden que
> el sistema se quede sin administrador.
> Las funciones devuelven un valor: fn_nivel_riesgo convierte 35 en «severamente en peligro».
> Y el traductor completo está en SQL: divide el texto con una expresión regular, prueba frases como
> «uma kiwe», que es Madre Tierra, salta artículos como «el» o «la» y prueba el singular.

**Diapositiva 11 · Seguridad dentro de la base (1:00)**
> La seguridad también está en la base. Las contraseñas se guardan como hash: una sal aleatoria por usuario
> y SHA-256 repetido mil veces. La contraseña nunca se guarda.
> El backend se conecta con el rol rol_aplicacion: solo puede leer y ejecutar procedimientos; no puede hacer
> INSERT ni leer la tabla de usuarios.
> Cuando un procedimiento rechaza algo, lanza un error propio cuyos tres últimos dígitos son el código
> HTTP: 45403 es 403, sin permiso.
> **Transición:** Ahora Ariadna les muestra cómo se conecta todo y la demostración.

---

## 5. Parte 3 — Ariadna (5:00)

**Diapositiva 12 · Arquitectura (0:50)**
> Gracias, Jeronimo. El navegador carga el sitio y pide datos a la API por HTTP. La API es Spring Boot con
> Java 21 y usa JPA con Hibernate como ORM. Tiene 40 rutas, pero es una capa delgada: identifica al usuario
> y llama a los procedimientos. Se conecta a MySQL con el usuario app_lenguare, que solo puede hacer SELECT
> y EXECUTE. Abajo está el ejemplo de agregar una palabra: Java pasa el id del editor y MySQL decide.

**Diapositiva 13 · Docker (1:00)**
> Todo corre en Docker con un solo comando, docker compose up. Hay dos contenedores: lenguare-db, con
> MySQL 8.4, publicado en el puerto 3307 para no chocar con un MySQL instalado; y lenguare-api, que se
> construye con Maven y Java 21 y solo arranca cuando el healthcheck confirma que la base está lista.
> Los datos viven en un volumen, así sobreviven si apagamos. La primera vez MySQL ejecuta en orden los
> cuatro scripts: esquema, lógica, datos y roles. Con down -v borramos el volumen y empezamos de cero.

**Diapositiva 14 · Demostración en vivo (2:20)**

| Paso | Dónde | Qué hacer | Qué decir |
|---|---|---|---|
| 1 | Web | Buscar `agua`. Abrir **Traductor** y escribir `el sol y la luna`. | «Salen 8 palabras de varias lenguas. En el traductor, "el", "y" y "la" se saltan, y sol y luna se traducen.» |
| 2 | Web | **Entrar** con `andres.rojas@example.com` (editor). Menú del usuario → **Agregar palabra**: palabra `  expo  ` (con espacios), lengua Muisca, categoría Sustantivo, significado `exposición`. Guardar. | «Andrés es editor. Escribo la palabra con espacios de más a propósito.» |
| 3 | Workbench | `SELECT * FROM vw_diccionario WHERE escrito = 'expo';` | «El trigger quitó los espacios y el procedimiento la guardó en cuatro tablas.» |
| 4 | Workbench | `CALL sp_registrar_palabra(4, 'nueva', 1, 1, 'algo', NULL, @x);` | «El usuario 4 es un lector. MySQL responde con el error 45403: no tiene permiso.» |
| 5 | Workbench | `UPDATE Usuario SET rol = 'lector' WHERE id_usuario = 1;` y luego `EXPLAIN SELECT * FROM Palabra WHERE escrito = 'sua';` | «Laura es la única administradora: el trigger bloquea el cambio. Y EXPLAIN muestra que la búsqueda usa idx_palabra_escrito.» |

Todos los comandos están en `database/consultas/demo_objetos.sql` (bloques 3, 7 y 8).

**Diapositiva 15 · Conclusiones (0:40)**
> Para cerrar: tener las reglas en la base hace que valgan para cualquier cliente. El backend no puede
> saltarse una validación porque no tiene permiso de escritura. Las transacciones evitan datos a medias y
> los triggers mantienen las tablas puente. Docker permite levantar todo igual en cualquier computador.
> Como límites: el traductor es palabra por palabra, el vocabulario debe validarse con hablantes, y en
> producción usaríamos bcrypt o Argon2 para las contraseñas.

**Diapositiva 16 · ¡Gracias! (0:10)**
> Muchas gracias. El código, la documentación y esta presentación están en el repositorio. ¿Tienen preguntas?

---

## 6. Si algo falla en la demostración

- **La web no carga:** mirar `docker compose ps`. Si la API no está `healthy`, hacer toda la demostración en
  Workbench con `demo_objetos.sql`, que cubre lo mismo. No intentar arreglar nada frente al profesor.
- **La palabra `expo` ya existe** (error 409): perfecto, mostrarlo como ejemplo de la regla de duplicados y
  seguir con el paso 4.
- **Workbench no conecta:** revisar que el puerto sea **3307**, no 3306.
- **Se acaba el tiempo:** saltar al paso 4 y luego a conclusiones.

## 7. Preguntas: quién responde

| Tema | Responde |
|---|---|
| Modelo ER, tablas puente, normalización, restricciones, datos | Sebastian |
| Vistas, índices, procedimientos, transacciones, triggers, funciones, roles, contraseñas | Jeronimo |
| Docker, backend Spring Boot, JPA/ORM, rutas HTTP, sitio web | Ariadna |

Las 26 preguntas más probables, con su respuesta, están en la sección 13 de
[Guia_de_estudio.md](Guia_de_estudio.md). Las tres más importantes:

1. **¿Por qué la lógica en la base y no en Java?** Porque así las reglas valen para cualquier cliente y el
   backend no puede saltárselas: su usuario de MySQL no tiene permiso de escritura.
2. **¿Qué pasa si falla un INSERT a la mitad?** El EXIT HANDLER hace ROLLBACK de toda la transacción y
   RESIGNAL devuelve el error; no queda nada a medias.
3. **¿Cómo sabe MySQL quién es el usuario de la web?** Java guarda el id en la sesión y lo pasa como primer
   parámetro (`p_actor`); el procedimiento llama a `sp_verificar_permiso` y decide.
