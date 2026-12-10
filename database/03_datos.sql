-- =====================================================================
--  LENGUARE - 03_datos.sql : datos de prueba
--
--  Las tablas intermedias NO se escriben a mano. Se llenan solas así:
--    * Lengua_Palabra, Palabra_Cate y Traduccion -> sp_registrar_palabra
--    * Ubicacion                                -> sp_registrar_pueblo
--    * Curiosidades                             -> sp_asociar_dato_cultural
--    * Consulta                                 -> trigger trg_historial_ai
--  Solo se insertan a mano los vínculos EXTRA (un pueblo en una segunda
--  región, un dato cultural compartido por dos pueblos, una segunda
--  traducción de una palabra).
--
--  FUENTES del vocabulario (ver docs/Documento_Lenguare.md, sección 2.3):
--    Muisca: Wikipedia "Idioma muisca" / "Muisca language".
--    Wayuunaiki: Wikipedia "Wayuu language"; Radio Nacional de Colombia,
--      "Vocabulario wayuunaiki".
--    Namtrik: Wikipedia "Guambiano language"; Living Dictionaries,
--      "Namtrik de Totoró".
--    Kamëntšá: Wikipedia "Idioma camsá" (transcripción fonética).
--    Tikuna: Wikipedia "Ticuna language".
--    Inga: Cultural Survival, "Cuentos cortos en inga y kichwa".
--    Emberá: Wikipedia "Emberá languages" / lista comparativa chocó.
--    Ikʉ: Wikipedia "Arhuaco language".
--    Sikuani: Wikipedia "Guahibo language" (ejemplos de Kondo).
--    Nasa Yuwe: Centro Nacional de Memoria Histórica, "Resguardo Kwe'sx Yu
--      Kiwe. Nuestra agua y nuestra tierra"; artículos académicos sobre
--      Uma Kiwe (Madre Tierra) y Uma/Tay (madre/padre).
--  Población: DANE, Censo Nacional de Población y Vivienda 2018 (cuando
--  se encontró la cifra); NULL cuando no se pudo verificar.
--  estado_vitalidad: puntaje 0-100 estimado por el equipo a partir de la
--  clasificación UNESCO y del número de hablantes.
-- =====================================================================
SET NAMES utf8mb4;
USE lenguare;

-- ---------------------------------------------------------------------
-- Región (17)
-- ---------------------------------------------------------------------
INSERT INTO Region (id_region, nombre_region, departamento) VALUES
 (1,  'Altiplano Cundiboyacense',               'Cundinamarca'),
 (2,  'Altiplano Cundiboyacense',               'Boyacá'),
 (3,  'Península de La Guajira',                'La Guajira'),
 (4,  'Tierradentro',                           'Cauca'),
 (5,  'Norte del Cauca',                        'Cauca'),
 (6,  'Resguardo de Guambía (Silvia)',          'Cauca'),
 (7,  'Valle de Sibundoy',                      'Putumayo'),
 (8,  'Medio Putumayo (Mocoa y Villagarzón)',   'Putumayo'),
 (9,  'Aponte',                                 'Nariño'),
 (10, 'Trapecio Amazónico',                     'Amazonas'),
 (11, 'Alto San Juan (Pueblo Rico y Mistrató)', 'Risaralda'),
 (12, 'Alto Sinú',                              'Córdoba'),
 (13, 'Sierra Nevada de Santa Marta',           'Cesar'),
 (14, 'Sierra Nevada de Santa Marta',           'Magdalena'),
 (15, 'Llanos Orientales',                      'Vichada'),
 (16, 'Llanos Orientales',                      'Meta'),
 (17, 'Pacífico',                               'Chocó');

-- ---------------------------------------------------------------------
-- Lengua (10)  — el muisca está extinto desde el siglo XVIII (vitalidad 0),
-- aunque hoy existen procesos de revitalización.
-- ---------------------------------------------------------------------
INSERT INTO Lengua (id_lengua, nombre_lengua, familia_linguistica, estado_vitalidad) VALUES
 (1,  'Muisca (Muysccubun)', 'Chibcha',                 0),
 (2,  'Wayuunaiki',          'Arawak',                  75),
 (3,  'Nasa Yuwe',           'Aislada (páez)',          50),
 (4,  'Namtrik',             'Barbacoa',                50),
 (5,  'Kamëntšá',            'Aislada',                 35),
 (6,  'Tikuna',              'Ticuna-yurí',             80),
 (7,  'Inga',                'Quechua',                 30),
 (8,  'Emberá',              'Chocó',                   70),
 (9,  'Ikʉ',                 'Chibcha',                 72),
 (10, 'Sikuani',             'Guahibo',                 75);

-- ---------------------------------------------------------------------
-- Categoría gramatical (12)
-- ---------------------------------------------------------------------
INSERT INTO Categoria_gramatical (id_categoria, nombre_categoria, abreviatura) VALUES
 (1,  'Sustantivo',   's.'),
 (2,  'Verbo',        'v.'),
 (3,  'Adjetivo',     'adj.'),
 (4,  'Adverbio',     'adv.'),
 (5,  'Pronombre',    'pron.'),
 (6,  'Numeral',      'num.'),
 (7,  'Demostrativo', 'dem.'),
 (8,  'Posposición',  'posp.'),
 (9,  'Conjunción',   'conj.'),
 (10, 'Interjección', 'interj.'),
 (11, 'Expresión',    'expr.'),
 (12, 'Partícula',    'part.');

