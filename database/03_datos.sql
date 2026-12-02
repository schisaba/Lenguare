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
-- (clave_hash = BCrypt de esa contraseña, generado por el backend).
-- Roles web: 1 admin, 2-3 editores, el resto lectores.
-- ---------------------------------------------------------------------
INSERT INTO Usuario (id_usuario, nombre, correo, clave_hash, rol, fecha_registro) VALUES
 (1,  'Laura Gómez',          'laura.gomez@example.com',     '$2a$10$hn.ZXuW11fdOpckL8dXX8.W2X8Ny.zKCLBhwuxFZVa3rrz7LEp/5a', 'admin',  '2026-08-01'),
 (2,  'Andrés Rojas',         'andres.rojas@example.com',    '$2a$10$96ZFhyMAyUd7ds7Q/E5pW.i9QEqFjP6RHhF1l//sUIBJEIDPBveAG', 'editor', '2026-08-05'),
 (3,  'Camila Torres',        'camila.torres@example.com',   '$2a$10$3Nl0GRlfBq5PpaC2Z7PXle82w0kkKucx15.2hxUNZpGDuc0xaVNk.', 'editor', '2026-08-12'),
 (4,  'Julián Pérez',         'julian.perez@example.com',    '$2a$10$QMb.5Jyy1Rb/2dJ5GmDaMOVxmgiOcHlCqsgh6s/koFLEcg4nyXk5m', 'lector', '2026-08-20'),
 (5,  'Valentina Ríos',       'valentina.rios@example.com',  '$2a$10$6aB9aHc2.MdNmrBMeZ4ksu3NwNRDTB7u/d66kdgugQxlEbxpdo3he', 'lector', '2026-09-02'),
 (6,  'Santiago Díaz',        'santiago.diaz@example.com',   '$2a$10$YH1962fh4xHl9G/km3YxwewBQpmEWUow..fMSFa6eotxv0b2cOHNq', 'lector', '2026-09-10'),
 (7,  'María Fernanda López', 'maria.lopez@example.com',     '$2a$10$REZZ2Bsb7vj6JfEE7hHLJey9St3rwEleH1GN4aO6UBmCsHaz820X6', 'lector', NULL),
 (8,  '  Daniel Castro ',     '  DANIEL.Castro@Example.com', '$2a$10$uRcvL2sxQO7gVKmPhuSjNON6TPlBnHRlFe/PnrUluebGCbAEDOoEu', 'lector', NULL),
 (9,  'Natalia Herrera',      'natalia.herrera@example.com', '$2a$10$KSk.nWgyDNXPEwEiPDvd0eYO0119LBZsCVpe2Wq69a/M5xpQ.7AnW', 'lector', '2026-10-01'),
 (10, 'Felipe Moreno',        'felipe.moreno@example.com',   '$2a$10$cbqn1srBFyciz18/D.eNmOuJOZFdTyoQdXEF3dZwaWRB8BbV3Zrli', 'lector', NULL);

-- ---------------------------------------------------------------------
-- Pueblo indígena (11) + Ubicacion (vía sp_registrar_pueblo)
-- CALL sp_registrar_pueblo(nombre, autodenominación, población, vitalidad,
--                          id_lengua, id_región_principal, @id)
-- ---------------------------------------------------------------------
CALL sp_registrar_pueblo('Muisca', 'Muysca', NULL, 30, 1, 1, @p_muisca);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (2, @p_muisca);

CALL sp_registrar_pueblo('Wayuu', 'Wayuu', 380460, 85, 2, 3, @p_wayuu);

CALL sp_registrar_pueblo('Nasa', 'Nasa', 243176, 80, 3, 4, @p_nasa);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (5, @p_nasa);

CALL sp_registrar_pueblo('Misak', 'Misak', 20780, 75, 4, 6, @p_misak);

CALL sp_registrar_pueblo('Kamëntšá', 'Kamëntšá', NULL, 55, 5, 7, @p_kamentsa);

CALL sp_registrar_pueblo('Tikuna', NULL, 8000, 80, 6, 10, @p_tikuna);

CALL sp_registrar_pueblo('Inga', 'Inga', NULL, 50, 7, 7, @p_inga);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (8, @p_inga), (9, @p_inga);

CALL sp_registrar_pueblo('Emberá Chamí', 'Embera', NULL, 70, 8, 11, @p_chami);

CALL sp_registrar_pueblo('Emberá Katío', 'Embera', NULL, 65, 8, 12, @p_katio);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (17, @p_katio);

CALL sp_registrar_pueblo('Arhuaco', 'Ikʉ', 34711, 85, 9, 13, @p_arhuaco);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (14, @p_arhuaco);

CALL sp_registrar_pueblo('Sikuani', 'Jiwi', NULL, 75, 10, 15, @p_sikuani);
INSERT INTO Ubicacion (id_region, id_pueblo) VALUES (16, @p_sikuani);

-- ---------------------------------------------------------------------
-- Datos culturales (14) + Curiosidades (vía sp_asociar_dato_cultural)
-- ---------------------------------------------------------------------
CALL sp_asociar_dato_cultural('Ritual',
  'Ceremonia de la balsa en la laguna de Guatavita: el cacique ofrendaba oro al agua. Es el origen de la leyenda de El Dorado.',
  @p_muisca, @d);
