-- =====================================================================
--  LENGUARE - 02_objetos.sql
--  Índices, funciones, vistas, procedimientos almacenados y triggers.
--  Se ejecuta ANTES de cargar los datos, para que los triggers y
--  procedimientos llenen automáticamente las tablas intermedias.
-- =====================================================================
SET NAMES utf8mb4;
USE lenguare;

-- =====================================================================
-- 1. ÍNDICES
-- =====================================================================
-- (1) Búsqueda exacta por forma escrita de la palabra. La usan el trigger
--     trg_historial_ai, sp_buscar_palabra y la validación de duplicados
--     de sp_registrar_palabra. Sin índice, cada búsqueda recorre la tabla.
CREATE INDEX idx_palabra_escrito ON Palabra (escrito);

-- (2) Búsqueda exacta por el significado en español ("¿cómo se dice sol?").
--     Es el filtro más frecuente del diccionario y del trigger de historial.
CREATE INDEX idx_traduccion_texto ON Traduccion (traduccion);

-- (3) Búsqueda de texto libre sobre traducciones y ejemplos de uso
--     (MATCH ... AGAINST). Un LIKE '%texto%' no puede usar índices B-Tree.
CREATE FULLTEXT INDEX ft_traduccion_contexto ON Traduccion (traduccion, contexto_ejemplo);

-- (4) Historial de un usuario ordenado por fecha. Índice compuesto: filtra
--     por id_usuario y entrega las filas ya ordenadas por fecha_hora.
CREATE INDEX idx_historial_usuario_fecha ON Historial (id_usuario, fecha_hora);

-- (5) Filtro de lenguas por rango de vitalidad (lenguas en riesgo).
CREATE INDEX idx_lengua_vitalidad ON Lengua (estado_vitalidad);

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
    DECLARE v_total INT DEFAULT 0;
    SELECT COUNT(*) INTO v_total
      FROM Lengua_Palabra
     WHERE id_lengua = p_id_lengua;
    RETURN v_total;
END$$

-- Porcentaje de búsquedas de un usuario que encontraron al menos una palabra.
CREATE FUNCTION fn_tasa_exito_usuario(p_id_usuario INT)
RETURNS DECIMAL(5,2)
READS SQL DATA
BEGIN
    DECLARE v_total   INT DEFAULT 0;
    DECLARE v_exitosas INT DEFAULT 0;

    SELECT COUNT(*) INTO v_total
      FROM Historial
     WHERE id_usuario = p_id_usuario;

    IF v_total = 0 THEN
        RETURN 0;
    END IF;

    SELECT COUNT(DISTINCT h.id_consulta) INTO v_exitosas
      FROM Historial h
      JOIN Consulta c ON c.id_consulta = h.id_consulta
     WHERE h.id_usuario = p_id_usuario;

    RETURN ROUND(v_exitosas * 100 / v_total, 2);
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

DELIMITER $$

-- =====================================================================
-- 4. PROCEDIMIENTOS ALMACENADOS
--    Los de escritura usan transacción: si algo falla, ROLLBACK y se
--    relanza el error (RESIGNAL) para que el backend lo reciba.
-- =====================================================================

-- (Transaccional) Registra una palabra completa: Palabra + Lengua_Palabra +
-- Palabra_Cate + Traduccion. Si un paso falla, no queda nada a medias.
CREATE PROCEDURE sp_registrar_palabra(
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

    START TRANSACTION;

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
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La palabra ya está registrada en esa lengua';
    END IF;

    INSERT INTO Palabra (escrito) VALUES (TRIM(p_escrito));
    SET p_id_palabra = LAST_INSERT_ID();

    INSERT INTO Lengua_Palabra (id_lengua, id_palabra)   VALUES (p_id_lengua, p_id_palabra);
    INSERT INTO Palabra_Cate   (id_palabra, id_categoria) VALUES (p_id_palabra, p_id_categoria);
    INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra)
         VALUES (NULLIF(TRIM(p_contexto), ''), TRIM(p_traduccion), p_id_palabra);

    COMMIT;
END$$