-- ---------------------------------------------------------------------
-- Usuario (10) — fecha_registro NULL la completa el trigger trg_usuario_bi.
-- El usuario 8 se escribe "desordenado" para mostrar la normalización.
-- CONTRASEÑA DE PRUEBA de todos los usuarios: Lenguare2026
-- Cada usuario recibe una sal aleatoria (RANDOM_BYTES) y la base calcula
-- el hash con fn_hash_clave; el texto plano no queda guardado.
-- Roles web: 1 admin, 2-3 editores, el resto lectores.
-- ---------------------------------------------------------------------
INSERT INTO Usuario (id_usuario, nombre, correo, clave_hash, clave_sal, rol, fecha_registro) VALUES
 (1,  'Laura Gómez',          'laura.gomez@example.com',     '', LOWER(HEX(RANDOM_BYTES(16))), 'admin',  '2026-08-01'),
 (2,  'Andrés Rojas',         'andres.rojas@example.com',    '', LOWER(HEX(RANDOM_BYTES(16))), 'editor', '2026-08-05'),
 (3,  'Camila Torres',        'camila.torres@example.com',   '', LOWER(HEX(RANDOM_BYTES(16))), 'editor', '2026-08-12'),
 (4,  'Julián Pérez',         'julian.perez@example.com',    '', LOWER(HEX(RANDOM_BYTES(16))), 'lector', '2026-08-20'),
 (5,  'Valentina Ríos',       'valentina.rios@example.com',  '', LOWER(HEX(RANDOM_BYTES(16))), 'lector', '2026-09-02'),
 (6,  'Santiago Díaz',        'santiago.diaz@example.com',   '', LOWER(HEX(RANDOM_BYTES(16))), 'lector', '2026-09-10'),
 (7,  'María Fernanda López', 'maria.lopez@example.com',     '', LOWER(HEX(RANDOM_BYTES(16))), 'lector', NULL),
 (8,  '  Daniel Castro ',     '  DANIEL.Castro@Example.com', '', LOWER(HEX(RANDOM_BYTES(16))), 'lector', NULL),
 (9,  'Natalia Herrera',      'natalia.herrera@example.com', '', LOWER(HEX(RANDOM_BYTES(16))), 'lector', '2026-10-01'),
 (10, 'Felipe Moreno',        'felipe.moreno@example.com',   '', LOWER(HEX(RANDOM_BYTES(16))), 'lector', NULL);

UPDATE Usuario SET clave_hash = fn_hash_clave('Lenguare2026', clave_sal);

-- Usuario de la web que "hace" la carga inicial: los procedimientos
-- revisan permisos, así que los datos los registra la administradora.
SET @admin = 1;

-- ---------------------------------------------------------------------
-- Pueblo indígena (11) + Ubicacion (vía sp_registrar_pueblo)
-- CALL sp_registrar_pueblo(@admin, nombre, autodenominación, población, vitalidad,
--                          id_lengua, id_región_principal, @id)
-- ---------------------------------------------------------------------
CALL sp_registrar_pueblo(@admin, 'Muisca', 'Muysca', NULL, 30, 1, 1, @p_muisca);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (2, @p_muisca);

CALL sp_registrar_pueblo(@admin, 'Wayuu', 'Wayuu', 380460, 85, 2, 3, @p_wayuu);

CALL sp_registrar_pueblo(@admin, 'Nasa', 'Nasa', 243176, 80, 3, 4, @p_nasa);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (5, @p_nasa);

CALL sp_registrar_pueblo(@admin, 'Misak', 'Misak', 20780, 75, 4, 6, @p_misak);

CALL sp_registrar_pueblo(@admin, 'Kamëntšá', 'Kamëntšá', NULL, 55, 5, 7, @p_kamentsa);

CALL sp_registrar_pueblo(@admin, 'Tikuna', NULL, 8000, 80, 6, 10, @p_tikuna);

CALL sp_registrar_pueblo(@admin, 'Inga', 'Inga', NULL, 50, 7, 7, @p_inga);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (8, @p_inga), (9, @p_inga);

CALL sp_registrar_pueblo(@admin, 'Emberá Chamí', 'Embera', NULL, 70, 8, 11, @p_chami);

CALL sp_registrar_pueblo(@admin, 'Emberá Katío', 'Embera', NULL, 65, 8, 12, @p_katio);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (17, @p_katio);

CALL sp_registrar_pueblo(@admin, 'Arhuaco', 'Ikʉ', 34711, 85, 9, 13, @p_arhuaco);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (14, @p_arhuaco);

CALL sp_registrar_pueblo(@admin, 'Sikuani', 'Jiwi', NULL, 75, 10, 15, @p_sikuani);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (16, @p_sikuani);

-- ---------------------------------------------------------------------
-- Datos culturales (14) + Curiosidades (vía sp_asociar_dato_cultural)
-- ---------------------------------------------------------------------
CALL sp_asociar_dato_cultural(@admin, 'Ritual',
  'Ceremonia de la balsa en la laguna de Guatavita: el cacique ofrendaba oro al agua. Es el origen de la leyenda de El Dorado.',
  @p_muisca, @d);
CALL sp_asociar_dato_cultural(@admin, 'Agricultura',
  'Cultivo de maíz (aba) y papa (iome) en el altiplano, base de su alimentación y de la chicha.',
  @p_muisca, @d);
CALL sp_asociar_dato_cultural(@admin, 'Economía',
  'Producción e intercambio de sal (nygua) en Zipaquirá y Nemocón con pueblos vecinos.',
  @p_muisca, @d);
CALL sp_asociar_dato_cultural(@admin, 'Organización social',
  'Sistema normativo aplicado por el pütchipüꞌü (palabrero), declarado Patrimonio Cultural Inmaterial por la UNESCO en 2010.',
  @p_wayuu, @d);
CALL sp_asociar_dato_cultural(@admin, 'Artesanía',
  'Tejido de mochilas y chinchorros, saber transmitido entre mujeres.',
  @p_wayuu, @d);
CALL sp_asociar_dato_cultural(@admin, 'Organización social',
  'Guardia Indígena (Kiwe Thegnas), que protege el territorio con el bastón de mando como símbolo de autoridad.',
  @p_nasa, @d);
CALL sp_asociar_dato_cultural(@admin, 'Vestimenta',
  'Atuendo tradicional azul y sombrero tejido (tampalkuari), símbolo de identidad misak.',
  @p_misak, @d);
CALL sp_asociar_dato_cultural(@admin, 'Festividad',
  'Bëtscnaté o Día Grande (Carnaval del Perdón) en el Valle de Sibundoy, celebrado antes del miércoles de ceniza.',
  @p_kamentsa, @d);
-- Celebración compartida con el pueblo inga (N:M en Curiosidades).
INSERT INTO Curiosidades (id_pueblo, id_dato) VALUES (@p_inga, @d);
CALL sp_asociar_dato_cultural(@admin, 'Medicina tradicional',
  'Uso ceremonial del yagé guiado por los taitas, médicos tradicionales.',
  @p_inga, @d);
