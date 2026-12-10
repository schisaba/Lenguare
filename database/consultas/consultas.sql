-- =====================================================================
--  LENGUARE - consultas.sql : 13 consultas de negocio
--  (No se ejecuta al crear el contenedor; correr manualmente.)
--  Requiere MySQL 8.0.31+ para INTERSECT / EXCEPT.
--  El álgebra relacional de cada consulta está en docs/Documento_Lenguare.md
-- =====================================================================
USE lenguare;

-- ---------------------------------------------------------------------
-- C1. [JOIN] Diccionario muisca: palabra, categoría y traducción.
-- ---------------------------------------------------------------------
SELECT p.escrito, c.nombre_categoria, t.traduccion, t.contexto_ejemplo
  FROM Palabra p
  JOIN Lengua_Palabra lp       ON lp.id_palabra  = p.id_palabra
  JOIN Lengua l                ON l.id_lengua    = lp.id_lengua
  JOIN Palabra_Cate pc         ON pc.id_palabra  = p.id_palabra
  JOIN Categoria_gramatical c  ON c.id_categoria = pc.id_categoria
  JOIN Traduccion t            ON t.id_palabra   = p.id_palabra
 WHERE l.nombre_lengua = 'Muisca (Muysccubun)'
 ORDER BY c.nombre_categoria, p.escrito;

-- ---------------------------------------------------------------------
-- C2. [JOIN] Pueblos que habitan en el Cauca, con su lengua y región.
-- ---------------------------------------------------------------------
SELECT pu.nombre_pueblo, l.nombre_lengua, r.nombre_region, r.departamento
  FROM Pueblo_indigena pu
  JOIN Lengua l     ON l.id_lengua  = pu.id_lengua
  JOIN Ubicacion u  ON u.id_pueblo  = pu.id_pueblo
  JOIN Region r     ON r.id_region  = u.id_region
 WHERE r.departamento = 'Cauca';

-- ---------------------------------------------------------------------
-- C3. [JOIN + agregación] ¿Cómo se dice "sol" en cada lengua?
--     y cuántas lenguas tienen esa palabra registrada.
-- ---------------------------------------------------------------------
SELECT l.nombre_lengua, p.escrito AS sol
  FROM Traduccion t
  JOIN Palabra p         ON p.id_palabra  = t.id_palabra
  JOIN Lengua_Palabra lp ON lp.id_palabra = p.id_palabra
  JOIN Lengua l          ON l.id_lengua   = lp.id_lengua
 WHERE t.traduccion = 'sol'
 ORDER BY l.nombre_lengua;

-- ---------------------------------------------------------------------
-- C4. [Agregación + LEFT JOIN] Número de palabras por lengua
--     (incluye lenguas sin palabras) y nivel de riesgo.
-- ---------------------------------------------------------------------
SELECT l.nombre_lengua,
       l.estado_vitalidad,
       fn_nivel_riesgo(l.estado_vitalidad) AS nivel_riesgo,
       COUNT(lp.id_palabra)                AS total_palabras
  FROM Lengua l
  LEFT JOIN Lengua_Palabra lp ON lp.id_lengua = l.id_lengua
 GROUP BY l.id_lengua, l.nombre_lengua, l.estado_vitalidad
 ORDER BY total_palabras DESC;

-- ---------------------------------------------------------------------
-- C5. [Agregación + HAVING] Familias lingüísticas con más de una lengua
--     registrada y su vitalidad promedio.
-- ---------------------------------------------------------------------
SELECT familia_linguistica,
       COUNT(*)                        AS lenguas,
       ROUND(AVG(estado_vitalidad), 1) AS vitalidad_promedio,
       MIN(estado_vitalidad)           AS vitalidad_minima
  FROM Lengua
 GROUP BY familia_linguistica
HAVING COUNT(*) > 1;

-- ---------------------------------------------------------------------
-- C6. [Agregación] Actividad de búsqueda por usuario: total de búsquedas,
--     cuántas encontraron palabras y la tasa de éxito (función).
-- ---------------------------------------------------------------------
SELECT u.nombre,
       COUNT(DISTINCT h.id_consulta)  AS busquedas,
       COUNT(DISTINCT c.id_consulta)  AS con_resultado,
       fn_tasa_exito_usuario(u.id_usuario) AS tasa_exito
  FROM Usuario u
  LEFT JOIN Historial h ON h.id_usuario  = u.id_usuario
  LEFT JOIN Consulta c  ON c.id_consulta = h.id_consulta
 GROUP BY u.id_usuario, u.nombre
 ORDER BY busquedas DESC;

-- ---------------------------------------------------------------------
-- C7. [Operadores booleanos AND / OR / NOT] Lenguas vivas en riesgo
--     (vitalidad menor a 60 y NO extintas) o de la familia Chibcha.
-- ---------------------------------------------------------------------
SELECT nombre_lengua, familia_linguistica, estado_vitalidad
  FROM Lengua
 WHERE (estado_vitalidad < 60 AND NOT estado_vitalidad = 0)
    OR familia_linguistica = 'Chibcha';