CALL sp_asociar_dato_cultural('Agricultura',
  'Cultivo de maíz (aba) y papa (iome) en el altiplano, base de su alimentación y de la chicha.',
  @p_muisca, @d);
CALL sp_asociar_dato_cultural('Economía',
  'Producción e intercambio de sal (nygua) en Zipaquirá y Nemocón con pueblos vecinos.',
  @p_muisca, @d);
CALL sp_asociar_dato_cultural('Organización social',
  'Sistema normativo aplicado por el pütchipüꞌü (palabrero), declarado Patrimonio Cultural Inmaterial por la UNESCO en 2010.',
  @p_wayuu, @d);
CALL sp_asociar_dato_cultural('Artesanía',
  'Tejido de mochilas y chinchorros, saber transmitido entre mujeres.',
  @p_wayuu, @d);
CALL sp_asociar_dato_cultural('Organización social',
  'Guardia Indígena (Kiwe Thegnas), que protege el territorio con el bastón de mando como símbolo de autoridad.',
  @p_nasa, @d);
CALL sp_asociar_dato_cultural('Vestimenta',
  'Atuendo tradicional azul y sombrero tejido (tampalkuari), símbolo de identidad misak.',
  @p_misak, @d);
CALL sp_asociar_dato_cultural('Festividad',
  'Bëtscnaté o Día Grande (Carnaval del Perdón) en el Valle de Sibundoy, celebrado antes del miércoles de ceniza.',
  @p_kamentsa, @d);
-- Celebración compartida con el pueblo inga (N:M en Curiosidades).
INSERT INTO Curiosidades (id_pueblo, id_dato) VALUES (@p_inga, @d);
CALL sp_asociar_dato_cultural('Medicina tradicional',
  'Uso ceremonial del yagé guiado por los taitas, médicos tradicionales.',
  @p_inga, @d);
CALL sp_asociar_dato_cultural('Ritual',
  'Pelazón: ritual de iniciación de las jóvenes tikuna.',
  @p_tikuna, @d);
CALL sp_asociar_dato_cultural('Arte corporal',
  'Pintura corporal con jagua y collares de chaquiras con diseños geométricos.',
  @p_chami, @d);
INSERT INTO Curiosidades (id_pueblo, id_dato) VALUES (@p_katio, @d);
CALL sp_asociar_dato_cultural('Cosmovisión',
  'Los mamos son las autoridades espirituales; la Sierra Nevada es considerada el corazón del mundo.',
  @p_arhuaco, @d);
CALL sp_asociar_dato_cultural('Artesanía',
  'Mochila arhuaca tejida en lana de oveja, cuyos diseños representan elementos del territorio.',
  @p_arhuaco, @d);
CALL sp_asociar_dato_cultural('Gastronomía',
  'Casabe y mañoco elaborados a partir de la yuca brava.',
  @p_sikuani, @d);

-- ---------------------------------------------------------------------
-- Palabras + Lengua_Palabra + Palabra_Cate + Traduccion
-- CALL sp_registrar_palabra(escrito, id_lengua, id_categoria,
--                           traducción, contexto, @id_palabra)
-- Categorías: 1 sust. 2 verbo 3 adj. 5 pron. 6 num. 7 dem. 11 expr.
-- ---------------------------------------------------------------------