CALL sp_asociar_dato_cultural(@admin, 'Ritual',
  'Pelazón: ritual de iniciación de las jóvenes tikuna.',
  @p_tikuna, @d);
CALL sp_asociar_dato_cultural(@admin, 'Arte corporal',
  'Pintura corporal con jagua y collares de chaquiras con diseños geométricos.',
  @p_chami, @d);
INSERT INTO Curiosidades (id_pueblo, id_dato) VALUES (@p_katio, @d);
CALL sp_asociar_dato_cultural(@admin, 'Cosmovisión',
  'Los mamos son las autoridades espirituales; la Sierra Nevada es considerada el corazón del mundo.',
  @p_arhuaco, @d);
CALL sp_asociar_dato_cultural(@admin, 'Artesanía',
  'Mochila arhuaca tejida en lana de oveja, cuyos diseños representan elementos del territorio.',
  @p_arhuaco, @d);
CALL sp_asociar_dato_cultural(@admin, 'Gastronomía',
  'Casabe y mañoco elaborados a partir de la yuca brava.',
  @p_sikuani, @d);

-- ---------------------------------------------------------------------
-- Palabras + Lengua_Palabra + Palabra_Cate + Traduccion
-- CALL sp_registrar_palabra(@admin, escrito, id_lengua, id_categoria,
--                           traducción, contexto, @id_palabra)
-- Categorías: 1 sust. 2 verbo 3 adj. 5 pron. 6 num. 7 dem. 11 expr.
-- ---------------------------------------------------------------------

