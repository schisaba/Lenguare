-- =====================================================================
--  LENGUARE - demo_objetos.sql
--  Guion para mostrar en vivo (MySQL Workbench) que la lógica está en la
--  base de datos. Ejecutar bloque por bloque con el usuario root o
--  admin_lenguare, conectado a localhost:3307.
--  Usuarios de la web: 1 = Laura (admin), 2 = Andrés (editor),
--                      4 = Julián (lector), NULL = sin sesión.
--  Al terminar se puede volver a los datos iniciales con:
--      docker compose down -v ; docker compose up -d
-- =====================================================================
USE lenguare;

-- ---------------------------------------------------------------------
-- 1. VISTAS: consultas guardadas que la aplicación lee como tablas.
-- ---------------------------------------------------------------------
SELECT * FROM vw_estado_lenguas ORDER BY estado_vitalidad;   -- usa fn_nivel_riesgo
SELECT * FROM vw_usuarios;                                    -- sin contraseñas
SELECT * FROM vw_resumen_usuarios;                            -- agregaciones por usuario

-- ---------------------------------------------------------------------
-- 2. FUNCIONES
-- ---------------------------------------------------------------------
SELECT fn_nivel_riesgo(35)           AS riesgo_35,          -- Severamente en peligro
       fn_total_palabras_lengua(3)   AS palabras_nasa,      -- 64
       fn_tiene_permiso(2, 'editor') AS andres_edita,       -- 1
       fn_tiene_permiso(4, 'editor') AS julian_edita;       -- 0

-- La contraseña se guarda cifrada: misma clave, hash distinto por la sal.
SELECT id_usuario, correo, clave_sal, LEFT(clave_hash, 20) AS hash_inicio
  FROM Usuario WHERE id_usuario IN (1, 2);

-- ---------------------------------------------------------------------
-- 3. SEGURIDAD: inicio de sesión y permisos dentro de la base
-- ---------------------------------------------------------------------
CALL sp_iniciar_sesion('laura.gomez@example.com', 'Lenguare2026', @id);
SELECT @id AS usuario_que_entro;                              -- 1
-- CALL sp_iniciar_sesion('laura.gomez@example.com', 'otra', @id);   -- ERROR 45401

-- Un lector intenta agregar una palabra -> ERROR 45403 (sin permiso)
-- CALL sp_registrar_palabra(4, 'nueva', 1, 1, 'algo', NULL, @x);

-- ---------------------------------------------------------------------
-- 4. PROCEDIMIENTO CON TRANSACCIÓN Y ROLLBACK
--    sp_registrar_palabra escribe en 4 tablas. Si algo falla, no queda nada.
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS palabras_antes FROM Palabra;
-- Falla porque "sua" ya existe en muisca -> ROLLBACK, ERROR 45409
-- CALL sp_registrar_palabra(2, 'sua', 1, 1, 'sol', NULL, @x);
SELECT COUNT(*) AS palabras_despues_del_error FROM Palabra;   -- igual que antes

CALL sp_registrar_palabra(2, '  demo  ', 1, 1, ' prueba ', '', @x);
SELECT * FROM vw_diccionario WHERE id_palabra = @x;           -- el trigger limpió los espacios
SELECT * FROM Lengua_Palabra WHERE id_palabra = @x;           -- tabla puente llena sola
SELECT * FROM Palabra_Cate   WHERE id_palabra = @x;

-- ---------------------------------------------------------------------
-- 5. TRIGGER que llena la tabla intermedia Consulta
-- ---------------------------------------------------------------------
CALL sp_registrar_busqueda(4, '  AGUA ', @consulta, @n);
SELECT @consulta AS id_consulta, @n AS palabras_encontradas;  -- 7
SELECT * FROM vw_historial_detalle WHERE id_consulta = @consulta;

-- ---------------------------------------------------------------------
-- 6. TRADUCTOR completo dentro de MySQL
-- ---------------------------------------------------------------------
CALL sp_traducir('el sol y la luna', NULL, 'es');   -- "el", "y", "la" marcados como funcionales
CALL sp_traducir('uma kiwe', NULL, 'ind');          -- frase de dos palabras: Madre Tierra
CALL sp_traducir('lunas', 6, 'es');                 -- plural -> busca "luna" en tikuna

-- ---------------------------------------------------------------------
-- 7. TRIGGER de regla de negocio: siempre debe quedar un administrador
-- ---------------------------------------------------------------------
-- UPDATE Usuario SET rol = 'lector' WHERE id_usuario = 1;    -- ERROR 45409

-- ---------------------------------------------------------------------
-- 8. ÍNDICES: el plan de ejecución muestra que se usan
-- ---------------------------------------------------------------------
EXPLAIN SELECT * FROM Palabra    WHERE escrito = 'sua';                 -- idx_palabra_escrito
EXPLAIN SELECT * FROM Traduccion WHERE traduccion = 'sol';              -- idx_traduccion_texto
EXPLAIN SELECT * FROM Historial  WHERE id_usuario = 1 ORDER BY fecha_hora; -- idx_historial_usuario_fecha

-- ---------------------------------------------------------------------
-- 9. ROLES: el backend no puede escribir en las tablas
-- ---------------------------------------------------------------------
SHOW GRANTS FOR 'app_lenguare'@'%' USING 'rol_aplicacion';
