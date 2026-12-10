-- =====================================================================
--  LENGUARE - 02_objetos.sql
--  TODA la lógica del sistema vive en este archivo:
--    1. Índices
--    2. Funciones
--    3. Vistas
--    4. Procedimientos almacenados
--       4.1 Seguridad: permisos, registro e inicio de sesión
--       4.2 Contenido: palabras, traducciones, lenguas, pueblos
--       4.3 Consultas: búsqueda, traductor, historial
--    5. Triggers
--
--  El backend Java no valida, no cifra contraseñas ni decide permisos:
--  solo llama a estos objetos y devuelve lo que responden.
--
--  Códigos de error propios (SIGNAL SQLSTATE). Los tres últimos dígitos
--  coinciden con el código HTTP que devuelve la API:
--    45000 -> 400  dato inválido
--    45401 -> 401  falta iniciar sesión / credenciales incorrectas
--    45403 -> 403  el rol no tiene permiso
--    45404 -> 404  el registro no existe
--    45409 -> 409  conflicto (duplicado, regla de negocio)
--
--  Se ejecuta ANTES de cargar los datos, para que los triggers y
--  procedimientos llenen automáticamente las tablas intermedias.
-- =====================================================================
SET NAMES utf8mb4;
USE lenguare;

-- =====================================================================
-- 1. ÍNDICES
-- =====================================================================
-- (1) Búsqueda exacta por forma escrita de la palabra. La usan el trigger
--     trg_historial_ai, sp_buscar_palabra, sp_traducir y la validación de
--     duplicados de sp_registrar_palabra. Sin índice se recorre la tabla.
CREATE INDEX idx_palabra_escrito ON Palabra (escrito);

-- (2) Búsqueda exacta por el significado en español ("¿cómo se dice sol?").
--     Es el filtro más frecuente del diccionario, del traductor y del
--     trigger de historial.
CREATE INDEX idx_traduccion_texto ON Traduccion (traduccion);

-- (3) Búsqueda de texto libre sobre traducciones y ejemplos de uso
--     (MATCH ... AGAINST). Un LIKE '%texto%' no puede usar índices B-Tree.
CREATE FULLTEXT INDEX ft_traduccion_contexto ON Traduccion (traduccion, contexto_ejemplo);

-- (4) Historial de un usuario ordenado por fecha. Índice compuesto: filtra
--     por id_usuario y entrega las filas ya ordenadas por fecha_hora.
CREATE INDEX idx_historial_usuario_fecha ON Historial (id_usuario, fecha_hora);

-- (5) Filtro de lenguas por rango de vitalidad (lenguas en riesgo).
CREATE INDEX idx_lengua_vitalidad ON Lengua (estado_vitalidad);

-- (6) Inicio de sesión y control de permisos: buscan al usuario por rol
--     (¿queda al menos un administrador?) sin recorrer toda la tabla.
CREATE INDEX idx_usuario_rol ON Usuario (rol);

DELIMITER $$

-- =====================================================================
-- 2. FUNCIONES
-- =====================================================================

-- Convierte el puntaje 0-100 en una categoría inspirada en la escala de
-- vitalidad de la UNESCO.
CREATE FUNCTION fn_nivel_riesgo(p_vitalidad INT)
RETURNS VARCHAR(40)
DETERMINISTIC
NO SQL
BEGIN
    RETURN CASE
        WHEN p_vitalidad IS NULL THEN 'Sin dato'
        WHEN p_vitalidad = 0     THEN 'Extinta'
        WHEN p_vitalidad < 20    THEN 'Críticamente en peligro'
        WHEN p_vitalidad < 40    THEN 'Severamente en peligro'
        WHEN p_vitalidad < 60    THEN 'En peligro'
        WHEN p_vitalidad < 80    THEN 'Vulnerable'
        ELSE 'Segura'
    END;
END$$

-- Número de palabras registradas para una lengua.
CREATE FUNCTION fn_total_palabras_lengua(p_id_lengua INT)
RETURNS INT
READS SQL DATA
BEGIN
    RETURN (SELECT COUNT(*) FROM Lengua_Palabra WHERE id_lengua = p_id_lengua);
END$$