-- 1. Muisca
CALL sp_registrar_palabra(@admin, 'sua',    1, 1, 'sol', 'También significa "día"; el dios Sol se llama Sué o Sua.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES ('Los muiscas contaban el tiempo por soles.', 'día', @w);
CALL sp_registrar_palabra(@admin, 'aba',    1, 1, 'maíz', 'Base de la agricultura muisca en el altiplano.', @w);
CALL sp_registrar_palabra(@admin, 'muysca', 1, 1, 'gente', 'De aquí viene el nombre del pueblo muisca.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'persona', @w);
CALL sp_registrar_palabra(@admin, 'cubun',  1, 1, 'lengua', 'muysccubun = muysca + cubun: "lengua de la gente".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'palabra', @w);
CALL sp_registrar_palabra(@admin, 'quyca',  1, 1, 'tierra', 'También: mundo, región.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'mundo', @w);
CALL sp_registrar_palabra(@admin, 'gata',   1, 1, 'fuego', 'También: candela.', @w);
CALL sp_registrar_palabra(@admin, 'fo',     1, 1, 'zorro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'iome',   1, 1, 'papa', 'Tubérculo cultivado junto al maíz.', @w);
CALL sp_registrar_palabra(@admin, 'nygua',  1, 1, 'sal', 'La sal de Zipaquirá y Nemocón era producto de intercambio.', @w);
CALL sp_registrar_palabra(@admin, 'nyia',   1, 1, 'oro', 'También: dinero.', @w);
CALL sp_registrar_palabra(@admin, 'ata',    1, 6, 'uno', NULL, @w);
CALL sp_registrar_palabra(@admin, 'boza',   1, 6, 'dos', 'No confundir con el topónimo Bosa.', @w);
CALL sp_registrar_palabra(@admin, 'mica',   1, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra(@admin, 'hycha',  1, 5, 'yo', 'Pronombre personal de primera persona.', @w);
CALL sp_registrar_palabra(@admin, 'cho',    1, 3, 'bueno', NULL, @w);
CALL sp_registrar_palabra(@admin, 'gaxie',  1, 3, 'pequeño', NULL, @w);

-- 2. Wayuunaiki
CALL sp_registrar_palabra(@admin, 'wüin',    2, 1, 'agua', 'El dialecto wüinpümüin toma su nombre de esta palabra.', @w);
CALL sp_registrar_palabra(@admin, 'kaꞌi',    2, 1, 'sol', 'La ꞌ representa una oclusión glotal.', @w);
CALL sp_registrar_palabra(@admin, 'kashi',   2, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wayuu',   2, 1, 'persona', 'Wayuunaiki = "el habla de la gente".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'gente', @w);
CALL sp_registrar_palabra(@admin, 'atpanaa', 2, 1, 'conejo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'amüchi',  2, 1, 'vasija de barro', 'Múcura usada para guardar agua.', @w);
CALL sp_registrar_palabra(@admin, 'alama',   2, 1, 'pasto', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wanee',   2, 6, 'uno', 'Los numerales van antes del sustantivo.', @w);
CALL sp_registrar_palabra(@admin, 'piama',   2, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra(@admin, 'apünüin', 2, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra(@admin, 'taya',    2, 5, 'yo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'pia',     2, 5, 'tú', NULL, @w);
CALL sp_registrar_palabra(@admin, 'chi',     2, 7, 'este', 'Demostrativo masculino.', @w);
CALL sp_registrar_palabra(@admin, 'jamaya pia',        2, 11, '¿cómo estás?', 'Saludo dirigido a una persona.', @w);
CALL sp_registrar_palabra(@admin, 'anayaawatsü saaꞌu', 2, 11, 'gracias', NULL, @w);

-- 3. Nasa Yuwe
CALL sp_registrar_palabra(@admin, 'nasa', 3, 1, 'gente', 'Nombre propio del pueblo.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'persona', @w);
CALL sp_registrar_palabra(@admin, 'yuwe', 3, 1, 'lengua', 'Nasa yuwe: "lengua nasa".', @w);
CALL sp_registrar_palabra(@admin, 'kiwe', 3, 1, 'tierra', 'Kwe''sx Yu Kiwe: "nuestra agua y nuestra tierra".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES ('Kiwe Thegnas: guardia indígena, "cuidadores del territorio".', 'territorio', @w);
CALL sp_registrar_palabra(@admin, 'yu', 3, 1, 'agua', 'Kwe''sx Yu Kiwe: "nuestra agua y nuestra tierra" (nombre de un resguardo).', @w);
CALL sp_registrar_palabra(@admin, 'uma', 3, 1, 'madre', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tay', 3, 1, 'padre', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kwe''sx', 3, 5, 'nuestro', 'Pronombre posesivo de primera persona plural.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'nuestra', @w);
CALL sp_registrar_palabra(@admin, 'uma kiwe', 3, 11, 'Madre Tierra', 'Concepto central de la cosmovisión nasa.', @w);

-- 4. Namtrik
CALL sp_registrar_palabra(@admin, 'pi',    4, 1, 'agua', 'Pi nika amtrap: "vamos cargando agua".', @w);
CALL sp_registrar_palabra(@admin, 'pych',  4, 1, 'sol', NULL, @w);
CALL sp_registrar_palabra(@admin, 'pyl',   4, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wera',  4, 1, 'perro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'misak', 4, 1, 'gente', 'Autodenominación del pueblo.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'persona', @w);
CALL sp_registrar_palabra(@admin, 'myk',   4, 1, 'hombre', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ixuk',  4, 1, 'mujer', NULL, @w);
CALL sp_registrar_palabra(@admin, 'xuk',   4, 1, 'piedra', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kan',   4, 6, 'uno', NULL, @w);
CALL sp_registrar_palabra(@admin, 'pa',    4, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra(@admin, 'pyn',   4, 6, 'tres', NULL, @w);

-- 5. Kamëntšá (transcripción fonética tomada de la fuente)
CALL sp_registrar_palabra(@admin, 'bújeʃe',    5, 1, 'agua', 'Transcripción fonética.', @w);
CALL sp_registrar_palabra(@admin, 'ʃínje',     5, 1, 'sol', NULL, @w);
CALL sp_registrar_palabra(@admin, 'xuaʃkóna',  5, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra(@admin, 'bʃántse',   5, 1, 'tierra', NULL, @w);
CALL sp_registrar_palabra(@admin, 'jébna',     5, 1, 'casa', NULL, @w);
CALL sp_registrar_palabra(@admin, 'mátse',     5, 1, 'maíz', NULL, @w);
CALL sp_registrar_palabra(@admin, 'entɕánga',  5, 1, 'gente', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kéɕe',      5, 1, 'perro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'taitá',     5, 1, 'padre', NULL, @w);
CALL sp_registrar_palabra(@admin, 'mamá',      5, 1, 'madre', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kánje',     5, 6, 'uno', NULL, @w);
CALL sp_registrar_palabra(@admin, 'úta',       5, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra(@admin, 'únga',      5, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra(@admin, 'átɕe',      5, 5, 'yo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'xasána',    5, 2, 'comer', NULL, @w);
CALL sp_registrar_palabra(@admin, 'bɨ́ts',      5, 3, 'grande', NULL, @w);

-- 6. Tikuna (lengua tonal)
CALL sp_registrar_palabra(@admin, 'dexá',      6, 1, 'agua', NULL, @w);
CALL sp_registrar_palabra(@admin, 'iake',      6, 1, 'sol', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tawēmake',  6, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra(@admin, 'airu',      6, 1, 'perro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'chatü',     6, 1, 'hombre', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ngexüi',    6, 1, 'mujer', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wüxi',      6, 6, 'uno', 'Sistema de numeración en base cinco.', @w);
CALL sp_registrar_palabra(@admin, 'taxre',     6, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tomaxixpü', 6, 6, 'tres', NULL, @w);

-- 7. Inga
CALL sp_registrar_palabra(@admin, 'inti',  7, 1, 'sol', 'Taita Inti: padre Sol, energía de luz.', @w);
CALL sp_registrar_palabra(@admin, 'killa', 7, 1, 'luna', 'Mamita Killa: madre Luna.', @w);
CALL sp_registrar_palabra(@admin, 'aswa',  7, 1, 'chicha de maíz', 'Bebida fermentada de maíz.', @w);

-- 8. Emberá
CALL sp_registrar_palabra(@admin, 'embera', 8, 1, 'persona', 'Autodenominación: "ser humano".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'ser humano', @w);
CALL sp_registrar_palabra(@admin, 'bánia',  8, 1, 'agua', 'Variante katío.', @w);

-- 9. Ikʉ
CALL sp_registrar_palabra(@admin, 'nən',     9, 5, 'yo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ma',      9, 5, 'tú', NULL, @w);
CALL sp_registrar_palabra(@admin, 'a',       9, 5, 'él', 'Tercera persona singular.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'ella', @w);
CALL sp_registrar_palabra(@admin, 'unkəsia', 9, 1, 'brazalete protector', NULL, @w);

-- 10. Sikuani
CALL sp_registrar_palabra(@admin, 'mátacàbi',   10, 1, 'día', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wayáfo',     10, 1, 'sabana', NULL, @w);
CALL sp_registrar_palabra(@admin, 'púca',       10, 1, 'lago', NULL, @w);
CALL sp_registrar_palabra(@admin, 'náwa',       10, 1, 'quema de sabana', NULL, @w);
CALL sp_registrar_palabra(@admin, 'pàlupáluma', 10, 1, 'conejo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'nónojì',     10, 1, 'ají', NULL, @w);

-- =====================================================================
-- Ampliación del vocabulario. Formas copiadas tal como aparecen en:
--  Muisca:    es.wikipedia "Idioma muisca", en.wikipedia "Muisca language"
--  Wayuu:     es.wikipedia "Idioma wayú", en.wikipedia "Wayuu language"
--  Nasa:      en.wiktionary "Appendix:Páez word list", tomado de González de
--             Pérez (2000), Lenguas indígenas de Colombia, Instituto Caro y
--             Cuervo. Transcripción fonológica, no ortografía escolar.
--  Namtrik:   en.wikipedia "Guambiano language", es.wikipedia "Lenguas barbacoanas"
--  Kamëntšá:  en.wikipedia "Kamëntšá language" (tabla de Huber y Reed, 1992)
--  Tikuna:    en.wikipedia "Ticuna language", es.wikipedia "Idioma ticuna"
--  Emberá:    es.wikipedia "Lenguas chocó" (numerales catío y
--             reconstrucciones proto-emberá de Constenla y Margery, 1991)
--  Ikʉ:       en.wikipedia "Arhuaco language"
--  Sikuani:   en.wikipedia "Guahibo language", es.wikipedia "Lenguas guahibanas"
-- =====================================================================

-- 1. Muisca
CALL sp_registrar_palabra(@admin, 'muyhyca',   1, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'hyzca',     1, 6, 'cinco', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ta',        1, 6, 'seis', NULL, @w);
CALL sp_registrar_palabra(@admin, 'cuhupqua',  1, 6, 'siete', NULL, @w);
CALL sp_registrar_palabra(@admin, 'suhuza',    1, 6, 'ocho', NULL, @w);
CALL sp_registrar_palabra(@admin, 'aca',       1, 6, 'nueve', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ubchihica', 1, 6, 'diez', NULL, @w);
CALL sp_registrar_palabra(@admin, 'gueta',     1, 6, 'veinte', 'La numeración muisca es vigesimal: se cuenta por veintenas.', @w);
CALL sp_registrar_palabra(@admin, 'mue',       1, 5, 'tú', 'También: usted.', @w);
CALL sp_registrar_palabra(@admin, 'as',        1, 5, 'él', 'También se escribe asy; sirve para "ella", "ellos" y "ellas".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'ella', @w);
CALL sp_registrar_palabra(@admin, 'mie',       1, 5, 'ustedes', 'También: vosotros.', @w);
CALL sp_registrar_palabra(@admin, 'sie',       1, 1, 'agua', NULL, @w);
CALL sp_registrar_palabra(@admin, 'zysquy',    1, 1, 'cabeza', NULL, @w);
CALL sp_registrar_palabra(@admin, 'uba',       1, 1, 'cara', 'También: rostro.', @w);
CALL sp_registrar_palabra(@admin, 'saca',      1, 1, 'nariz', NULL, @w);
CALL sp_registrar_palabra(@admin, 'quyhyca',   1, 1, 'boca', NULL, @w);
CALL sp_registrar_palabra(@admin, 'quihicha',  1, 1, 'pie', 'Los números del 11 al 19 se forman con quihicha: "pie" más uno, dos...', @w);
CALL sp_registrar_palabra(@admin, 'yta',       1, 1, 'mano', NULL, @w);
CALL sp_registrar_palabra(@admin, 'paba',      1, 1, 'padre', 'También: papá.', @w);
CALL sp_registrar_palabra(@admin, 'uaia',      1, 1, 'madre', 'También se escribe guaia.', @w);
CALL sp_registrar_palabra(@admin, 'nyquy',     1, 1, 'hermano', NULL, @w);
CALL sp_registrar_palabra(@admin, 'uahaza',    1, 1, 'hermana', NULL, @w);
CALL sp_registrar_palabra(@admin, 'caca',      1, 1, 'abuela', NULL, @w);
CALL sp_registrar_palabra(@admin, 'uexica',    1, 1, 'abuelo', 'También se escribe guexica.', @w);
CALL sp_registrar_palabra(@admin, 'to',        1, 1, 'perro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'nymy',      1, 1, 'jaguar', NULL, @w);
CALL sp_registrar_palabra(@admin, 'quye',      1, 1, 'árbol', 'También: hoja.', @w);
CALL sp_registrar_palabra(@admin, 'choâ',      1, 11, 'hola', 'Saludo.', @w);
CALL sp_registrar_palabra(@admin, 'chogue',    1, 11, '¡bien!', 'Respuesta al saludo.', @w);

-- 2. Wayuunaiki
CALL sp_registrar_palabra(@admin, 'pienchi',    2, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'jarai',      2, 6, 'cinco', 'La misma forma significa también "¿quién?" (masculino).', @w);
CALL sp_registrar_palabra(@admin, 'aippirua',   2, 6, 'seis', 'También se escribe aipirua.', @w);
CALL sp_registrar_palabra(@admin, 'akaratachi', 2, 6, 'siete', 'También: akaraishi.', @w);
CALL sp_registrar_palabra(@admin, 'mekiisat',   2, 6, 'ocho', NULL, @w);
CALL sp_registrar_palabra(@admin, 'mekietsat',  2, 6, 'nueve', 'También: mekieꞌetsat.', @w);
CALL sp_registrar_palabra(@admin, 'poꞌloo',     2, 6, 'diez', 'También se escribe poloo.', @w);
CALL sp_registrar_palabra(@admin, 'waya',       2, 5, 'nosotros', NULL, @w);
CALL sp_registrar_palabra(@admin, 'jia',        2, 5, 'ustedes', 'También: jaya.', @w);
CALL sp_registrar_palabra(@admin, 'nia',        2, 5, 'él', NULL, @w);
CALL sp_registrar_palabra(@admin, 'shia',       2, 5, 'ella', NULL, @w);
CALL sp_registrar_palabra(@admin, 'naya',       2, 5, 'ellos', 'También se escribe naua; sirve para "ellas".', @w);
CALL sp_registrar_palabra(@admin, 'jarat',      2, 5, 'quién', 'Forma no masculina; la masculina es jarai.', @w);
CALL sp_registrar_palabra(@admin, 'tü',         2, 7, 'esta', 'Demostrativo no masculino, cerca de quien habla.', @w);
CALL sp_registrar_palabra(@admin, 'na',         2, 7, 'estos', 'Demostrativo plural.', @w);
CALL sp_registrar_palabra(@admin, 'achon',      2, 1, 'hijo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'acheꞌe',     2, 1, 'oreja', NULL, @w);
CALL sp_registrar_palabra(@admin, 'aꞌülü',      2, 1, 'suegra', NULL, @w);
CALL sp_registrar_palabra(@admin, 'eejuu',      2, 1, 'olor', NULL, @w);
CALL sp_registrar_palabra(@admin, 'naiki',      2, 1, 'idioma', 'Aparece en wayuunaiki: "idioma de la gente".', @w);
CALL sp_registrar_palabra(@admin, 'anaa',       2, 2, 'estar bien', 'Verbo de estado.', @w);
CALL sp_registrar_palabra(@admin, 'aꞌanawaa',   2, 2, 'vestirse', NULL, @w);
CALL sp_registrar_palabra(@admin, 'aa',         2, 4, 'sí', NULL, @w);
CALL sp_registrar_palabra(@admin, 'maꞌi',       2, 4, 'muy', NULL, @w);
CALL sp_registrar_palabra(@admin, 'aliika',     2, 11, 'buenas tardes', 'Se puede anteponer anasü.', @w);
CALL sp_registrar_palabra(@admin, 'aipaꞌa',     2, 11, 'buenas noches', 'Se puede anteponer anasü.', @w);
CALL sp_registrar_palabra(@admin, 'kasaichi pünülia', 2, 11, '¿cuál es tu nombre?', NULL, @w);
CALL sp_registrar_palabra(@admin, 'aishi maꞌi pia tapüla', 2, 11, 'te quiero mucho', 'Dicho a un hombre; a una mujer: aisü maꞌi pia tapüla.', @w);
CALL sp_registrar_palabra(@admin, 'pümayaa',    2, 11, 'apúrate', NULL, @w);

-- 3. Nasa Yuwe (transcripción fonológica de González de Pérez, 2000)
CALL sp_registrar_palabra(@admin, 'teːtsʲ',     3, 6, 'uno', 'Transcripción fonológica.', @w);
CALL sp_registrar_palabra(@admin, 'eʔⁿdz',      3, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tekʰ',       3, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra(@admin, 'paʰⁿdz',     3, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'taʰts',      3, 6, 'cinco', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kseᵐba',     3, 6, 'diez', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ⁿdʲiktʰe',   3, 1, 'cabeza', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ⁿdʲkʰas',    3, 1, 'pelo', 'Pelo de la cabeza.', @w);
CALL sp_registrar_palabra(@admin, 'jaɸʲ',       3, 1, 'ojo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'juwe',       3, 1, 'boca', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kuse',       3, 1, 'mano', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tsʲiⁿda',    3, 1, 'pie', 'También: pierna.', @w);
CALL sp_registrar_palabra(@admin, 'kiʔtʰ',      3, 1, 'diente', NULL, @w);
CALL sp_registrar_palabra(@admin, 'pẽtʲ',       3, 1, 'cuello', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ũːs',        3, 1, 'corazón', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tʰũwa',      3, 1, 'oreja', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kʰaʔt',      3, 1, 'piel', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tutʲ',       3, 1, 'barriga', NULL, @w);
CALL sp_registrar_palabra(@admin, 'eː',         3, 1, 'sangre', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tsiⁿdz',     3, 1, 'espalda', NULL, @w);
CALL sp_registrar_palabra(@admin, 'nju',        3, 1, 'esposa', NULL, @w);
CALL sp_registrar_palabra(@admin, 'nmi',        3, 1, 'esposo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'jaktʰẽʔ',    3, 1, 'hermana', 'Forma usada por una hablante mujer.', @w);
CALL sp_registrar_palabra(@admin, 'taʰkʲ',      3, 1, 'animal', NULL, @w);
CALL sp_registrar_palabra(@admin, 'alku',       3, 1, 'perro', 'También se pronuncia alko.', @w);
CALL sp_registrar_palabra(@admin, 'ul',         3, 1, 'culebra', NULL, @w);
CALL sp_registrar_palabra(@admin, 'weⁿdʲ',      3, 1, 'pescado', NULL, @w);
CALL sp_registrar_palabra(@admin, 'βʲitsʲakwe', 3, 1, 'pájaro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kite',       3, 1, 'flor', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ets',        3, 1, 'hoja', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wetse',      3, 1, 'raíz', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ɸʲtũ',       3, 1, 'palo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'hʲutʰ',      3, 1, 'hierba', NULL, @w);
CALL sp_registrar_palabra(@admin, 'eːn',        3, 1, 'día', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kus',        3, 1, 'noche', NULL, @w);
CALL sp_registrar_palabra(@admin, 'aʔte',       3, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra(@admin, 'sek',        3, 1, 'sol', NULL, @w);
CALL sp_registrar_palabra(@admin, 'uʔkwe',      3, 5, 'yo', 'Forma usada por una hablante mujer; la de un hablante hombre es aᵑgʲ.', @w);
CALL sp_registrar_palabra(@admin, 'aᵑgʲ',       3, 5, 'yo', 'Forma usada por un hablante hombre.', @w);
CALL sp_registrar_palabra(@admin, 'iʔkwe',      3, 5, 'tú', 'Forma usada por una hablante mujer; la de un hablante hombre es iᵑgʲ.', @w);
CALL sp_registrar_palabra(@admin, 'kweʔs',      3, 5, 'nosotros', 'Compárese con kwe''sx, "nuestro".', @w);
CALL sp_registrar_palabra(@admin, 'kʲã',        3, 5, 'él', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kʲãwesʲ',    3, 5, 'ellos', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kiʰ',        3, 5, 'qué', 'Interrogativo.', @w);
CALL sp_registrar_palabra(@admin, 'ewna',       3, 3, 'bueno', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ewmesa',     3, 3, 'malo', 'Literalmente "no bueno".', @w);
CALL sp_registrar_palabra(@admin, 'wala',       3, 3, 'grande', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kuʰ',        3, 3, 'muchos', NULL, @w);
CALL sp_registrar_palabra(@admin, 'etse',       3, 3, 'frío', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ũʔ',         3, 2, 'comer', NULL, @w);
CALL sp_registrar_palabra(@admin, 'uʔ',         3, 2, 'caminar', 'También: ir.', @w);
CALL sp_registrar_palabra(@admin, 'juh',        3, 2, 'venir', NULL, @w);
CALL sp_registrar_palabra(@admin, 'uː',         3, 2, 'morir', NULL, @w);
CALL sp_registrar_palabra(@admin, 'us',         3, 2, 'dar', NULL, @w);
CALL sp_registrar_palabra(@admin, 'hiju',       3, 2, 'saber', 'También: conocer.', @w);
CALL sp_registrar_palabra(@admin, 'sʲiʰka',     3, 2, 'reír', NULL, @w);

-- 4. Namtrik
CALL sp_registrar_palabra(@admin, 'pip-tø',       4, 6, 'cuatro', 'Forma con el sufijo -tø de la tabla comparativa barbacoa.', @w);
CALL sp_registrar_palabra(@admin, 'tratrø-ka-tø', 4, 6, 'cinco', 'Forma de la tabla comparativa barbacoa.', @w);
CALL sp_registrar_palabra(@admin, 'kap',          4, 1, 'ojo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'u',            4, 1, 'flor', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wañi',         4, 1, 'niebla', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ya',           4, 1, 'casa', NULL, @w);
CALL sp_registrar_palabra(@admin, 'na',           4, 5, 'yo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'pul',          4, 2, 'secar', NULL, @w);
CALL sp_registrar_palabra(@admin, 'namui wam',    4, 11, 'nuestra voz', 'Nombre que los misak dan a su lengua; también "nuestra palabra".', @w);

-- 5. Kamëntšá (transcripción fonética de Huber y Reed, 1992)
CALL sp_registrar_palabra(@admin, 'kánta',      5, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ʃátʃna',     5, 6, 'cinco', NULL, @w);
CALL sp_registrar_palabra(@admin, 'bnɨ́tsan',    5, 6, 'diez', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ndɨtɕ-bé',   5, 1, 'piedra', NULL, @w);
CALL sp_registrar_palabra(@admin, 'betíje',     5, 1, 'árbol', 'También: betijé-ʃe.', @w);
CALL sp_registrar_palabra(@admin, 'kukuá-tɕe',  5, 1, 'mano', NULL, @w);
CALL sp_registrar_palabra(@admin, 'bɕnɨ-bé',    5, 1, 'ojo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wajá-ɕa',    5, 1, 'boca', NULL, @w);
CALL sp_registrar_palabra(@admin, 'stxɨnɨ́-xa',  5, 1, 'cabello', NULL, @w);
CALL sp_registrar_palabra(@admin, 'mɨntxá-xa',  5, 1, 'pierna', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ainána',     5, 1, 'corazón', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ʃéma',       5, 1, 'esposa', NULL, @w);
CALL sp_registrar_palabra(@admin, 'bojá',       5, 1, 'esposo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ʃembása',    5, 1, 'mujer', NULL, @w);
CALL sp_registrar_palabra(@admin, 'entɕá',      5, 1, 'hombre', 'También: jentɕá.', @w);
CALL sp_registrar_palabra(@admin, 'báse-tema',  5, 1, 'niño', NULL, @w);
CALL sp_registrar_palabra(@admin, 'beóna',      5, 1, 'pescado', NULL, @w);
CALL sp_registrar_palabra(@admin, 'tuámba',     5, 1, 'gallina', NULL, @w);
CALL sp_registrar_palabra(@admin, 'txowána',    5, 1, 'abeja', NULL, @w);
CALL sp_registrar_palabra(@admin, 'xuána',      5, 1, 'hormiga', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ʃákuana',    5, 1, 'hierba', NULL, @w);
CALL sp_registrar_palabra(@admin, 'xatmuána',   5, 2, 'beber', 'También: xobɕiána.', @w);
CALL sp_registrar_palabra(@admin, 'xinjána',    5, 2, 'ver', NULL, @w);
CALL sp_registrar_palabra(@admin, 'xabána',     5, 2, 'venir', NULL, @w);
CALL sp_registrar_palabra(@admin, 'xómanana',   5, 2, 'dormir', NULL, @w);
CALL sp_registrar_palabra(@admin, 'xajanána',   5, 2, 'decir', NULL, @w);
CALL sp_registrar_palabra(@admin, 'm-á-bo',     5, 2, '¡ven!', 'Imperativo de "venir".', @w);
CALL sp_registrar_palabra(@admin, 'áka',        5, 5, 'tú', 'También: usted.', @w);
CALL sp_registrar_palabra(@admin, 'tʃá',        5, 5, 'él', 'La misma forma sirve para "ella".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'ella', @w);
CALL sp_registrar_palabra(@admin, 'bɨ́nga',     5, 5, 'nosotros', 'Nosotros inclusivo (incluye a quien escucha).', @w);
CALL sp_registrar_palabra(@admin, 'tɕábe',      5, 3, 'bueno', 'También: tɕabá.', @w);

-- 6. Tikuna (numeración en base cinco)
CALL sp_registrar_palabra(@admin, 'ãgümücü',                 6, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wüxi mixepüx',            6, 6, 'cinco', 'Se forma como "uno cinco": la numeración es en base cinco.', @w);
CALL sp_registrar_palabra(@admin, 'naixmixwa rü wüxi',       6, 6, 'seis', 'Cinco más uno.', @w);
CALL sp_registrar_palabra(@admin, 'naixmixwa rü taxre',      6, 6, 'siete', 'Cinco más dos.', @w);
CALL sp_registrar_palabra(@admin, 'naixmixwa rü tomaxixpü',  6, 6, 'ocho', 'Cinco más tres.', @w);
CALL sp_registrar_palabra(@admin, 'naixmixwa rü ãgümücü',    6, 6, 'nueve', 'Cinco más cuatro.', @w);
CALL sp_registrar_palabra(@admin, 'guxmixepüx',              6, 6, 'diez', NULL, @w);
CALL sp_registrar_palabra(@admin, 'nai',                     6, 1, 'árbol', 'Nai-chápà-ànè: "árbol-copa-tierra".', @w);
CALL sp_registrar_palabra(@admin, 'pátá',                    6, 1, 'casa', 'Kú-ü-pátá: "tú haces casa".', @w);
CALL sp_registrar_palabra(@admin, 'ànè',                     6, 1, 'tierra', NULL, @w);
CALL sp_registrar_palabra(@admin, 'chápà',                   6, 1, 'copa', 'Copa de un árbol.', @w);
CALL sp_registrar_palabra(@admin, 'duüxügu',                 6, 1, 'lengua tikuna', 'Nombre propio de la lengua.', @w);
CALL sp_registrar_palabra(@admin, 'nuxmax',                  6, 11, 'hola', 'Saludo a una persona desconocida.', @w);
CALL sp_registrar_palabra(@admin, 'nuxmaxē pa corix',        6, 11, 'hola, señor', NULL, @w);
CALL sp_registrar_palabra(@admin, 'nuxmaxē pa chiurax',      6, 11, 'hola, señora', NULL, @w);
CALL sp_registrar_palabra(@admin, 'nuxmaxē pa chomücüx',     6, 11, 'hola, amigo', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ngexta cuxū',             6, 11, '¿a dónde vas?', 'Pregunta a una persona.', @w);
CALL sp_registrar_palabra(@admin, 'ngexta pexī',             6, 11, '¿a dónde van?', 'Pregunta a un grupo.', @w);
CALL sp_registrar_palabra(@admin, 'ngexta ne cuxū',          6, 11, '¿de dónde vienes?', NULL, @w);

-- 8. Emberá: numerales catío y formas reconstruidas del proto-emberá
CALL sp_registrar_palabra(@admin, 'ába',     8, 6, 'uno', 'Catío. En chamí: ''abá.', @w);
CALL sp_registrar_palabra(@admin, 'umé',     8, 6, 'dos', 'Catío. En el emberá del norte: ome.', @w);
CALL sp_registrar_palabra(@admin, 'ũbéa',    8, 6, 'tres', 'Catío. En el emberá del norte: õbea.', @w);
CALL sp_registrar_palabra(@admin, 'kʰimárẽ', 8, 6, 'cuatro', 'Catío. En el emberá del norte: kimárẽ.', @w);
CALL sp_registrar_palabra(@admin, 'wesomá',  8, 6, 'cinco', 'Catío. En el emberá del norte: huesoma.', @w);
CALL sp_registrar_palabra(@admin, 'do',      8, 1, 'río', 'Forma reconstruida del proto-emberá; también "agua".', @w);
CALL sp_registrar_palabra(@admin, 'de',      8, 1, 'casa', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'bakuru',  8, 1, 'árbol', 'Forma reconstruida del proto-emberá; también "palo".', @w);
CALL sp_registrar_palabra(@admin, 'hedeko',  8, 1, 'luna', 'Forma reconstruida del proto-emberá; variante edeko.', @w);
CALL sp_registrar_palabra(@admin, 'tã',      8, 1, 'sal', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'keru',    8, 1, 'hoja', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'βeda',    8, 1, 'pez', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'imama',   8, 1, 'tigre', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'kotutu',  8, 1, 'mono', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'usa',     8, 1, 'perro', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'βeki',    8, 1, 'venado', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'etekere', 8, 1, 'gallina', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'hua',     8, 1, 'mano', 'Forma reconstruida del proto-emberá; también "brazo".', @w);
CALL sp_registrar_palabra(@admin, 'boro',    8, 1, 'cabeza', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'kẽbu',    8, 1, 'nariz', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'dabu',    8, 1, 'ojo', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'kida',    8, 1, 'diente', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'ua',      8, 1, 'sangre', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'kĩrãme',  8, 1, 'lengua', 'El órgano. Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'uẽra',    8, 1, 'mujer', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'kau',     8, 1, 'hija', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'uara',    8, 1, 'hijo', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'tʃetʃa',  8, 1, 'padre', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'ko-',     8, 2, 'comer', 'Raíz verbal reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'do-',     8, 2, 'beber', 'Raíz verbal reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'wã-',     8, 2, 'ir', 'Raíz verbal reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'uru-',    8, 2, 'venir', 'Raíz verbal reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'mɯ̃',      8, 5, 'yo', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'βɯ',      8, 5, 'tú', 'Forma reconstruida del proto-emberá; también "usted".', @w);
CALL sp_registrar_palabra(@admin, 'kai',     8, 5, 'quién', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra(@admin, 'kãre',    8, 5, 'qué', 'Forma reconstruida del proto-emberá.', @w);

-- 9. Ikʉ
CALL sp_registrar_palabra(@admin, 'niβi',    9, 5, 'nosotros', NULL, @w);
CALL sp_registrar_palabra(@admin, 'miβi',    9, 5, 'ustedes', NULL, @w);
CALL sp_registrar_palabra(@admin, 'ikənaʔ',  9, 5, 'ellos', 'Tercera persona plural.', @w);

-- 10. Sikuani
CALL sp_registrar_palabra(@admin, 'kaenːe',       10, 6, 'uno', NULL, @w);
CALL sp_registrar_palabra(@admin, 'anihanːebehe', 10, 6, 'dos', 'Variante: nawanːebehe.', @w);
CALL sp_registrar_palabra(@admin, 'akweyabi',     10, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra(@admin, 'kwatro',       10, 6, 'cuatro', 'Préstamo del español "cuatro".', @w);
CALL sp_registrar_palabra(@admin, 'kinko',        10, 6, 'cinco', 'Préstamo del español "cinco".', @w);
CALL sp_registrar_palabra(@admin, 'tulíquisì',    10, 1, 'collar de cuentas', NULL, @w);
CALL sp_registrar_palabra(@admin, 'wánali',       10, 1, 'cristal', NULL, @w);
CALL sp_registrar_palabra(@admin, 'culèmayúwa',   10, 1, 'tortuga', 'Una especie de tortuga.', @w);
CALL sp_registrar_palabra(@admin, 'jútabài',      10, 1, 'barranquero', 'Ave también llamada momoto.', @w);

-- ---------------------------------------------------------------------
-- Historial (16) — el trigger trg_historial_ai llena Consulta.
-- La usuaria 3 consulta TODAS las palabras inga (para la división).
-- ---------------------------------------------------------------------
INSERT INTO Historial (fecha_hora, termino_buscado, id_usuario) VALUES
 ('2026-09-03 10:15:00', 'sol',       1),
 ('2026-09-03 10:17:30', 'agua',      1),
 ('2026-09-05 16:40:00', 'aba',       2),
 ('2026-09-07 08:05:00', 'inti',      3),
 ('2026-09-07 08:06:10', 'killa',     3),
 ('2026-09-07 08:07:45', 'aswa',      3),
 ('2026-09-12 19:20:00', 'luna',      4),
 ('2026-09-15 11:00:00', 'uno',       5),
 ('2026-09-20 14:30:00', 'maíz',      6),
 ('2026-09-28 09:45:00', 'perro',     7),
 ('2026-10-02 21:10:00', 'gente',     8),
 ('2026-10-09 07:55:00', 'arcoíris',  9),
 ('2026-10-15 13:25:00', 'casa',     10),
 ('2026-10-21 17:00:00', 'sol',       2),
 ('2026-11-04 12:00:00', 'yo',        1),
 ('2026-11-18 18:35:00', 'conejo',    5);
