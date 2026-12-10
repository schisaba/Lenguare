-- =====================================================================
--  LENGUARE - 04_roles.sql : roles, usuarios de base de datos y permisos
--  Las contraseñas son valores de PRUEBA para el entorno académico.
--
--  Idea central: NINGÚN rol, salvo el administrador de la base, escribe
--  directamente en las tablas. Toda escritura pasa por un procedimiento
--  almacenado, que valida los datos y revisa los permisos. Los
--  procedimientos se ejecutan con los privilegios de quien los creó
--  (SQL SECURITY DEFINER), por eso basta con darles EXECUTE.
-- =====================================================================
USE lenguare;

-- Permite reejecutar el script.
DROP USER IF EXISTS 'admin_lenguare'@'%', 'app_lenguare'@'%',
                    'linguista_ana'@'%', 'linguista_jose'@'%',
                    'consultor_web'@'%', 'consultor_invitado'@'%';
DROP ROLE IF EXISTS 'rol_admin', 'rol_editor', 'rol_consultor', 'rol_aplicacion';

CREATE ROLE 'rol_admin', 'rol_editor', 'rol_consultor', 'rol_aplicacion';

-- ---------------------------------------------------------------------
-- rol_admin: administra todo el esquema lenguare (no el servidor).
-- ---------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE,
      CREATE, ALTER, DROP, INDEX, REFERENCES,
      CREATE VIEW, SHOW VIEW, CREATE ROUTINE, ALTER ROUTINE, TRIGGER
   ON lenguare.* TO 'rol_admin';

-- ---------------------------------------------------------------------
-- rol_editor (lingüista): lee el contenido y lo mantiene SOLO mediante
-- procedimientos. No ve usuarios, contraseñas ni historial.
-- ---------------------------------------------------------------------
GRANT SELECT ON lenguare.Region               TO 'rol_editor';
GRANT SELECT ON lenguare.Lengua               TO 'rol_editor';
GRANT SELECT ON lenguare.Pueblo_indigena      TO 'rol_editor';
GRANT SELECT ON lenguare.Datos_culturales     TO 'rol_editor';
GRANT SELECT ON lenguare.Palabra              TO 'rol_editor';
GRANT SELECT ON lenguare.Traduccion           TO 'rol_editor';
GRANT SELECT ON lenguare.Categoria_gramatical TO 'rol_editor';
GRANT SELECT ON lenguare.Ubicacion            TO 'rol_editor';
GRANT SELECT ON lenguare.Curiosidades         TO 'rol_editor';
GRANT SELECT ON lenguare.Lengua_Palabra       TO 'rol_editor';
GRANT SELECT ON lenguare.Palabra_Cate         TO 'rol_editor';

GRANT SELECT ON lenguare.vw_diccionario        TO 'rol_editor';
GRANT SELECT ON lenguare.vw_estado_lenguas     TO 'rol_editor';
GRANT SELECT ON lenguare.vw_pueblos_territorio TO 'rol_editor';
GRANT SELECT ON lenguare.vw_ranking_busquedas  TO 'rol_editor';

GRANT EXECUTE ON PROCEDURE lenguare.sp_registrar_palabra     TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_actualizar_palabra    TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_agregar_traduccion    TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_registrar_lengua      TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_registrar_pueblo      TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_asociar_dato_cultural TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_buscar_palabra        TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_equivalentes_palabra  TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_traducir              TO 'rol_editor';
GRANT EXECUTE ON FUNCTION  lenguare.fn_nivel_riesgo          TO 'rol_editor';
GRANT EXECUTE ON FUNCTION  lenguare.fn_total_palabras_lengua TO 'rol_editor';

-- ---------------------------------------------------------------------
-- rol_consultor (público): solo lee las vistas públicas, busca, traduce
-- y maneja su propia cuenta, siempre a través de procedimientos.
-- ---------------------------------------------------------------------
GRANT SELECT ON lenguare.vw_diccionario        TO 'rol_consultor';
GRANT SELECT ON lenguare.vw_estado_lenguas     TO 'rol_consultor';
GRANT SELECT ON lenguare.vw_pueblos_territorio TO 'rol_consultor';
GRANT SELECT ON lenguare.vw_ranking_busquedas  TO 'rol_consultor';