-- ---------------------------------------------------------------------
-- C8. [Intersección] Conceptos en español que tienen palabra tanto en
--     Namtrik como en Tikuna.
-- ---------------------------------------------------------------------
SELECT t.traduccion
  FROM Traduccion t
  JOIN Lengua_Palabra lp ON lp.id_palabra = t.id_palabra
  JOIN Lengua l          ON l.id_lengua   = lp.id_lengua
 WHERE l.nombre_lengua = 'Namtrik'
INTERSECT
SELECT t.traduccion
  FROM Traduccion t
  JOIN Lengua_Palabra lp ON lp.id_palabra = t.id_palabra
  JOIN Lengua l          ON l.id_lengua   = lp.id_lengua
 WHERE l.nombre_lengua = 'Tikuna';

-- ---------------------------------------------------------------------
-- C9. [Diferencia] Términos buscados que NO encontraron ninguna palabra
--     (vocabulario que falta registrar).
-- ---------------------------------------------------------------------
SELECT h.termino_buscado FROM Historial h
EXCEPT
SELECT h.termino_buscado FROM Historial h
  JOIN Consulta c ON c.id_consulta = h.id_consulta;

-- ---------------------------------------------------------------------
-- C10. [División] Usuarios que consultaron TODAS las palabras de la
--      lengua Inga. ("no existe palabra inga que el usuario no haya
--      consultado")
-- ---------------------------------------------------------------------
SELECT u.id_usuario, u.nombre
  FROM Usuario u
 WHERE NOT EXISTS (
        SELECT 1
          FROM Lengua_Palabra lp
          JOIN Lengua l ON l.id_lengua = lp.id_lengua
         WHERE l.nombre_lengua = 'Inga'
           AND NOT EXISTS (
                SELECT 1
                  FROM Historial h
                  JOIN Consulta c ON c.id_consulta = h.id_consulta
                 WHERE h.id_usuario = u.id_usuario
                   AND c.id_palabra = lp.id_palabra));

-- ---------------------------------------------------------------------
-- C11. [Subconsulta] Pueblos con población estimada mayor al promedio.
-- ---------------------------------------------------------------------
SELECT nombre_pueblo, poblacion_estimada
  FROM Pueblo_indigena
 WHERE poblacion_estimada > (SELECT AVG(poblacion_estimada) FROM Pueblo_indigena)
 ORDER BY poblacion_estimada DESC;

-- ---------------------------------------------------------------------
-- C12. [JOIN + agregación] Regiones donde conviven dos o más pueblos.
-- ---------------------------------------------------------------------
SELECT r.nombre_region, r.departamento,
       COUNT(*) AS pueblos,
       GROUP_CONCAT(pu.nombre_pueblo SEPARATOR ', ') AS nombres
  FROM Region r
  JOIN Ubicacion u        ON u.id_region = r.id_region
  JOIN Pueblo_indigena pu ON pu.id_pueblo = u.id_pueblo
 GROUP BY r.id_region, r.nombre_region, r.departamento
HAVING COUNT(*) >= 2;

-- ---------------------------------------------------------------------
-- C13. [FULLTEXT] Búsqueda de texto libre sobre traducciones y ejemplos
--      (usa el índice ft_traduccion_contexto).
-- ---------------------------------------------------------------------
SELECT p.escrito, t.traduccion, t.contexto_ejemplo,
       MATCH(t.traduccion, t.contexto_ejemplo) AGAINST ('maíz' IN NATURAL LANGUAGE MODE) AS relevancia
  FROM Traduccion t
  JOIN Palabra p ON p.id_palabra = t.id_palabra
 WHERE MATCH(t.traduccion, t.contexto_ejemplo) AGAINST ('maíz' IN NATURAL LANGUAGE MODE)
 ORDER BY relevancia DESC;

-- ---------------------------------------------------------------------
-- Pruebas de los objetos (ver también database/consultas/demo_objetos.sql)
-- El primer parámetro de los procedimientos que cambian datos es el id
-- del usuario de la web que hace la acción (1 = admin, 2 = editor,
-- 4 = lector, NULL = sin sesión).
-- ---------------------------------------------------------------------
-- SELECT * FROM vw_estado_lenguas ORDER BY estado_vitalidad;
-- SELECT * FROM vw_pueblos_territorio;
-- SELECT * FROM vw_ranking_busquedas ORDER BY total_consultas DESC;
-- CALL sp_buscar_palabra('agua');
-- CALL sp_traducir('el sol y la luna', NULL, 'es');
-- CALL sp_registrar_busqueda(4, 'tierra', @id, @n); SELECT @id, @n;
-- CALL sp_registrar_palabra(2, 'sua', 1, 1, 'sol', NULL, @x);   -- error 45409: duplicada (ROLLBACK)
-- CALL sp_registrar_palabra(4, 'nueva', 1, 1, 'algo', NULL, @x); -- error 45403: un lector no edita
-- CALL sp_registrar_pueblo(2, 'Prueba', NULL, -5, 50, 1, 1, @x); -- error CHECK (ROLLBACK)