-- 1. Muisca
CALL sp_registrar_palabra('sua',    1, 1, 'sol', 'También significa "día"; el dios Sol se llama Sué o Sua.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES ('Los muiscas contaban el tiempo por soles.', 'día', @w);
CALL sp_registrar_palabra('aba',    1, 1, 'maíz', 'Base de la agricultura muisca en el altiplano.', @w);
CALL sp_registrar_palabra('muysca', 1, 1, 'gente', 'De aquí viene el nombre del pueblo muisca.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'persona', @w);
CALL sp_registrar_palabra('cubun',  1, 1, 'lengua', 'muysccubun = muysca + cubun: "lengua de la gente".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'palabra', @w);
CALL sp_registrar_palabra('quyca',  1, 1, 'tierra', 'También: mundo, región.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'mundo', @w);
CALL sp_registrar_palabra('gata',   1, 1, 'fuego', 'También: candela.', @w);
CALL sp_registrar_palabra('fo',     1, 1, 'zorro', NULL, @w);
CALL sp_registrar_palabra('iome',   1, 1, 'papa', 'Tubérculo cultivado junto al maíz.', @w);
CALL sp_registrar_palabra('nygua',  1, 1, 'sal', 'La sal de Zipaquirá y Nemocón era producto de intercambio.', @w);
CALL sp_registrar_palabra('nyia',   1, 1, 'oro', 'También: dinero.', @w);
CALL sp_registrar_palabra('ata',    1, 6, 'uno', NULL, @w);
CALL sp_registrar_palabra('boza',   1, 6, 'dos', 'No confundir con el topónimo Bosa.', @w);
CALL sp_registrar_palabra('mica',   1, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra('hycha',  1, 5, 'yo', 'Pronombre personal de primera persona.', @w);
CALL sp_registrar_palabra('cho',    1, 3, 'bueno', NULL, @w);
CALL sp_registrar_palabra('gaxie',  1, 3, 'pequeño', NULL, @w);

-- 2. Wayuunaiki
CALL sp_registrar_palabra('wüin',    2, 1, 'agua', 'El dialecto wüinpümüin toma su nombre de esta palabra.', @w);
CALL sp_registrar_palabra('kaꞌi',    2, 1, 'sol', 'La ꞌ representa una oclusión glotal.', @w);
CALL sp_registrar_palabra('kashi',   2, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra('wayuu',   2, 1, 'persona', 'Wayuunaiki = "el habla de la gente".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'gente', @w);
CALL sp_registrar_palabra('atpanaa', 2, 1, 'conejo', NULL, @w);
CALL sp_registrar_palabra('amüchi',  2, 1, 'vasija de barro', 'Múcura usada para guardar agua.', @w);
CALL sp_registrar_palabra('alama',   2, 1, 'pasto', NULL, @w);
CALL sp_registrar_palabra('wanee',   2, 6, 'uno', 'Los numerales van antes del sustantivo.', @w);
CALL sp_registrar_palabra('piama',   2, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra('apünüin', 2, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra('taya',    2, 5, 'yo', NULL, @w);
CALL sp_registrar_palabra('pia',     2, 5, 'tú', NULL, @w);
CALL sp_registrar_palabra('chi',     2, 7, 'este', 'Demostrativo masculino.', @w);
CALL sp_registrar_palabra('jamaya pia',        2, 11, '¿cómo estás?', 'Saludo dirigido a una persona.', @w);
CALL sp_registrar_palabra('anayaawatsü saaꞌu', 2, 11, 'gracias', NULL, @w);

-- 3. Nasa Yuwe
CALL sp_registrar_palabra('nasa', 3, 1, 'gente', 'Nombre propio del pueblo.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'persona', @w);
CALL sp_registrar_palabra('yuwe', 3, 1, 'lengua', 'Nasa yuwe: "lengua nasa".', @w);
CALL sp_registrar_palabra('kiwe', 3, 1, 'tierra', 'Kwe''sx Yu Kiwe: "nuestra agua y nuestra tierra".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES ('Kiwe Thegnas: guardia indígena, "cuidadores del territorio".', 'territorio', @w);
CALL sp_registrar_palabra('yu', 3, 1, 'agua', 'Kwe''sx Yu Kiwe: "nuestra agua y nuestra tierra" (nombre de un resguardo).', @w);
CALL sp_registrar_palabra('uma', 3, 1, 'madre', NULL, @w);
CALL sp_registrar_palabra('tay', 3, 1, 'padre', NULL, @w);
CALL sp_registrar_palabra('kwe''sx', 3, 5, 'nuestro', 'Pronombre posesivo de primera persona plural.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'nuestra', @w);
CALL sp_registrar_palabra('uma kiwe', 3, 11, 'Madre Tierra', 'Concepto central de la cosmovisión nasa.', @w);

-- 4. Namtrik
CALL sp_registrar_palabra('pi',    4, 1, 'agua', 'Pi nika amtrap: "vamos cargando agua".', @w);
CALL sp_registrar_palabra('pych',  4, 1, 'sol', NULL, @w);
CALL sp_registrar_palabra('pyl',   4, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra('wera',  4, 1, 'perro', NULL, @w);
CALL sp_registrar_palabra('misak', 4, 1, 'gente', 'Autodenominación del pueblo.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'persona', @w);
CALL sp_registrar_palabra('myk',   4, 1, 'hombre', NULL, @w);
CALL sp_registrar_palabra('ixuk',  4, 1, 'mujer', NULL, @w);
CALL sp_registrar_palabra('xuk',   4, 1, 'piedra', NULL, @w);
CALL sp_registrar_palabra('kan',   4, 6, 'uno', NULL, @w);
CALL sp_registrar_palabra('pa',    4, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra('pyn',   4, 6, 'tres', NULL, @w);

-- 5. Kamëntšá (transcripción fonética tomada de la fuente)
CALL sp_registrar_palabra('bújeʃe',    5, 1, 'agua', 'Transcripción fonética.', @w);
CALL sp_registrar_palabra('ʃínje',     5, 1, 'sol', NULL, @w);
CALL sp_registrar_palabra('xuaʃkóna',  5, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra('bʃántse',   5, 1, 'tierra', NULL, @w);
CALL sp_registrar_palabra('jébna',     5, 1, 'casa', NULL, @w);
CALL sp_registrar_palabra('mátse',     5, 1, 'maíz', NULL, @w);
CALL sp_registrar_palabra('entɕánga',  5, 1, 'gente', NULL, @w);
CALL sp_registrar_palabra('kéɕe',      5, 1, 'perro', NULL, @w);
CALL sp_registrar_palabra('taitá',     5, 1, 'padre', NULL, @w);
CALL sp_registrar_palabra('mamá',      5, 1, 'madre', NULL, @w);
CALL sp_registrar_palabra('kánje',     5, 6, 'uno', NULL, @w);
CALL sp_registrar_palabra('úta',       5, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra('únga',      5, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra('átɕe',      5, 5, 'yo', NULL, @w);
CALL sp_registrar_palabra('xasána',    5, 2, 'comer', NULL, @w);
CALL sp_registrar_palabra('bɨ́ts',      5, 3, 'grande', NULL, @w);

-- 6. Tikuna (lengua tonal)
CALL sp_registrar_palabra('dexá',      6, 1, 'agua', NULL, @w);
CALL sp_registrar_palabra('iake',      6, 1, 'sol', NULL, @w);
CALL sp_registrar_palabra('tawēmake',  6, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra('airu',      6, 1, 'perro', NULL, @w);
CALL sp_registrar_palabra('chatü',     6, 1, 'hombre', NULL, @w);
CALL sp_registrar_palabra('ngexüi',    6, 1, 'mujer', NULL, @w);
CALL sp_registrar_palabra('wüxi',      6, 6, 'uno', 'Sistema de numeración en base cinco.', @w);
CALL sp_registrar_palabra('taxre',     6, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra('tomaxixpü', 6, 6, 'tres', NULL, @w);

-- 7. Inga
CALL sp_registrar_palabra('inti',  7, 1, 'sol', 'Taita Inti: padre Sol, energía de luz.', @w);
CALL sp_registrar_palabra('killa', 7, 1, 'luna', 'Mamita Killa: madre Luna.', @w);
CALL sp_registrar_palabra('aswa',  7, 1, 'chicha de maíz', 'Bebida fermentada de maíz.', @w);

-- 8. Emberá
CALL sp_registrar_palabra('embera', 8, 1, 'persona', 'Autodenominación: "ser humano".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'ser humano', @w);
CALL sp_registrar_palabra('bánia',  8, 1, 'agua', 'Variante katío.', @w);

-- 9. Ikʉ
CALL sp_registrar_palabra('nən',     9, 5, 'yo', NULL, @w);
CALL sp_registrar_palabra('ma',      9, 5, 'tú', NULL, @w);
CALL sp_registrar_palabra('a',       9, 5, 'él', 'Tercera persona singular.', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'ella', @w);
CALL sp_registrar_palabra('unkəsia', 9, 1, 'brazalete protector', NULL, @w);

-- 10. Sikuani
CALL sp_registrar_palabra('mátacàbi',   10, 1, 'día', NULL, @w);
CALL sp_registrar_palabra('wayáfo',     10, 1, 'sabana', NULL, @w);
CALL sp_registrar_palabra('púca',       10, 1, 'lago', NULL, @w);
CALL sp_registrar_palabra('náwa',       10, 1, 'quema de sabana', NULL, @w);
CALL sp_registrar_palabra('pàlupáluma', 10, 1, 'conejo', NULL, @w);
CALL sp_registrar_palabra('nónojì',     10, 1, 'ají', NULL, @w);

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
CALL sp_registrar_palabra('muyhyca',   1, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra('hyzca',     1, 6, 'cinco', NULL, @w);
CALL sp_registrar_palabra('ta',        1, 6, 'seis', NULL, @w);
CALL sp_registrar_palabra('cuhupqua',  1, 6, 'siete', NULL, @w);
CALL sp_registrar_palabra('suhuza',    1, 6, 'ocho', NULL, @w);
CALL sp_registrar_palabra('aca',       1, 6, 'nueve', NULL, @w);
CALL sp_registrar_palabra('ubchihica', 1, 6, 'diez', NULL, @w);
CALL sp_registrar_palabra('gueta',     1, 6, 'veinte', 'La numeración muisca es vigesimal: se cuenta por veintenas.', @w);
CALL sp_registrar_palabra('mue',       1, 5, 'tú', 'También: usted.', @w);
CALL sp_registrar_palabra('as',        1, 5, 'él', 'También se escribe asy; sirve para "ella", "ellos" y "ellas".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'ella', @w);
CALL sp_registrar_palabra('mie',       1, 5, 'ustedes', 'También: vosotros.', @w);
CALL sp_registrar_palabra('sie',       1, 1, 'agua', NULL, @w);
CALL sp_registrar_palabra('zysquy',    1, 1, 'cabeza', NULL, @w);
CALL sp_registrar_palabra('uba',       1, 1, 'cara', 'También: rostro.', @w);
CALL sp_registrar_palabra('saca',      1, 1, 'nariz', NULL, @w);
CALL sp_registrar_palabra('quyhyca',   1, 1, 'boca', NULL, @w);
CALL sp_registrar_palabra('quihicha',  1, 1, 'pie', 'Los números del 11 al 19 se forman con quihicha: "pie" más uno, dos...', @w);
CALL sp_registrar_palabra('yta',       1, 1, 'mano', NULL, @w);
CALL sp_registrar_palabra('paba',      1, 1, 'padre', 'También: papá.', @w);
CALL sp_registrar_palabra('uaia',      1, 1, 'madre', 'También se escribe guaia.', @w);
CALL sp_registrar_palabra('nyquy',     1, 1, 'hermano', NULL, @w);
CALL sp_registrar_palabra('uahaza',    1, 1, 'hermana', NULL, @w);
CALL sp_registrar_palabra('caca',      1, 1, 'abuela', NULL, @w);
CALL sp_registrar_palabra('uexica',    1, 1, 'abuelo', 'También se escribe guexica.', @w);
CALL sp_registrar_palabra('to',        1, 1, 'perro', NULL, @w);
CALL sp_registrar_palabra('nymy',      1, 1, 'jaguar', NULL, @w);
CALL sp_registrar_palabra('quye',      1, 1, 'árbol', 'También: hoja.', @w);
CALL sp_registrar_palabra('choâ',      1, 11, 'hola', 'Saludo.', @w);
CALL sp_registrar_palabra('chogue',    1, 11, '¡bien!', 'Respuesta al saludo.', @w);

-- 2. Wayuunaiki
CALL sp_registrar_palabra('pienchi',    2, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra('jarai',      2, 6, 'cinco', 'La misma forma significa también "¿quién?" (masculino).', @w);
CALL sp_registrar_palabra('aippirua',   2, 6, 'seis', 'También se escribe aipirua.', @w);
CALL sp_registrar_palabra('akaratachi', 2, 6, 'siete', 'También: akaraishi.', @w);
CALL sp_registrar_palabra('mekiisat',   2, 6, 'ocho', NULL, @w);
CALL sp_registrar_palabra('mekietsat',  2, 6, 'nueve', 'También: mekieꞌetsat.', @w);
CALL sp_registrar_palabra('poꞌloo',     2, 6, 'diez', 'También se escribe poloo.', @w);
CALL sp_registrar_palabra('waya',       2, 5, 'nosotros', NULL, @w);
CALL sp_registrar_palabra('jia',        2, 5, 'ustedes', 'También: jaya.', @w);
CALL sp_registrar_palabra('nia',        2, 5, 'él', NULL, @w);
CALL sp_registrar_palabra('shia',       2, 5, 'ella', NULL, @w);
CALL sp_registrar_palabra('naya',       2, 5, 'ellos', 'También se escribe naua; sirve para "ellas".', @w);
CALL sp_registrar_palabra('jarat',      2, 5, 'quién', 'Forma no masculina; la masculina es jarai.', @w);
CALL sp_registrar_palabra('tü',         2, 7, 'esta', 'Demostrativo no masculino, cerca de quien habla.', @w);
CALL sp_registrar_palabra('na',         2, 7, 'estos', 'Demostrativo plural.', @w);
CALL sp_registrar_palabra('achon',      2, 1, 'hijo', NULL, @w);
CALL sp_registrar_palabra('acheꞌe',     2, 1, 'oreja', NULL, @w);
CALL sp_registrar_palabra('aꞌülü',      2, 1, 'suegra', NULL, @w);
CALL sp_registrar_palabra('eejuu',      2, 1, 'olor', NULL, @w);
CALL sp_registrar_palabra('naiki',      2, 1, 'idioma', 'Aparece en wayuunaiki: "idioma de la gente".', @w);
CALL sp_registrar_palabra('anaa',       2, 2, 'estar bien', 'Verbo de estado.', @w);
CALL sp_registrar_palabra('aꞌanawaa',   2, 2, 'vestirse', NULL, @w);
CALL sp_registrar_palabra('aa',         2, 4, 'sí', NULL, @w);
CALL sp_registrar_palabra('maꞌi',       2, 4, 'muy', NULL, @w);
CALL sp_registrar_palabra('aliika',     2, 11, 'buenas tardes', 'Se puede anteponer anasü.', @w);
CALL sp_registrar_palabra('aipaꞌa',     2, 11, 'buenas noches', 'Se puede anteponer anasü.', @w);
CALL sp_registrar_palabra('kasaichi pünülia', 2, 11, '¿cuál es tu nombre?', NULL, @w);
CALL sp_registrar_palabra('aishi maꞌi pia tapüla', 2, 11, 'te quiero mucho', 'Dicho a un hombre; a una mujer: aisü maꞌi pia tapüla.', @w);
CALL sp_registrar_palabra('pümayaa',    2, 11, 'apúrate', NULL, @w);

-- 3. Nasa Yuwe (transcripción fonológica de González de Pérez, 2000)
CALL sp_registrar_palabra('teːtsʲ',     3, 6, 'uno', 'Transcripción fonológica.', @w);
CALL sp_registrar_palabra('eʔⁿdz',      3, 6, 'dos', NULL, @w);
CALL sp_registrar_palabra('tekʰ',       3, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra('paʰⁿdz',     3, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra('taʰts',      3, 6, 'cinco', NULL, @w);
CALL sp_registrar_palabra('kseᵐba',     3, 6, 'diez', NULL, @w);
CALL sp_registrar_palabra('ⁿdʲiktʰe',   3, 1, 'cabeza', NULL, @w);
CALL sp_registrar_palabra('ⁿdʲkʰas',    3, 1, 'pelo', 'Pelo de la cabeza.', @w);
CALL sp_registrar_palabra('jaɸʲ',       3, 1, 'ojo', NULL, @w);
CALL sp_registrar_palabra('juwe',       3, 1, 'boca', NULL, @w);
CALL sp_registrar_palabra('kuse',       3, 1, 'mano', NULL, @w);
CALL sp_registrar_palabra('tsʲiⁿda',    3, 1, 'pie', 'También: pierna.', @w);
CALL sp_registrar_palabra('kiʔtʰ',      3, 1, 'diente', NULL, @w);
CALL sp_registrar_palabra('pẽtʲ',       3, 1, 'cuello', NULL, @w);
CALL sp_registrar_palabra('ũːs',        3, 1, 'corazón', NULL, @w);
CALL sp_registrar_palabra('tʰũwa',      3, 1, 'oreja', NULL, @w);
CALL sp_registrar_palabra('kʰaʔt',      3, 1, 'piel', NULL, @w);
CALL sp_registrar_palabra('tutʲ',       3, 1, 'barriga', NULL, @w);
CALL sp_registrar_palabra('eː',         3, 1, 'sangre', NULL, @w);
CALL sp_registrar_palabra('tsiⁿdz',     3, 1, 'espalda', NULL, @w);
CALL sp_registrar_palabra('nju',        3, 1, 'esposa', NULL, @w);
CALL sp_registrar_palabra('nmi',        3, 1, 'esposo', NULL, @w);
CALL sp_registrar_palabra('jaktʰẽʔ',    3, 1, 'hermana', 'Forma usada por una hablante mujer.', @w);
CALL sp_registrar_palabra('taʰkʲ',      3, 1, 'animal', NULL, @w);
CALL sp_registrar_palabra('alku',       3, 1, 'perro', 'También se pronuncia alko.', @w);
CALL sp_registrar_palabra('ul',         3, 1, 'culebra', NULL, @w);
CALL sp_registrar_palabra('weⁿdʲ',      3, 1, 'pescado', NULL, @w);
CALL sp_registrar_palabra('βʲitsʲakwe', 3, 1, 'pájaro', NULL, @w);
CALL sp_registrar_palabra('kite',       3, 1, 'flor', NULL, @w);
CALL sp_registrar_palabra('ets',        3, 1, 'hoja', NULL, @w);
CALL sp_registrar_palabra('wetse',      3, 1, 'raíz', NULL, @w);
CALL sp_registrar_palabra('ɸʲtũ',       3, 1, 'palo', NULL, @w);
CALL sp_registrar_palabra('hʲutʰ',      3, 1, 'hierba', NULL, @w);
CALL sp_registrar_palabra('eːn',        3, 1, 'día', NULL, @w);
CALL sp_registrar_palabra('kus',        3, 1, 'noche', NULL, @w);
CALL sp_registrar_palabra('aʔte',       3, 1, 'luna', NULL, @w);
CALL sp_registrar_palabra('sek',        3, 1, 'sol', NULL, @w);
CALL sp_registrar_palabra('uʔkwe',      3, 5, 'yo', 'Forma usada por una hablante mujer; la de un hablante hombre es aᵑgʲ.', @w);
CALL sp_registrar_palabra('aᵑgʲ',       3, 5, 'yo', 'Forma usada por un hablante hombre.', @w);
CALL sp_registrar_palabra('iʔkwe',      3, 5, 'tú', 'Forma usada por una hablante mujer; la de un hablante hombre es iᵑgʲ.', @w);
CALL sp_registrar_palabra('kweʔs',      3, 5, 'nosotros', 'Compárese con kwe''sx, "nuestro".', @w);
CALL sp_registrar_palabra('kʲã',        3, 5, 'él', NULL, @w);
CALL sp_registrar_palabra('kʲãwesʲ',    3, 5, 'ellos', NULL, @w);
CALL sp_registrar_palabra('kiʰ',        3, 5, 'qué', 'Interrogativo.', @w);
CALL sp_registrar_palabra('ewna',       3, 3, 'bueno', NULL, @w);
CALL sp_registrar_palabra('ewmesa',     3, 3, 'malo', 'Literalmente "no bueno".', @w);
CALL sp_registrar_palabra('wala',       3, 3, 'grande', NULL, @w);
CALL sp_registrar_palabra('kuʰ',        3, 3, 'muchos', NULL, @w);
CALL sp_registrar_palabra('etse',       3, 3, 'frío', NULL, @w);
CALL sp_registrar_palabra('ũʔ',         3, 2, 'comer', NULL, @w);
CALL sp_registrar_palabra('uʔ',         3, 2, 'caminar', 'También: ir.', @w);
CALL sp_registrar_palabra('juh',        3, 2, 'venir', NULL, @w);
CALL sp_registrar_palabra('uː',         3, 2, 'morir', NULL, @w);
CALL sp_registrar_palabra('us',         3, 2, 'dar', NULL, @w);
CALL sp_registrar_palabra('hiju',       3, 2, 'saber', 'También: conocer.', @w);
CALL sp_registrar_palabra('sʲiʰka',     3, 2, 'reír', NULL, @w);

-- 4. Namtrik
CALL sp_registrar_palabra('pip-tø',       4, 6, 'cuatro', 'Forma con el sufijo -tø de la tabla comparativa barbacoa.', @w);
CALL sp_registrar_palabra('tratrø-ka-tø', 4, 6, 'cinco', 'Forma de la tabla comparativa barbacoa.', @w);
CALL sp_registrar_palabra('kap',          4, 1, 'ojo', NULL, @w);
CALL sp_registrar_palabra('u',            4, 1, 'flor', NULL, @w);
CALL sp_registrar_palabra('wañi',         4, 1, 'niebla', NULL, @w);
CALL sp_registrar_palabra('ya',           4, 1, 'casa', NULL, @w);
CALL sp_registrar_palabra('na',           4, 5, 'yo', NULL, @w);
CALL sp_registrar_palabra('pul',          4, 2, 'secar', NULL, @w);
CALL sp_registrar_palabra('namui wam',    4, 11, 'nuestra voz', 'Nombre que los misak dan a su lengua; también "nuestra palabra".', @w);

-- 5. Kamëntšá (transcripción fonética de Huber y Reed, 1992)
CALL sp_registrar_palabra('kánta',      5, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra('ʃátʃna',     5, 6, 'cinco', NULL, @w);
CALL sp_registrar_palabra('bnɨ́tsan',    5, 6, 'diez', NULL, @w);
CALL sp_registrar_palabra('ndɨtɕ-bé',   5, 1, 'piedra', NULL, @w);
CALL sp_registrar_palabra('betíje',     5, 1, 'árbol', 'También: betijé-ʃe.', @w);
CALL sp_registrar_palabra('kukuá-tɕe',  5, 1, 'mano', NULL, @w);
CALL sp_registrar_palabra('bɕnɨ-bé',    5, 1, 'ojo', NULL, @w);
CALL sp_registrar_palabra('wajá-ɕa',    5, 1, 'boca', NULL, @w);
CALL sp_registrar_palabra('stxɨnɨ́-xa',  5, 1, 'cabello', NULL, @w);
CALL sp_registrar_palabra('mɨntxá-xa',  5, 1, 'pierna', NULL, @w);
CALL sp_registrar_palabra('ainána',     5, 1, 'corazón', NULL, @w);
CALL sp_registrar_palabra('ʃéma',       5, 1, 'esposa', NULL, @w);
CALL sp_registrar_palabra('bojá',       5, 1, 'esposo', NULL, @w);
CALL sp_registrar_palabra('ʃembása',    5, 1, 'mujer', NULL, @w);
CALL sp_registrar_palabra('entɕá',      5, 1, 'hombre', 'También: jentɕá.', @w);
CALL sp_registrar_palabra('báse-tema',  5, 1, 'niño', NULL, @w);
CALL sp_registrar_palabra('beóna',      5, 1, 'pescado', NULL, @w);
CALL sp_registrar_palabra('tuámba',     5, 1, 'gallina', NULL, @w);
CALL sp_registrar_palabra('txowána',    5, 1, 'abeja', NULL, @w);
CALL sp_registrar_palabra('xuána',      5, 1, 'hormiga', NULL, @w);
CALL sp_registrar_palabra('ʃákuana',    5, 1, 'hierba', NULL, @w);
CALL sp_registrar_palabra('xatmuána',   5, 2, 'beber', 'También: xobɕiána.', @w);
CALL sp_registrar_palabra('xinjána',    5, 2, 'ver', NULL, @w);
CALL sp_registrar_palabra('xabána',     5, 2, 'venir', NULL, @w);
CALL sp_registrar_palabra('xómanana',   5, 2, 'dormir', NULL, @w);
CALL sp_registrar_palabra('xajanána',   5, 2, 'decir', NULL, @w);
CALL sp_registrar_palabra('m-á-bo',     5, 2, '¡ven!', 'Imperativo de "venir".', @w);
CALL sp_registrar_palabra('áka',        5, 5, 'tú', 'También: usted.', @w);
CALL sp_registrar_palabra('tʃá',        5, 5, 'él', 'La misma forma sirve para "ella".', @w);
INSERT INTO Traduccion (contexto_ejemplo, traduccion, id_palabra) VALUES (NULL, 'ella', @w);
CALL sp_registrar_palabra('bɨ́nga',     5, 5, 'nosotros', 'Nosotros inclusivo (incluye a quien escucha).', @w);
CALL sp_registrar_palabra('tɕábe',      5, 3, 'bueno', 'También: tɕabá.', @w);

-- 6. Tikuna (numeración en base cinco)
CALL sp_registrar_palabra('ãgümücü',                 6, 6, 'cuatro', NULL, @w);
CALL sp_registrar_palabra('wüxi mixepüx',            6, 6, 'cinco', 'Se forma como "uno cinco": la numeración es en base cinco.', @w);
CALL sp_registrar_palabra('naixmixwa rü wüxi',       6, 6, 'seis', 'Cinco más uno.', @w);
CALL sp_registrar_palabra('naixmixwa rü taxre',      6, 6, 'siete', 'Cinco más dos.', @w);
CALL sp_registrar_palabra('naixmixwa rü tomaxixpü',  6, 6, 'ocho', 'Cinco más tres.', @w);
CALL sp_registrar_palabra('naixmixwa rü ãgümücü',    6, 6, 'nueve', 'Cinco más cuatro.', @w);
CALL sp_registrar_palabra('guxmixepüx',              6, 6, 'diez', NULL, @w);
CALL sp_registrar_palabra('nai',                     6, 1, 'árbol', 'Nai-chápà-ànè: "árbol-copa-tierra".', @w);
CALL sp_registrar_palabra('pátá',                    6, 1, 'casa', 'Kú-ü-pátá: "tú haces casa".', @w);
CALL sp_registrar_palabra('ànè',                     6, 1, 'tierra', NULL, @w);
CALL sp_registrar_palabra('chápà',                   6, 1, 'copa', 'Copa de un árbol.', @w);
CALL sp_registrar_palabra('duüxügu',                 6, 1, 'lengua tikuna', 'Nombre propio de la lengua.', @w);
CALL sp_registrar_palabra('nuxmax',                  6, 11, 'hola', 'Saludo a una persona desconocida.', @w);
CALL sp_registrar_palabra('nuxmaxē pa corix',        6, 11, 'hola, señor', NULL, @w);
CALL sp_registrar_palabra('nuxmaxē pa chiurax',      6, 11, 'hola, señora', NULL, @w);
CALL sp_registrar_palabra('nuxmaxē pa chomücüx',     6, 11, 'hola, amigo', NULL, @w);
CALL sp_registrar_palabra('ngexta cuxū',             6, 11, '¿a dónde vas?', 'Pregunta a una persona.', @w);
CALL sp_registrar_palabra('ngexta pexī',             6, 11, '¿a dónde van?', 'Pregunta a un grupo.', @w);
CALL sp_registrar_palabra('ngexta ne cuxū',          6, 11, '¿de dónde vienes?', NULL, @w);

-- 8. Emberá: numerales catío y formas reconstruidas del proto-emberá
CALL sp_registrar_palabra('ába',     8, 6, 'uno', 'Catío. En chamí: ''abá.', @w);
CALL sp_registrar_palabra('umé',     8, 6, 'dos', 'Catío. En el emberá del norte: ome.', @w);
CALL sp_registrar_palabra('ũbéa',    8, 6, 'tres', 'Catío. En el emberá del norte: õbea.', @w);
CALL sp_registrar_palabra('kʰimárẽ', 8, 6, 'cuatro', 'Catío. En el emberá del norte: kimárẽ.', @w);
CALL sp_registrar_palabra('wesomá',  8, 6, 'cinco', 'Catío. En el emberá del norte: huesoma.', @w);
CALL sp_registrar_palabra('do',      8, 1, 'río', 'Forma reconstruida del proto-emberá; también "agua".', @w);
CALL sp_registrar_palabra('de',      8, 1, 'casa', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('bakuru',  8, 1, 'árbol', 'Forma reconstruida del proto-emberá; también "palo".', @w);
CALL sp_registrar_palabra('hedeko',  8, 1, 'luna', 'Forma reconstruida del proto-emberá; variante edeko.', @w);
CALL sp_registrar_palabra('tã',      8, 1, 'sal', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('keru',    8, 1, 'hoja', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('βeda',    8, 1, 'pez', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('imama',   8, 1, 'tigre', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('kotutu',  8, 1, 'mono', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('usa',     8, 1, 'perro', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('βeki',    8, 1, 'venado', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('etekere', 8, 1, 'gallina', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('hua',     8, 1, 'mano', 'Forma reconstruida del proto-emberá; también "brazo".', @w);
CALL sp_registrar_palabra('boro',    8, 1, 'cabeza', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('kẽbu',    8, 1, 'nariz', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('dabu',    8, 1, 'ojo', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('kida',    8, 1, 'diente', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('ua',      8, 1, 'sangre', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('kĩrãme',  8, 1, 'lengua', 'El órgano. Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('uẽra',    8, 1, 'mujer', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('kau',     8, 1, 'hija', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('uara',    8, 1, 'hijo', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('tʃetʃa',  8, 1, 'padre', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('ko-',     8, 2, 'comer', 'Raíz verbal reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('do-',     8, 2, 'beber', 'Raíz verbal reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('wã-',     8, 2, 'ir', 'Raíz verbal reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('uru-',    8, 2, 'venir', 'Raíz verbal reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('mɯ̃',      8, 5, 'yo', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('βɯ',      8, 5, 'tú', 'Forma reconstruida del proto-emberá; también "usted".', @w);
CALL sp_registrar_palabra('kai',     8, 5, 'quién', 'Forma reconstruida del proto-emberá.', @w);
CALL sp_registrar_palabra('kãre',    8, 5, 'qué', 'Forma reconstruida del proto-emberá.', @w);

-- 9. Ikʉ
CALL sp_registrar_palabra('niβi',    9, 5, 'nosotros', NULL, @w);
CALL sp_registrar_palabra('miβi',    9, 5, 'ustedes', NULL, @w);
CALL sp_registrar_palabra('ikənaʔ',  9, 5, 'ellos', 'Tercera persona plural.', @w);

-- 10. Sikuani
CALL sp_registrar_palabra('kaenːe',       10, 6, 'uno', NULL, @w);
CALL sp_registrar_palabra('anihanːebehe', 10, 6, 'dos', 'Variante: nawanːebehe.', @w);
CALL sp_registrar_palabra('akweyabi',     10, 6, 'tres', NULL, @w);
CALL sp_registrar_palabra('kwatro',       10, 6, 'cuatro', 'Préstamo del español "cuatro".', @w);
CALL sp_registrar_palabra('kinko',        10, 6, 'cinco', 'Préstamo del español "cinco".', @w);
CALL sp_registrar_palabra('tulíquisì',    10, 1, 'collar de cuentas', NULL, @w);
CALL sp_registrar_palabra('wánali',       10, 1, 'cristal', NULL, @w);
CALL sp_registrar_palabra('culèmayúwa',   10, 1, 'tortuga', 'Una especie de tortuga.', @w);
CALL sp_registrar_palabra('jútabài',      10, 1, 'barranquero', 'Ave también llamada momoto.', @w);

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