-- (Transaccional) Registra un pueblo indígena y su primer territorio
-- (Pueblo_indigena + Ubicacion).
CREATE PROCEDURE sp_registrar_pueblo(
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

    START TRANSACTION;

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

    INSERT INTO Pueblo_indigena (nombre_pueblo, autodenominacion, poblacion_estimada, estado_vitalidad, id_lengua)
         VALUES (TRIM(p_nombre), NULLIF(TRIM(p_autodenominacion), ''), p_poblacion, p_vitalidad, p_id_lengua);
    SET p_id_pueblo = LAST_INSERT_ID();

    INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (p_id_region, p_id_pueblo);

    COMMIT;
END$$

-- (Transaccional) Crea un dato cultural y lo asocia a un pueblo
-- (Datos_culturales + Curiosidades).
CREATE PROCEDURE sp_asociar_dato_cultural(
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

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM Pueblo_indigena WHERE id_pueblo = p_id_pueblo) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El pueblo indicado no existe';
    END IF;

    INSERT INTO Datos_culturales (tipo_dato, descripcion) VALUES (TRIM(p_tipo), TRIM(p_descripcion));
    SET p_id_dato = LAST_INSERT_ID();

    INSERT INTO Curiosidades (id_pueblo, id_dato) VALUES (p_id_pueblo, p_id_dato);

    COMMIT;
END$$

-- (Transaccional) Registra una búsqueda de un usuario. El trigger
-- trg_historial_ai vincula automáticamente las palabras encontradas
-- (tabla Consulta). Devuelve el id de la consulta y cuántas coincidieron.
CREATE PROCEDURE sp_registrar_busqueda(
    IN  p_id_usuario    INT,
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

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM Usuario WHERE id_usuario = p_id_usuario) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El usuario indicado no existe';
    END IF;

    INSERT INTO Historial (fecha_hora, termino_buscado, id_usuario)
         VALUES (NOW(), p_termino, p_id_usuario);
    SET p_id_consulta = LAST_INSERT_ID();

    SELECT COUNT(*) INTO p_coincidencias
      FROM Consulta
     WHERE id_consulta = p_id_consulta;

    COMMIT;
END$$

-- (Transaccional) Elimina una palabra y sus traducciones. Las filas de
-- Lengua_Palabra, Palabra_Cate y Consulta se borran por ON DELETE CASCADE.
CREATE PROCEDURE sp_eliminar_palabra(IN p_id_palabra INT)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;

    IF NOT EXISTS (SELECT 1 FROM Palabra WHERE id_palabra = p_id_palabra) THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La palabra indicada no existe';
    END IF;

    DELETE FROM Traduccion WHERE id_palabra = p_id_palabra;
    DELETE FROM Palabra    WHERE id_palabra = p_id_palabra;

    COMMIT;
END$$

-- (Solo lectura) Busca una palabra por su forma escrita o por su
-- significado en español (búsqueda parcial, sin tildes ni mayúsculas).
CREATE PROCEDURE sp_buscar_palabra(IN p_termino VARCHAR(150))
BEGIN
    SELECT *
      FROM vw_diccionario
     WHERE escrito    LIKE CONCAT('%', TRIM(p_termino), '%')
        OR traduccion LIKE CONCAT('%', TRIM(p_termino), '%')
     ORDER BY nombre_lengua, escrito;
END$$

-- (Solo lectura) Traductor. p_direccion = 'es'  : español -> lengua indígena
--                                       = 'ind' : lengua indígena -> español
-- p_id_lengua NULL = todas las lenguas. Primero busca coincidencia exacta;
-- si no hay ninguna, busca palabras que empiecen por el texto.
CREATE PROCEDURE sp_traducir(
    IN p_texto     VARCHAR(150),
    IN p_id_lengua INT,
    IN p_direccion VARCHAR(3)
)
BEGIN
    DECLARE v_texto  VARCHAR(150) DEFAULT TRIM(p_texto);
    DECLARE v_exacta INT DEFAULT 0;

    IF p_direccion = 'ind' THEN
        SELECT COUNT(*) INTO v_exacta
          FROM vw_diccionario
         WHERE escrito = v_texto
           AND (p_id_lengua IS NULL OR id_lengua = p_id_lengua);

        SELECT *
          FROM vw_diccionario
         WHERE (p_id_lengua IS NULL OR id_lengua = p_id_lengua)
           AND (escrito = v_texto OR (v_exacta = 0 AND escrito LIKE CONCAT(v_texto, '%')))
         ORDER BY nombre_lengua, escrito;
    ELSE
        SELECT COUNT(*) INTO v_exacta
          FROM vw_diccionario
         WHERE traduccion = v_texto
           AND (p_id_lengua IS NULL OR id_lengua = p_id_lengua);

        SELECT *
          FROM vw_diccionario
         WHERE (p_id_lengua IS NULL OR id_lengua = p_id_lengua)
           AND (traduccion = v_texto OR (v_exacta = 0 AND traduccion LIKE CONCAT(v_texto, '%')))
         ORDER BY nombre_lengua, escrito;
    END IF;
END$$

-- =====================================================================
-- 5. TRIGGERS
-- =====================================================================

-- Normaliza el usuario: correo en minúsculas, valida formato y asigna la
-- fecha de registro si no se envía.
CREATE TRIGGER trg_usuario_bi
BEFORE INSERT ON Usuario
FOR EACH ROW
BEGIN
    SET NEW.nombre = TRIM(NEW.nombre);
    SET NEW.correo = LOWER(TRIM(NEW.correo));
    IF NEW.correo NOT LIKE '%_@_%._%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El correo no tiene un formato válido';
    END IF;
    IF NEW.fecha_registro IS NULL THEN
        SET NEW.fecha_registro = CURDATE();
    END IF;
END$$

CREATE TRIGGER trg_usuario_bu
BEFORE UPDATE ON Usuario
FOR EACH ROW
BEGIN
    SET NEW.nombre = TRIM(NEW.nombre);
    SET NEW.correo = LOWER(TRIM(NEW.correo));
    IF NEW.correo NOT LIKE '%_@_%._%' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'El correo no tiene un formato válido';
    END IF;
END$$

-- Limpia la forma escrita y rechaza palabras vacías.
CREATE TRIGGER trg_palabra_bi
BEFORE INSERT ON Palabra
FOR EACH ROW
BEGIN
    SET NEW.escrito = TRIM(NEW.escrito);
    IF NEW.escrito = '' THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'La palabra no puede estar vacía';
    END IF;
END$$

-- Normaliza el término buscado y pone la fecha actual si no viene.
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

-- Llena la tabla intermedia Consulta: vincula la búsqueda con todas las
-- palabras cuya forma escrita o traducción coincide con el término.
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