GRANT EXECUTE ON PROCEDURE lenguare.sp_buscar_palabra       TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_equivalentes_palabra TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_traducir             TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_registrar_usuario    TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_iniciar_sesion       TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_registrar_busqueda   TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_resultados_busqueda  TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_historial_usuario    TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_resumen_usuario      TO 'rol_consultor';
GRANT EXECUTE ON FUNCTION  lenguare.fn_nivel_riesgo         TO 'rol_consultor';

-- ---------------------------------------------------------------------
-- rol_aplicacion: el backend Java. Lee el contenido y las vistas y
-- ejecuta procedimientos y funciones. NO tiene INSERT, UPDATE ni DELETE,
-- y NO puede leer las tablas Usuario, Historial ni Consulta: los usuarios
-- los ve por vw_usuarios (sin contraseñas) y el historial por
-- procedimientos que revisan quién lo pide.
-- ---------------------------------------------------------------------
GRANT SELECT ON lenguare.Region               TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Lengua               TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Pueblo_indigena      TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Datos_culturales     TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Palabra              TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Traduccion           TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Categoria_gramatical TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Ubicacion            TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Curiosidades         TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Lengua_Palabra       TO 'rol_aplicacion';
GRANT SELECT ON lenguare.Palabra_Cate         TO 'rol_aplicacion';

GRANT SELECT ON lenguare.vw_diccionario        TO 'rol_aplicacion';
GRANT SELECT ON lenguare.vw_estado_lenguas     TO 'rol_aplicacion';
GRANT SELECT ON lenguare.vw_pueblos_territorio TO 'rol_aplicacion';
GRANT SELECT ON lenguare.vw_ranking_busquedas  TO 'rol_aplicacion';
GRANT SELECT ON lenguare.vw_usuarios           TO 'rol_aplicacion';

GRANT EXECUTE ON lenguare.* TO 'rol_aplicacion';

-- ---------------------------------------------------------------------
-- Usuarios de base de datos y asignación de roles
-- ---------------------------------------------------------------------
CREATE USER 'admin_lenguare'@'%'     IDENTIFIED BY 'Admin#Lenguare2026';
CREATE USER 'app_lenguare'@'%'       IDENTIFIED BY 'App#Lenguare2026';      -- usado por el backend
CREATE USER 'linguista_ana'@'%'      IDENTIFIED BY 'Ana#Lenguare2026';
CREATE USER 'linguista_jose'@'%'     IDENTIFIED BY 'Jose#Lenguare2026';
CREATE USER 'consultor_web'@'%'      IDENTIFIED BY 'Web#Lenguare2026';
CREATE USER 'consultor_invitado'@'%' IDENTIFIED BY 'Invitado#Lenguare2026';

GRANT 'rol_admin'      TO 'admin_lenguare'@'%';
GRANT 'rol_aplicacion' TO 'app_lenguare'@'%';
GRANT 'rol_editor'     TO 'linguista_ana'@'%', 'linguista_jose'@'%';
GRANT 'rol_consultor'  TO 'consultor_web'@'%', 'consultor_invitado'@'%';

-- Sin esto, los roles quedan inactivos al iniciar sesión.
SET DEFAULT ROLE ALL TO
    'admin_lenguare'@'%', 'app_lenguare'@'%',
    'linguista_ana'@'%', 'linguista_jose'@'%',
    'consultor_web'@'%', 'consultor_invitado'@'%';

FLUSH PRIVILEGES;

-- Verificación:
-- SHOW GRANTS FOR 'app_lenguare'@'%' USING 'rol_aplicacion';
-- SHOW GRANTS FOR 'linguista_ana'@'%' USING 'rol_editor';
