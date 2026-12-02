-- =====================================================================
--  LENGUARE - 04_roles.sql : roles, usuarios de base de datos y permisos
--  Las contraseñas son valores de PRUEBA para el entorno académico.
-- =====================================================================
USE lenguare;

-- Permite reejecutar el script.
DROP USER IF EXISTS 'admin_lenguare'@'%', 'app_lenguare'@'%',
                    'linguista_ana'@'%', 'linguista_jose'@'%',
                    'consultor_web'@'%', 'consultor_invitado'@'%';
DROP ROLE IF EXISTS 'rol_admin', 'rol_editor', 'rol_consultor';

CREATE ROLE 'rol_admin', 'rol_editor', 'rol_consultor';

-- ---------------------------------------------------------------------
-- rol_admin: administra todo el esquema lenguare (no el servidor).
-- ---------------------------------------------------------------------
GRANT SELECT, INSERT, UPDATE, DELETE, EXECUTE,
      CREATE, ALTER, DROP, INDEX, REFERENCES,
      CREATE VIEW, SHOW VIEW, CREATE ROUTINE, ALTER ROUTINE, TRIGGER
   ON lenguare.* TO 'rol_admin';

-- ---------------------------------------------------------------------
-- rol_editor (lingüista): lee todo y mantiene el contenido lingüístico y
-- cultural. No puede borrar ni ver/modificar usuarios ni su historial.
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

GRANT INSERT, UPDATE ON lenguare.Region               TO 'rol_editor';
GRANT INSERT, UPDATE ON lenguare.Lengua               TO 'rol_editor';
GRANT INSERT, UPDATE ON lenguare.Pueblo_indigena      TO 'rol_editor';
GRANT INSERT, UPDATE ON lenguare.Datos_culturales     TO 'rol_editor';
GRANT INSERT, UPDATE ON lenguare.Palabra              TO 'rol_editor';
GRANT INSERT, UPDATE ON lenguare.Traduccion           TO 'rol_editor';
GRANT INSERT, UPDATE ON lenguare.Categoria_gramatical TO 'rol_editor';
GRANT INSERT ON lenguare.Ubicacion      TO 'rol_editor';
GRANT INSERT ON lenguare.Curiosidades   TO 'rol_editor';
GRANT INSERT ON lenguare.Lengua_Palabra TO 'rol_editor';
GRANT INSERT ON lenguare.Palabra_Cate   TO 'rol_editor';

GRANT SELECT ON lenguare.vw_diccionario        TO 'rol_editor';
GRANT SELECT ON lenguare.vw_estado_lenguas     TO 'rol_editor';
GRANT SELECT ON lenguare.vw_pueblos_territorio TO 'rol_editor';
GRANT SELECT ON lenguare.vw_ranking_busquedas  TO 'rol_editor';

GRANT EXECUTE ON PROCEDURE lenguare.sp_registrar_palabra     TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_registrar_pueblo      TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_asociar_dato_cultural TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_eliminar_palabra      TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_buscar_palabra        TO 'rol_editor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_traducir              TO 'rol_editor';
GRANT EXECUTE ON FUNCTION  lenguare.fn_nivel_riesgo          TO 'rol_editor';
GRANT EXECUTE ON FUNCTION  lenguare.fn_total_palabras_lengua TO 'rol_editor';

-- ---------------------------------------------------------------------
-- rol_consultor (público): solo lee las vistas y busca. Registra sus
-- búsquedas únicamente a través de sp_registrar_busqueda (SQL SECURITY
-- DEFINER), sin permiso directo sobre la tabla Historial.
-- ---------------------------------------------------------------------
GRANT SELECT ON lenguare.vw_diccionario        TO 'rol_consultor';
GRANT SELECT ON lenguare.vw_estado_lenguas     TO 'rol_consultor';
GRANT SELECT ON lenguare.vw_pueblos_territorio TO 'rol_consultor';
GRANT SELECT ON lenguare.vw_ranking_busquedas  TO 'rol_consultor';

GRANT EXECUTE ON PROCEDURE lenguare.sp_buscar_palabra     TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_traducir           TO 'rol_consultor';
GRANT EXECUTE ON PROCEDURE lenguare.sp_registrar_busqueda TO 'rol_consultor';
GRANT EXECUTE ON FUNCTION  lenguare.fn_nivel_riesgo       TO 'rol_consultor';

-- ---------------------------------------------------------------------
-- Usuarios de base de datos y asignación de roles
-- ---------------------------------------------------------------------
CREATE USER 'admin_lenguare'@'%'     IDENTIFIED BY 'Admin#Lenguare2026';
CREATE USER 'app_lenguare'@'%'       IDENTIFIED BY 'App#Lenguare2026';      -- usado por el backend
CREATE USER 'linguista_ana'@'%'      IDENTIFIED BY 'Ana#Lenguare2026';
CREATE USER 'linguista_jose'@'%'     IDENTIFIED BY 'Jose#Lenguare2026';
CREATE USER 'consultor_web'@'%'      IDENTIFIED BY 'Web#Lenguare2026';
CREATE USER 'consultor_invitado'@'%' IDENTIFIED BY 'Invitado#Lenguare2026';

GRANT 'rol_admin'     TO 'admin_lenguare'@'%', 'app_lenguare'@'%';
GRANT 'rol_editor'    TO 'linguista_ana'@'%', 'linguista_jose'@'%';
GRANT 'rol_consultor' TO 'consultor_web'@'%', 'consultor_invitado'@'%';

-- Sin esto, los roles quedan inactivos al iniciar sesión.
SET DEFAULT ROLE ALL TO
    'admin_lenguare'@'%', 'app_lenguare'@'%',
    'linguista_ana'@'%', 'linguista_jose'@'%',
    'consultor_web'@'%', 'consultor_invitado'@'%';

FLUSH PRIVILEGES;

-- Verificación:
-- SHOW GRANTS FOR 'linguista_ana'@'%' USING 'rol_editor';