-- Porcentaje de búsquedas de un usuario que encontraron al menos una palabra.
CREATE FUNCTION fn_tasa_exito_usuario(p_id_usuario INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_total    INT DEFAULT 0;
    DECLARE v_exitosas INT DEFAULT 0;

    SET v_total = (SELECT COUNT(*) FROM Historial WHERE id_usuario = p_id_usuario);
    IF v_total = 0 THEN
        RETURN 0;
    END IF;

    SET v_exitosas = (SELECT COUNT(DISTINCT h.id_consulta)
                        FROM Historial h
                        JOIN Consulta c ON c.id_consulta = h.id_consulta
                       WHERE h.id_usuario = p_id_usuario);

    RETURN ROUND(v_exitosas * 100 / v_total, 2);
END$$

-- Cifra una contraseña: SHA-256 sobre (sal + clave) y luego 999 veces más
-- sobre el resultado. Repetir el cálculo hace mucho más lento adivinar
-- contraseñas por fuerza bruta; la sal evita que dos usuarios con la misma
-- contraseña tengan el mismo hash.
CREATE FUNCTION fn_hash_clave(p_clave VARCHAR(72), p_sal CHAR(32))
RETURNS CHAR(64)
DETERMINISTIC
NO SQL
BEGIN
    DECLARE v_hash   CHAR(64) DEFAULT SHA2(CONCAT(p_sal, p_clave), 256);
    DECLARE v_vuelta INT DEFAULT 1;

    WHILE v_vuelta < 1000 DO
        SET v_hash   = SHA2(CONCAT(v_hash, p_sal), 256);
        SET v_vuelta = v_vuelta + 1;
    END WHILE;
    RETURN v_hash;
END$$

-- ¿El usuario tiene al menos el nivel pedido?
--   'sesion' -> cualquier usuario registrado
--   'editor' -> rol editor o admin
--   'admin'  -> solo rol admin
-- Devuelve 1 (sí) o 0 (no). Un usuario inexistente siempre recibe 0.
CREATE FUNCTION fn_tiene_permiso(p_id_usuario INT, p_nivel VARCHAR(10))
RETURNS TINYINT
READS SQL DATA
BEGIN
    DECLARE v_rol VARCHAR(20);

    SET v_rol = (SELECT rol FROM Usuario WHERE id_usuario = p_id_usuario);
    IF v_rol IS NULL THEN
        RETURN 0;
    END IF;
    RETURN CASE p_nivel
        WHEN 'sesion' THEN 1
        WHEN 'editor' THEN v_rol IN ('editor', 'admin')
        WHEN 'admin'  THEN v_rol = 'admin'
        ELSE 0
    END;
END$$

-- Artículos, preposiciones y conjunciones del español: el traductor no
-- los busca porque no tienen equivalente directo en las lenguas indígenas.
CREATE FUNCTION fn_es_palabra_funcional(p_palabra VARCHAR(100))
RETURNS TINYINT
DETERMINISTIC
NO SQL
BEGIN
    RETURN LOWER(TRIM(p_palabra)) IN (
        'el', 'la', 'los', 'las', 'lo', 'un', 'una', 'unos', 'unas',
        'y', 'e', 'o', 'u', 'ni', 'de', 'del', 'al', 'a', 'en', 'con',
        'por', 'para', 'sin', 'que', 'se', 'su', 'sus');
END$$

DELIMITER ;

-- =====================================================================
-- 3. VISTAS
-- =====================================================================

-- Diccionario completo: una fila por traducción de cada palabra.
CREATE VIEW vw_diccionario AS
SELECT t.id_traduccion,
       p.id_palabra,
       p.escrito,
       l.id_lengua,
       l.nombre_lengua,
       l.familia_linguistica,
       (SELECT GROUP_CONCAT(c.nombre_categoria ORDER BY c.nombre_categoria SEPARATOR ', ')
          FROM Palabra_Cate pc
          JOIN Categoria_gramatical c ON c.id_categoria = pc.id_categoria
         WHERE pc.id_palabra = p.id_palabra) AS categorias,
       t.traduccion,
       t.contexto_ejemplo
  FROM Palabra p
  JOIN Lengua_Palabra lp ON lp.id_palabra = p.id_palabra
  JOIN Lengua l          ON l.id_lengua   = lp.id_lengua
  JOIN Traduccion t      ON t.id_palabra  = p.id_palabra;

-- Estado de cada lengua: vitalidad, nivel de riesgo, palabras y pueblos.
CREATE VIEW vw_estado_lenguas AS
SELECT l.id_lengua,
       l.nombre_lengua,
       l.familia_linguistica,
       l.estado_vitalidad,
       fn_nivel_riesgo(l.estado_vitalidad)  AS nivel_riesgo,
       fn_total_palabras_lengua(l.id_lengua) AS total_palabras,
       (SELECT COUNT(*) FROM Pueblo_indigena p WHERE p.id_lengua = l.id_lengua) AS total_pueblos
  FROM Lengua l;

-- Pueblos con su lengua y los territorios donde habitan.
CREATE VIEW vw_pueblos_territorio AS
SELECT pu.id_pueblo,
       pu.nombre_pueblo,
       pu.autodenominacion,
       pu.poblacion_estimada,
       pu.estado_vitalidad                 AS vitalidad_pueblo,
       l.id_lengua,
       l.nombre_lengua,
       l.estado_vitalidad                  AS vitalidad_lengua,
       fn_nivel_riesgo(l.estado_vitalidad) AS nivel_riesgo_lengua,
       GROUP_CONCAT(DISTINCT CONCAT(r.nombre_region, ' (', r.departamento, ')')
                    ORDER BY r.departamento SEPARATOR '; ') AS territorios
  FROM Pueblo_indigena pu
  JOIN Lengua l          ON l.id_lengua  = pu.id_lengua
  LEFT JOIN Ubicacion u  ON u.id_pueblo  = pu.id_pueblo
  LEFT JOIN Region r     ON r.id_region  = u.id_region
 GROUP BY pu.id_pueblo, pu.nombre_pueblo, pu.autodenominacion, pu.poblacion_estimada,
          pu.estado_vitalidad, l.id_lengua, l.nombre_lengua, l.estado_vitalidad;

-- Ranking de palabras más consultadas por los usuarios.
CREATE VIEW vw_ranking_busquedas AS
SELECT p.id_palabra,
       p.escrito,
       (SELECT GROUP_CONCAT(l.nombre_lengua SEPARATOR ', ')
          FROM Lengua_Palabra lp
          JOIN Lengua l ON l.id_lengua = lp.id_lengua
         WHERE lp.id_palabra = p.id_palabra) AS lenguas,
       COUNT(c.id_consulta)         AS total_consultas,
       COUNT(DISTINCT h.id_usuario) AS usuarios_distintos,
       MAX(h.fecha_hora)            AS ultima_consulta
  FROM Palabra p
  JOIN Consulta c  ON c.id_palabra  = p.id_palabra
  JOIN Historial h ON h.id_consulta = c.id_consulta
 GROUP BY p.id_palabra, p.escrito;

-- Usuarios SIN la contraseña. Es lo único que la aplicación puede leer de
-- la tabla Usuario: el usuario de MySQL del backend no tiene permiso sobre
-- la tabla, así que nunca ve clave_hash ni clave_sal.
CREATE VIEW vw_usuarios AS
SELECT id_usuario, nombre, correo, rol, fecha_registro
  FROM Usuario;

-- Búsquedas con las palabras que encontró cada una (una fila por palabra;
-- id_palabra NULL si la búsqueda no encontró nada).
CREATE VIEW vw_historial_detalle AS
SELECT h.id_consulta,
       h.fecha_hora,
       h.termino_buscado,
       h.id_usuario,
       u.nombre AS nombre_usuario,
       p.id_palabra,
       p.escrito
  FROM Historial h
  JOIN Usuario u       ON u.id_usuario  = h.id_usuario
  LEFT JOIN Consulta c ON c.id_consulta = h.id_consulta
  LEFT JOIN Palabra p  ON p.id_palabra  = c.id_palabra;

-- Resumen de actividad de cada usuario (página "Mi cuenta").
CREATE VIEW vw_resumen_usuarios AS
SELECT u.id_usuario,
       u.nombre,
       u.correo,
       u.rol,
       u.fecha_registro,
       COUNT(DISTINCT h.id_consulta)       AS total_busquedas,
       COUNT(DISTINCT c.id_consulta)       AS busquedas_con_resultado,
       COUNT(DISTINCT c.id_palabra)        AS palabras_distintas,
       fn_tasa_exito_usuario(u.id_usuario) AS tasa_exito
  FROM Usuario u
  LEFT JOIN Historial h ON h.id_usuario  = u.id_usuario
  LEFT JOIN Consulta c  ON c.id_consulta = h.id_consulta
 GROUP BY u.id_usuario, u.nombre, u.correo, u.rol, u.fecha_registro;

DELIMITER $$

-- =====================================================================
-- 4. PROCEDIMIENTOS ALMACENADOS
--    Los de escritura usan transacción: si algo falla, ROLLBACK y se
--    relanza el error (RESIGNAL) para que el backend lo reciba.
--    Todos los que cambian datos reciben p_actor: el id del usuario de la
--    web que hace la acción (NULL si no inició sesión).
-- =====================================================================

-- ---------------------------------------------------------------------
-- 4.1 SEGURIDAD
-- ---------------------------------------------------------------------

-- Detiene la operación si el usuario no tiene el nivel pedido.
-- Lo llaman todos los procedimientos que requieren permisos.
CREATE PROCEDURE sp_verificar_permiso(
    IN p_actor INT,
    IN p_nivel VARCHAR(10)
)
BEGIN
    IF p_actor IS NULL OR NOT EXISTS (SELECT 1 FROM Usuario WHERE id_usuario = p_actor) THEN
        SIGNAL SQLSTATE '45401' SET MESSAGE_TEXT = 'Debes iniciar sesión';
    END IF;
    IF fn_tiene_permiso(p_actor, p_nivel) = 0 THEN
        SIGNAL SQLSTATE '45403' SET MESSAGE_TEXT = 'Tu cuenta no tiene permiso para esta acción';
    END IF;
END$$

-- (Transaccional) Crea una cuenta. Cualquiera puede crear una cuenta de
-- lector (registro público); crear editores o administradores exige que
-- p_actor sea administrador. La contraseña se cifra aquí, nunca en Java.
CREATE PROCEDURE sp_registrar_usuario(
    IN  p_actor      INT,
    IN  p_nombre     VARCHAR(100),
    IN  p_correo     VARCHAR(150),
    IN  p_clave      VARCHAR(72),
    IN  p_rol        VARCHAR(20),
    OUT p_id_usuario INT
)
BEGIN
    DECLARE v_rol VARCHAR(20) DEFAULT COALESCE(NULLIF(TRIM(p_rol), ''), 'lector');
    DECLARE v_sal CHAR(32);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_id_usuario = NULL;

    IF v_rol <> 'lector' THEN
        CALL sp_verificar_permiso(p_actor, 'admin');
    END IF;
    IF p_nombre IS NULL OR TRIM(p_nombre) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre es obligatorio';
    END IF;
    IF p_correo IS NULL OR TRIM(p_correo) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El correo es obligatorio';
    END IF;
    IF p_clave IS NULL OR CHAR_LENGTH(p_clave) NOT BETWEEN 8 AND 72 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La contraseña debe tener entre 8 y 72 caracteres';
    END IF;
    IF EXISTS (SELECT 1 FROM Usuario WHERE correo = LOWER(TRIM(p_correo))) THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'Ya existe una cuenta con ese correo';
    END IF;

    START TRANSACTION;

    SET v_sal = LOWER(HEX(RANDOM_BYTES(16)));
    INSERT INTO Usuario (nombre, correo, clave_hash, clave_sal, rol)
         VALUES (p_nombre, p_correo, fn_hash_clave(p_clave, v_sal), v_sal, v_rol);
    SET p_id_usuario = LAST_INSERT_ID();

    COMMIT;
END$$

-- Comprueba correo y contraseña. Devuelve el id del usuario o lanza 45401.
-- Si el correo no existe igual calcula un hash, para que la respuesta tarde
-- lo mismo y no delate qué correos están registrados.
CREATE PROCEDURE sp_iniciar_sesion(
    IN  p_correo     VARCHAR(150),
    IN  p_clave      VARCHAR(72),
    OUT p_id_usuario INT
)
BEGIN
    DECLARE v_correo VARCHAR(150) DEFAULT LOWER(TRIM(p_correo));
    DECLARE v_id     INT;
    DECLARE v_hash   CHAR(64);
    DECLARE v_sal    CHAR(32);

    SET p_id_usuario = NULL;
    SET v_id   = (SELECT id_usuario FROM Usuario WHERE correo = v_correo);
    SET v_hash = (SELECT clave_hash FROM Usuario WHERE id_usuario = v_id);
    SET v_sal  = (SELECT clave_sal  FROM Usuario WHERE id_usuario = v_id);

    IF v_id IS NULL THEN
        SET v_hash = fn_hash_clave(COALESCE(p_clave, ''), REPEAT('0', 32));
        SIGNAL SQLSTATE '45401' SET MESSAGE_TEXT = 'Correo o contraseña incorrectos';
    END IF;
    IF fn_hash_clave(COALESCE(p_clave, ''), v_sal) <> v_hash THEN
        SIGNAL SQLSTATE '45401' SET MESSAGE_TEXT = 'Correo o contraseña incorrectos';
    END IF;

    SET p_id_usuario = v_id;
END$$

-- Lista de usuarios para el administrador (sin contraseñas).
CREATE PROCEDURE sp_listar_usuarios(IN p_actor INT)
BEGIN
    CALL sp_verificar_permiso(p_actor, 'admin');
    SELECT * FROM vw_usuarios ORDER BY id_usuario;
END$$

-- (Transaccional) El administrador cambia nombre, correo, rol o contraseña
-- de una cuenta. Los parámetros NULL o vacíos dejan el valor anterior.
-- El trigger trg_usuario_bu impide quitar el último administrador.
CREATE PROCEDURE sp_actualizar_usuario(
    IN p_actor      INT,
    IN p_id_usuario INT,
    IN p_nombre     VARCHAR(100),
    IN p_correo     VARCHAR(150),
    IN p_rol        VARCHAR(20),
    IN p_clave      VARCHAR(72)
)
BEGIN
    DECLARE v_sal CHAR(32);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    CALL sp_verificar_permiso(p_actor, 'admin');

    IF NOT EXISTS (SELECT 1 FROM Usuario WHERE id_usuario = p_id_usuario) THEN
        SIGNAL SQLSTATE '45404' SET MESSAGE_TEXT = 'El usuario indicado no existe';
    END IF;
    IF p_actor = p_id_usuario AND NULLIF(TRIM(p_rol), '') IS NOT NULL
       AND TRIM(p_rol) <> (SELECT rol FROM Usuario WHERE id_usuario = p_id_usuario) THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'No puedes cambiar tu propio rol';
    END IF;
    IF EXISTS (SELECT 1 FROM Usuario
                WHERE correo = LOWER(TRIM(p_correo)) AND id_usuario <> p_id_usuario) THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'Ya existe una cuenta con ese correo';
    END IF;
    IF NULLIF(p_clave, '') IS NOT NULL AND CHAR_LENGTH(p_clave) NOT BETWEEN 8 AND 72 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La contraseña debe tener entre 8 y 72 caracteres';
    END IF;

    START TRANSACTION;

    UPDATE Usuario
       SET nombre = COALESCE(NULLIF(TRIM(p_nombre), ''), nombre),
           correo = COALESCE(NULLIF(TRIM(p_correo), ''), correo),
           rol    = COALESCE(NULLIF(TRIM(p_rol), ''), rol)
     WHERE id_usuario = p_id_usuario;

    IF NULLIF(p_clave, '') IS NOT NULL THEN
        SET v_sal = LOWER(HEX(RANDOM_BYTES(16)));
        UPDATE Usuario
           SET clave_sal = v_sal,
               clave_hash = fn_hash_clave(p_clave, v_sal)
         WHERE id_usuario = p_id_usuario;
    END IF;

    COMMIT;
END$$

-- (Transaccional) El administrador elimina una cuenta; su historial se
-- borra por ON DELETE CASCADE. No puede eliminarse a sí mismo y el trigger
-- trg_usuario_bd impide borrar el último administrador.
CREATE PROCEDURE sp_eliminar_usuario(
    IN p_actor      INT,
    IN p_id_usuario INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    CALL sp_verificar_permiso(p_actor, 'admin');

    IF NOT EXISTS (SELECT 1 FROM Usuario WHERE id_usuario = p_id_usuario) THEN
        SIGNAL SQLSTATE '45404' SET MESSAGE_TEXT = 'El usuario indicado no existe';
    END IF;
    IF p_actor = p_id_usuario THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'No puedes eliminar tu propia cuenta';
    END IF;

    START TRANSACTION;
    DELETE FROM Usuario WHERE id_usuario = p_id_usuario;
    COMMIT;
END$$

-- ---------------------------------------------------------------------
-- 4.2 CONTENIDO (editor o admin)
-- ---------------------------------------------------------------------

-- (Transaccional) Registra una palabra completa: Palabra + Lengua_Palabra +
-- Palabra_Cate + Traduccion. Si un paso falla, no queda nada a medias.
CREATE PROCEDURE sp_registrar_palabra(
    IN  p_actor        INT,
    IN  p_escrito      VARCHAR(100),
    IN  p_id_lengua    INT,
    IN  p_id_categoria INT,
    IN  p_traduccion   VARCHAR(255),
    IN  p_contexto     VARCHAR(255),
    OUT p_id_palabra   INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_id_palabra = NULL;

    CALL sp_verificar_permiso(p_actor, 'editor');

    IF p_escrito IS NULL OR TRIM(p_escrito) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La palabra no puede estar vacía';
    END IF;
    IF p_traduccion IS NULL OR TRIM(p_traduccion) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La traducción no puede estar vacía';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Lengua WHERE id_lengua = p_id_lengua) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lengua indicada no existe';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Categoria_gramatical WHERE id_categoria = p_id_categoria) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La categoría gramatical indicada no existe';
    END IF;
    -- Comparación binaria: en lenguas tonales una tilde cambia la palabra.
    IF EXISTS (SELECT 1
                 FROM Palabra p
                 JOIN Lengua_Palabra lp ON lp.id_palabra = p.id_palabra
                WHERE lp.id_lengua = p_id_lengua
                  AND p.escrito = TRIM(p_escrito) COLLATE utf8mb4_bin) THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'La palabra ya está registrada en esa lengua';
    END IF;

    START TRANSACTION;

    INSERT INTO Palabra (escrito) VALUES (p_escrito);
    SET p_id_palabra = LAST_INSERT_ID();

    INSERT INTO Lengua_Palabra (id_lengua, id_palabra)   VALUES (p_id_lengua, p_id_palabra);
    INSERT INTO Palabra_Cate   (id_palabra, id_categoria) VALUES (p_id_palabra, p_id_categoria);
    INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra)
         VALUES (p_contexto, p_traduccion, p_id_palabra);

    COMMIT;
END$$

-- (Transaccional) Corrige la forma escrita de una palabra, sin chocar con
-- otra palabra igual de la misma lengua.
CREATE PROCEDURE sp_actualizar_palabra(
    IN p_actor      INT,
    IN p_id_palabra INT,
    IN p_escrito    VARCHAR(100)
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    CALL sp_verificar_permiso(p_actor, 'editor');

    IF NOT EXISTS (SELECT 1 FROM Palabra WHERE id_palabra = p_id_palabra) THEN
        SIGNAL SQLSTATE '45404' SET MESSAGE_TEXT = 'La palabra indicada no existe';
    END IF;
    IF p_escrito IS NULL OR TRIM(p_escrito) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La palabra no puede estar vacía';
    END IF;
    IF EXISTS (SELECT 1
                 FROM Palabra p
                 JOIN Lengua_Palabra lp ON lp.id_palabra = p.id_palabra
                WHERE lp.id_lengua IN (SELECT id_lengua FROM Lengua_Palabra WHERE id_palabra = p_id_palabra)
                  AND p.id_palabra <> p_id_palabra
                  AND p.escrito = TRIM(p_escrito) COLLATE utf8mb4_bin) THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'La palabra ya está registrada en esa lengua';
    END IF;

    START TRANSACTION;
    UPDATE Palabra SET escrito = p_escrito WHERE id_palabra = p_id_palabra;
    COMMIT;
END$$

-- (Transaccional) Agrega otra traducción al español a una palabra.
CREATE PROCEDURE sp_agregar_traduccion(
    IN  p_actor         INT,
    IN  p_id_palabra    INT,
    IN  p_traduccion    VARCHAR(255),
    IN  p_contexto      VARCHAR(255),
    OUT p_id_traduccion INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_id_traduccion = NULL;

    CALL sp_verificar_permiso(p_actor, 'editor');

    IF NOT EXISTS (SELECT 1 FROM Palabra WHERE id_palabra = p_id_palabra) THEN
        SIGNAL SQLSTATE '45404' SET MESSAGE_TEXT = 'La palabra indicada no existe';
    END IF;
    IF p_traduccion IS NULL OR TRIM(p_traduccion) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La traducción no puede estar vacía';
    END IF;
    IF EXISTS (SELECT 1 FROM Traduccion
                WHERE id_palabra = p_id_palabra AND traduccion = TRIM(p_traduccion)) THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'La palabra ya tiene esa traducción';
    END IF;

    START TRANSACTION;
    INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra)
         VALUES (p_contexto, p_traduccion, p_id_palabra);
    SET p_id_traduccion = LAST_INSERT_ID();
    COMMIT;
END$$

-- (Transaccional) Elimina una palabra y sus traducciones (solo admin).
-- Las filas de Lengua_Palabra, Palabra_Cate y Consulta se borran por
-- ON DELETE CASCADE.
CREATE PROCEDURE sp_eliminar_palabra(
    IN p_actor      INT,
    IN p_id_palabra INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    CALL sp_verificar_permiso(p_actor, 'admin');

    IF NOT EXISTS (SELECT 1 FROM Palabra WHERE id_palabra = p_id_palabra) THEN
        SIGNAL SQLSTATE '45404' SET MESSAGE_TEXT = 'La palabra indicada no existe';
    END IF;

    START TRANSACTION;
    DELETE FROM Traduccion WHERE id_palabra = p_id_palabra;
    DELETE FROM Palabra    WHERE id_palabra = p_id_palabra;
    COMMIT;
END$$

-- (Transaccional) Registra una lengua nueva.
CREATE PROCEDURE sp_registrar_lengua(
    IN  p_actor     INT,
    IN  p_nombre    VARCHAR(100),
    IN  p_familia   VARCHAR(100),
    IN  p_vitalidad INT,
    OUT p_id_lengua INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_id_lengua = NULL;

    CALL sp_verificar_permiso(p_actor, 'editor');

    IF p_nombre IS NULL OR TRIM(p_nombre) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre de la lengua es obligatorio';
    END IF;
    IF p_vitalidad IS NULL OR p_vitalidad NOT BETWEEN 0 AND 100 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La vitalidad debe estar entre 0 y 100';
    END IF;
    IF EXISTS (SELECT 1 FROM Lengua WHERE nombre_lengua = TRIM(p_nombre)) THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'Ya existe una lengua con ese nombre';
    END IF;

    START TRANSACTION;
    INSERT INTO Lengua (nombre_lengua, familia_linguistica, estado_vitalidad)
         VALUES (TRIM(p_nombre), NULLIF(TRIM(p_familia), ''), p_vitalidad);
    SET p_id_lengua = LAST_INSERT_ID();
    COMMIT;
END$$

-- (Transaccional) Registra un pueblo indígena y su primer territorio
-- (Pueblo_indigena + Ubicacion).
CREATE PROCEDURE sp_registrar_pueblo(
    IN  p_actor            INT,
    IN  p_nombre           VARCHAR(100),
    IN  p_autodenominacion VARCHAR(100),
    IN  p_poblacion        INT,
    IN  p_vitalidad        INT,
    IN  p_id_lengua        INT,
    IN  p_id_region        INT,
    OUT p_id_pueblo        INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_id_pueblo = NULL;

    CALL sp_verificar_permiso(p_actor, 'editor');

    IF p_nombre IS NULL OR TRIM(p_nombre) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre del pueblo es obligatorio';
    END IF;
    IF p_vitalidad IS NULL OR p_vitalidad NOT BETWEEN 0 AND 100 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La vitalidad debe estar entre 0 y 100';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Lengua WHERE id_lengua = p_id_lengua) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La lengua indicada no existe';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM Region WHERE id_region = p_id_region) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La región indicada no existe';
    END IF;

    START TRANSACTION;

    INSERT INTO Pueblo_indigena (nombre_pueblo, autodenominacion, poblacion_estimada, estado_vitalidad, id_lengua)
         VALUES (TRIM(p_nombre), NULLIF(TRIM(p_autodenominacion), ''), p_poblacion, p_vitalidad, p_id_lengua);
    SET p_id_pueblo = LAST_INSERT_ID();

    INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (p_id_region, p_id_pueblo);

    COMMIT;
END$$

-- (Transaccional) Crea un dato cultural y lo asocia a un pueblo
-- (Datos_culturales + Curiosidades).
CREATE PROCEDURE sp_asociar_dato_cultural(
    IN  p_actor       INT,
    IN  p_tipo        VARCHAR(100),
    IN  p_descripcion VARCHAR(500),
    IN  p_id_pueblo   INT,
    OUT p_id_dato     INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_id_dato = NULL;

    CALL sp_verificar_permiso(p_actor, 'editor');

    IF NOT EXISTS (SELECT 1 FROM Pueblo_indigena WHERE id_pueblo = p_id_pueblo) THEN
        SIGNAL SQLSTATE '45404' SET MESSAGE_TEXT = 'El pueblo indicado no existe';
    END IF;
    IF p_tipo IS NULL OR TRIM(p_tipo) = '' OR p_descripcion IS NULL OR TRIM(p_descripcion) = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El tipo y la descripción del dato son obligatorios';
    END IF;

    START TRANSACTION;

    INSERT INTO Datos_culturales (tipo_dato, descripcion) VALUES (TRIM(p_tipo), TRIM(p_descripcion));
    SET p_id_dato = LAST_INSERT_ID();

    INSERT INTO Curiosidades (id_pueblo, id_dato) VALUES (p_id_pueblo, p_id_dato);

    COMMIT;
END$$

-- ---------------------------------------------------------------------
-- 4.3 CONSULTAS: búsqueda, traductor e historial
-- ---------------------------------------------------------------------

-- (Solo lectura) Busca una palabra por su forma escrita o por su
-- significado en español (búsqueda parcial, sin tildes ni mayúsculas).
-- Primero las coincidencias exactas.
CREATE PROCEDURE sp_buscar_palabra(IN p_termino VARCHAR(150))
BEGIN
    DECLARE v_termino VARCHAR(150) DEFAULT TRIM(p_termino);

    IF v_termino IS NULL OR v_termino = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Escribe una palabra para buscar';
    END IF;

    SELECT *
      FROM vw_diccionario
     WHERE escrito    LIKE CONCAT('%', v_termino, '%')
        OR traduccion LIKE CONCAT('%', v_termino, '%')
     ORDER BY (escrito = v_termino OR traduccion = v_termino) DESC, nombre_lengua, escrito;
END$$

-- (Solo lectura) Palabras de OTRAS lenguas que comparten algún significado
-- con la palabra dada (sección "En otras lenguas" de la ficha).
CREATE PROCEDURE sp_equivalentes_palabra(IN p_id_palabra INT)
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Palabra WHERE id_palabra = p_id_palabra) THEN
        SIGNAL SQLSTATE '45404' SET MESSAGE_TEXT = 'La palabra indicada no existe';
    END IF;

    SELECT v.*
      FROM vw_diccionario v
     WHERE v.id_palabra <> p_id_palabra
       AND v.traduccion IN (SELECT traduccion FROM Traduccion WHERE id_palabra = p_id_palabra)
     ORDER BY v.nombre_lengua, v.escrito;
END$$

-- Auxiliar del traductor: copia a tmp_resultado las acepciones de
-- vw_diccionario que coinciden con p_buscado.
--   p_prefijo = 0 -> coincidencia exacta; 1 -> palabras que empiezan así.
--   p_direccion 'es' compara con la traducción; 'ind' con la forma escrita.
CREATE PROCEDURE sp_traducir_coincidencias(
    IN  p_segmento  INT,
    IN  p_fragmento VARCHAR(500),
    IN  p_buscado   VARCHAR(500),
    IN  p_prefijo   TINYINT,
    IN  p_direccion VARCHAR(3),
    IN  p_id_lengua INT,
    OUT p_filas     INT
)
BEGIN
    INSERT INTO tmp_resultado (segmento, fragmento, funcional, id_traduccion, id_palabra, escrito,
                               id_lengua, nombre_lengua, familia_linguistica, categorias,
                               traduccion, contexto_ejemplo)
    SELECT p_segmento, p_fragmento, 0, d.id_traduccion, d.id_palabra, d.escrito,
           d.id_lengua, d.nombre_lengua, d.familia_linguistica, d.categorias,
           d.traduccion, d.contexto_ejemplo
      FROM vw_diccionario d
     WHERE (p_id_lengua IS NULL OR d.id_lengua = p_id_lengua)
       AND IF(p_direccion = 'ind', d.escrito, d.traduccion)
           LIKE IF(p_prefijo = 1, CONCAT(p_buscado, '%'), p_buscado)
     ORDER BY d.nombre_lengua, d.escrito;
    SET p_filas = ROW_COUNT();
END$$

-- (Solo lectura) TRADUCTOR palabra por palabra.
--   p_direccion 'es'  : español -> lengua indígena (busca en la traducción)
--               'ind' : lengua indígena -> español (busca en la forma escrita)
--   p_id_lengua NULL  : busca en todas las lenguas.
-- Reglas, de izquierda a derecha:
--   1. Divide el texto en palabras (máximo 40).
--   2. Prueba frases de 3 y luego 2 palabras ("uma kiwe"); solo exactas.
--   3. Si no hay frase, toma la palabra sola:
--      a. en español, salta artículos y preposiciones (fn_es_palabra_funcional);
--      b. coincidencia exacta;
--      c. en español, prueba el singular ("lunas" -> "luna", "flores" -> "flor");
--      d. si tiene 4 letras o más, palabras que empiezan igual.
-- Devuelve una fila por opción encontrada; segmento agrupa las filas de
-- cada trozo del texto. Un trozo sin traducción devuelve una sola fila con
-- las columnas del diccionario en NULL.
CREATE PROCEDURE sp_traducir(
    IN p_texto     VARCHAR(500),
    IN p_id_lengua INT,
    IN p_direccion VARCHAR(3)
)
BEGIN
    DECLARE v_patron  VARCHAR(40) DEFAULT '[\\p{L}\\p{M}\\p{N}''’-]+';
    DECLARE v_dir     VARCHAR(3)  DEFAULT IF(p_direccion = 'ind', 'ind', 'es');
    DECLARE v_total   INT DEFAULT 0;
    DECLARE v_i       INT DEFAULT 1;
    DECLARE v_n       INT;
    DECLARE v_seg     INT DEFAULT 0;
    DECLARE v_filas   INT DEFAULT 0;
    DECLARE v_frase   VARCHAR(500);
    DECLARE v_palabra VARCHAR(100);
    DECLARE v_largo   INT;

    IF p_texto IS NULL OR TRIM(p_texto) = '' OR CHAR_LENGTH(p_texto) > 500 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El texto debe tener entre 1 y 500 caracteres';
    END IF;

    DROP TEMPORARY TABLE IF EXISTS tmp_tokens;
    DROP TEMPORARY TABLE IF EXISTS tmp_resultado;
    CREATE TEMPORARY TABLE tmp_tokens (
        pos     INT PRIMARY KEY,
        palabra VARCHAR(100)
    );
    CREATE TEMPORARY TABLE tmp_resultado (
        orden               INT AUTO_INCREMENT PRIMARY KEY,
        segmento            INT,
        fragmento           VARCHAR(500),
        funcional           TINYINT,
        id_traduccion       INT,
        id_palabra          INT,
        escrito             VARCHAR(100),
        id_lengua           INT,
        nombre_lengua       VARCHAR(100),
        familia_linguistica VARCHAR(100),
        categorias          VARCHAR(500),
        traduccion          VARCHAR(255),
        contexto_ejemplo    VARCHAR(255)
    );

    -- 1. Palabras del texto (letras con tilde, ʉ, ë, apóstrofos y guiones).
    SET v_palabra = REGEXP_SUBSTR(p_texto, v_patron, 1, 1);
    WHILE v_palabra IS NOT NULL AND v_total < 40 DO
        SET v_total = v_total + 1;
        INSERT INTO tmp_tokens (pos, palabra) VALUES (v_total, LEFT(v_palabra, 100));
        SET v_palabra = REGEXP_SUBSTR(p_texto, v_patron, 1, v_total + 1);
    END WHILE;

    WHILE v_i <= v_total DO
        SET v_filas = 0;
        SET v_n = LEAST(3, v_total - v_i + 1);

        -- 2. Frases de 3 y 2 palabras.
        WHILE v_n >= 2 AND v_filas = 0 DO
            SET v_frase = (SELECT GROUP_CONCAT(palabra ORDER BY pos SEPARATOR ' ')
                             FROM tmp_tokens WHERE pos BETWEEN v_i AND v_i + v_n - 1);
            CALL sp_traducir_coincidencias(v_seg, v_frase, v_frase, 0, v_dir, p_id_lengua, v_filas);
            IF v_filas = 0 THEN
                SET v_n = v_n - 1;
            END IF;
        END WHILE;

        -- 3. Palabra sola.
        IF v_filas = 0 THEN
            SET v_n = 1;
            SET v_palabra = (SELECT palabra FROM tmp_tokens WHERE pos = v_i);
            SET v_largo = CHAR_LENGTH(v_palabra);

            IF v_dir = 'es' AND fn_es_palabra_funcional(v_palabra) THEN
                INSERT INTO tmp_resultado (segmento, fragmento, funcional) VALUES (v_seg, v_palabra, 1);
                SET v_filas = 1;
            ELSE
                CALL sp_traducir_coincidencias(v_seg, v_palabra, v_palabra, 0, v_dir, p_id_lengua, v_filas);
                IF v_filas = 0 AND v_dir = 'es' AND v_palabra LIKE '%es' AND v_largo >= 4 THEN
                    CALL sp_traducir_coincidencias(v_seg, v_palabra, LEFT(v_palabra, v_largo - 2),
                                                   0, v_dir, p_id_lengua, v_filas);
                END IF;
                IF v_filas = 0 AND v_dir = 'es' AND v_palabra LIKE '%s' AND v_largo >= 3 THEN
                    CALL sp_traducir_coincidencias(v_seg, v_palabra, LEFT(v_palabra, v_largo - 1),
                                                   0, v_dir, p_id_lengua, v_filas);
                END IF;
                IF v_filas = 0 AND v_largo >= 4 THEN
                    CALL sp_traducir_coincidencias(v_seg, v_palabra, v_palabra, 1, v_dir, p_id_lengua, v_filas);
                END IF;
                IF v_filas = 0 THEN
                    INSERT INTO tmp_resultado (segmento, fragmento, funcional) VALUES (v_seg, v_palabra, 0);
                END IF;
            END IF;
        END IF;

        SET v_i   = v_i + v_n;
        SET v_seg = v_seg + 1;
    END WHILE;

    SELECT segmento, fragmento, funcional, id_traduccion, id_palabra, escrito, id_lengua,
           nombre_lengua, familia_linguistica, categorias, traduccion, contexto_ejemplo
      FROM tmp_resultado
     ORDER BY segmento, orden;

    DROP TEMPORARY TABLE tmp_tokens;
    DROP TEMPORARY TABLE tmp_resultado;
END$$

-- (Transaccional) Registra una búsqueda del usuario con sesión iniciada.
-- El trigger trg_historial_ai vincula automáticamente las palabras
-- encontradas (tabla Consulta). Devuelve el id de la consulta y cuántas
-- palabras coincidieron.
CREATE PROCEDURE sp_registrar_busqueda(
    IN  p_actor         INT,
    IN  p_termino       VARCHAR(150),
    OUT p_id_consulta   INT,
    OUT p_coincidencias INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SET p_id_consulta = NULL;
    SET p_coincidencias = 0;

    CALL sp_verificar_permiso(p_actor, 'sesion');

    START TRANSACTION;

    INSERT INTO Historial (fecha_hora, termino_buscado, id_usuario)
         VALUES (NOW(), p_termino, p_actor);
    SET p_id_consulta = LAST_INSERT_ID();

    SET p_coincidencias = (SELECT COUNT(*) FROM Consulta WHERE id_consulta = p_id_consulta);

    COMMIT;
END$$

-- Acepciones de las palabras que encontró una búsqueda. Solo el dueño de
-- la búsqueda puede verlas.
CREATE PROCEDURE sp_resultados_busqueda(
    IN p_actor       INT,
    IN p_id_consulta INT
)
BEGIN
    CALL sp_verificar_permiso(p_actor, 'sesion');

    IF NOT EXISTS (SELECT 1 FROM Historial
                    WHERE id_consulta = p_id_consulta AND id_usuario = p_actor) THEN
        SIGNAL SQLSTATE '45404' SET MESSAGE_TEXT = 'La búsqueda indicada no existe';
    END IF;

    SELECT v.*
      FROM vw_diccionario v
      JOIN Consulta c ON c.id_palabra = v.id_palabra
     WHERE c.id_consulta = p_id_consulta
     ORDER BY v.nombre_lengua, v.escrito;
END$$

-- Historial del usuario con sesión iniciada, de lo más reciente a lo más
-- antiguo (una fila por palabra encontrada).
CREATE PROCEDURE sp_historial_usuario(IN p_actor INT)
BEGIN
    CALL sp_verificar_permiso(p_actor, 'sesion');

    SELECT id_consulta, fecha_hora, termino_buscado, id_palabra, escrito
      FROM vw_historial_detalle
     WHERE id_usuario = p_actor
     ORDER BY fecha_hora DESC, id_consulta DESC, escrito;
END$$

-- Resumen de la cuenta del usuario con sesión iniciada.
CREATE PROCEDURE sp_resumen_usuario(IN p_actor INT)
BEGIN
    CALL sp_verificar_permiso(p_actor, 'sesion');

    SELECT * FROM vw_resumen_usuarios WHERE id_usuario = p_actor;
END$$

-- Todas las búsquedas de todos los usuarios (solo admin).
CREATE PROCEDURE sp_listar_busquedas(IN p_actor INT)
BEGIN
    CALL sp_verificar_permiso(p_actor, 'admin');

    SELECT id_consulta, fecha_hora, termino_buscado, id_usuario, nombre_usuario,
           COUNT(id_palabra) AS coincidencias
      FROM vw_historial_detalle
     GROUP BY id_consulta, fecha_hora, termino_buscado, id_usuario, nombre_usuario
     ORDER BY fecha_hora DESC, id_consulta DESC;
END$$

-- =====================================================================
-- 5. TRIGGERS
-- =====================================================================

-- Usuario: normaliza nombre y correo, valida el formato del correo y pone
-- la fecha de registro si no se envía.
CREATE TRIGGER trg_usuario_bi
BEFORE INSERT ON Usuario
FOR EACH ROW
BEGIN
    SET NEW.nombre = TRIM(NEW.nombre);
    SET NEW.correo = LOWER(TRIM(NEW.correo));
    IF NEW.nombre = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El nombre es obligatorio';
    END IF;
    IF NEW.correo NOT LIKE '%_@_%._%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El correo no tiene un formato válido';
    END IF;
    IF NEW.fecha_registro IS NULL THEN
        SET NEW.fecha_registro = CURDATE();
    END IF;
END$$

-- Usuario: misma normalización al actualizar y nunca dejar el sistema sin
-- administrador.
CREATE TRIGGER trg_usuario_bu
BEFORE UPDATE ON Usuario
FOR EACH ROW
BEGIN
    SET NEW.nombre = TRIM(NEW.nombre);
    SET NEW.correo = LOWER(TRIM(NEW.correo));
    IF NEW.correo NOT LIKE '%_@_%._%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El correo no tiene un formato válido';
    END IF;
    IF OLD.rol = 'admin' AND NEW.rol <> 'admin'
       AND (SELECT COUNT(*) FROM Usuario WHERE rol = 'admin') <= 1 THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'Debe quedar al menos un administrador';
    END IF;
END$$

-- Usuario: no se puede borrar el último administrador.
CREATE TRIGGER trg_usuario_bd
BEFORE DELETE ON Usuario
FOR EACH ROW
BEGIN
    IF OLD.rol = 'admin' AND (SELECT COUNT(*) FROM Usuario WHERE rol = 'admin') <= 1 THEN
        SIGNAL SQLSTATE '45409' SET MESSAGE_TEXT = 'Debe quedar al menos un administrador';
    END IF;
END$$

-- Palabra: limpia la forma escrita y rechaza palabras vacías.
CREATE TRIGGER trg_palabra_bi
BEFORE INSERT ON Palabra
FOR EACH ROW
BEGIN
    SET NEW.escrito = TRIM(NEW.escrito);
    IF NEW.escrito = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La palabra no puede estar vacía';
    END IF;
END$$

CREATE TRIGGER trg_palabra_bu
BEFORE UPDATE ON Palabra
FOR EACH ROW
BEGIN
    SET NEW.escrito = TRIM(NEW.escrito);
    IF NEW.escrito = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La palabra no puede estar vacía';
    END IF;
END$$

-- Traduccion: limpia espacios, guarda el ejemplo vacío como NULL y
-- rechaza traducciones vacías.
CREATE TRIGGER trg_traduccion_bi
BEFORE INSERT ON Traduccion
FOR EACH ROW
BEGIN
    SET NEW.traduccion       = TRIM(NEW.traduccion);
    SET NEW.contexto_ejemplo = NULLIF(TRIM(NEW.contexto_ejemplo), '');
    IF NEW.traduccion = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La traducción no puede estar vacía';
    END IF;
END$$

-- Historial: normaliza el término buscado y pone la fecha actual si no viene.
CREATE TRIGGER trg_historial_bi
BEFORE INSERT ON Historial
FOR EACH ROW
BEGIN
    SET NEW.termino_buscado = LOWER(TRIM(NEW.termino_buscado));
    IF NEW.termino_buscado IS NULL OR NEW.termino_buscado = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El término de búsqueda no puede estar vacío';
    END IF;
    IF NEW.fecha_hora IS NULL THEN
        SET NEW.fecha_hora = NOW();
    END IF;
END$$

-- Historial: llena la tabla intermedia Consulta. Vincula la búsqueda con
-- todas las palabras cuya forma escrita o traducción coincide con el término.
-- Ej.: buscar "sol" vincula sua (muisca), kaꞌi (wayuunaiki), pych (namtrik)...
CREATE TRIGGER trg_historial_ai
AFTER INSERT ON Historial
FOR EACH ROW
BEGIN
    INSERT IGNORE INTO Consulta (id_palabra, id_consulta)
    SELECT DISTINCT p.id_palabra, NEW.id_consulta
      FROM Palabra p
      LEFT JOIN Traduccion t ON t.id_palabra = p.id_palabra
     WHERE p.escrito    = NEW.termino_buscado
        OR t.traduccion = NEW.termino_buscado;
END$$

DELIMITER ;
