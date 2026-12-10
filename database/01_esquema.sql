-- =====================================================================
--  LENGUARE - Base de datos de lenguas indígenas de Colombia
--  01_esquema.sql : creación de la base de datos y de las 14 tablas
--  Motor: MySQL 8.0.31+ (probado para MySQL 8.4 LTS en Docker)
-- =====================================================================
SET NAMES utf8mb4;

DROP DATABASE IF EXISTS lenguare;
CREATE DATABASE lenguare
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_0900_ai_ci;   -- ai_ci: búsquedas sin distinguir tildes ni mayúsculas
USE lenguare;

-- ---------------------------------------------------------------------
-- 1. Tablas principales
-- ---------------------------------------------------------------------
CREATE TABLE Region (
    id_region     INT AUTO_INCREMENT PRIMARY KEY,
    nombre_region VARCHAR(100) NOT NULL,
    departamento  VARCHAR(100) NOT NULL
);

CREATE TABLE Lengua (
    id_lengua           INT AUTO_INCREMENT PRIMARY KEY,
    nombre_lengua       VARCHAR(100) NOT NULL,
    familia_linguistica VARCHAR(100) NULL,
    estado_vitalidad    INT NOT NULL,
    CONSTRAINT uq_lengua_nombre UNIQUE (nombre_lengua),
    CONSTRAINT chk_lengua_vitalidad CHECK (estado_vitalidad BETWEEN 0 AND 100)
);

CREATE TABLE Pueblo_indigena (
    id_pueblo          INT AUTO_INCREMENT PRIMARY KEY,
    nombre_pueblo      VARCHAR(100) NOT NULL,
    autodenominacion   VARCHAR(100) NULL,
    poblacion_estimada INT NULL,
    estado_vitalidad   INT NOT NULL,
    id_lengua          INT NOT NULL,
    CONSTRAINT chk_pueblo_vitalidad CHECK (estado_vitalidad BETWEEN 0 AND 100),
    CONSTRAINT chk_pueblo_poblacion CHECK (poblacion_estimada IS NULL OR poblacion_estimada >= 0),
    CONSTRAINT fk_pueblo_lengua FOREIGN KEY (id_lengua) REFERENCES Lengua(id_lengua)
);

CREATE TABLE Datos_culturales (
    id_dato     INT AUTO_INCREMENT PRIMARY KEY,
    tipo_dato   VARCHAR(100) NOT NULL,
    descripcion VARCHAR(500) NOT NULL
);

CREATE TABLE Palabra (
    id_palabra INT AUTO_INCREMENT PRIMARY KEY,
    escrito    VARCHAR(100) NOT NULL
);

-- Todas las traducciones son al español (decisión de diseño).
CREATE TABLE Traduccion (
    id_traduccion    INT AUTO_INCREMENT PRIMARY KEY,
    contexto_ejemplo VARCHAR(255) NULL,
    traduccion       VARCHAR(255) NOT NULL,
    id_palabra       INT NOT NULL,
    CONSTRAINT fk_traduccion_palabra FOREIGN KEY (id_palabra) REFERENCES Palabra(id_palabra)
);

CREATE TABLE Categoria_gramatical (
    id_categoria     INT AUTO_INCREMENT PRIMARY KEY,
    nombre_categoria VARCHAR(100) NOT NULL,
    abreviatura      VARCHAR(20) NULL
);

-- La contraseña nunca se guarda en texto plano. La cifra la propia base de
-- datos (función fn_hash_clave): SHA-256 aplicado 1000 veces sobre la
-- contraseña unida a una "sal" aleatoria distinta para cada usuario.
--   clave_sal  : 16 bytes aleatorios en hexadecimal (32 caracteres).
--   clave_hash : resultado SHA-256 en hexadecimal (64 caracteres).
-- rol: permisos dentro de la aplicación web (los revisa sp_verificar_permiso).
CREATE TABLE Usuario (
    id_usuario     INT AUTO_INCREMENT PRIMARY KEY,
    nombre         VARCHAR(100) NOT NULL,
    correo         VARCHAR(150) NOT NULL UNIQUE,
    clave_hash     CHAR(64)     NOT NULL,
    clave_sal      CHAR(32)     NOT NULL,
    rol            VARCHAR(20)  NOT NULL DEFAULT 'lector',
    fecha_registro DATE NULL,
    CONSTRAINT chk_usuario_rol CHECK (rol IN ('lector', 'editor', 'admin'))
);

-- ON DELETE CASCADE: al eliminar un usuario se borra también su historial.
CREATE TABLE Historial (
    id_consulta     INT AUTO_INCREMENT PRIMARY KEY,
    fecha_hora      DATETIME NOT NULL,
    termino_buscado VARCHAR(150) NOT NULL,
    id_usuario      INT NOT NULL,
    CONSTRAINT fk_historial_usuario FOREIGN KEY (id_usuario) REFERENCES Usuario(id_usuario)
        ON DELETE CASCADE ON UPDATE CASCADE
);

-- ---------------------------------------------------------------------
-- 2. Tablas intermedias (N:M)
--    ON DELETE CASCADE: si se borra una entidad, sus vínculos se borran solos.
-- ---------------------------------------------------------------------
CREATE TABLE Ubicacion (
    id_region INT NOT NULL,
    id_pueblo INT NOT NULL,
    PRIMARY KEY (id_region, id_pueblo),
    CONSTRAINT fk_ubicacion_region FOREIGN KEY (id_region) REFERENCES Region(id_region)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_ubicacion_pueblo FOREIGN KEY (id_pueblo) REFERENCES Pueblo_indigena(id_pueblo)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Curiosidades (
    id_pueblo INT NOT NULL,
    id_dato   INT NOT NULL,
    PRIMARY KEY (id_pueblo, id_dato),
    CONSTRAINT fk_curiosidades_pueblo FOREIGN KEY (id_pueblo) REFERENCES Pueblo_indigena(id_pueblo)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_curiosidades_dato FOREIGN KEY (id_dato) REFERENCES Datos_culturales(id_dato)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Lengua_Palabra (
    id_lengua  INT NOT NULL,
    id_palabra INT NOT NULL,
    PRIMARY KEY (id_lengua, id_palabra),
    CONSTRAINT fk_lp_lengua FOREIGN KEY (id_lengua) REFERENCES Lengua(id_lengua)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_lp_palabra FOREIGN KEY (id_palabra) REFERENCES Palabra(id_palabra)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Consulta (
    id_palabra  INT NOT NULL,
    id_consulta INT NOT NULL,
    PRIMARY KEY (id_palabra, id_consulta),
    CONSTRAINT fk_consulta_palabra FOREIGN KEY (id_palabra) REFERENCES Palabra(id_palabra)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_consulta_historial FOREIGN KEY (id_consulta) REFERENCES Historial(id_consulta)
        ON DELETE CASCADE ON UPDATE CASCADE
);

CREATE TABLE Palabra_Cate (
    id_palabra   INT NOT NULL,
    id_categoria INT NOT NULL,
    PRIMARY KEY (id_palabra, id_categoria),
    CONSTRAINT fk_pc_palabra FOREIGN KEY (id_palabra) REFERENCES Palabra(id_palabra)
        ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_pc_categoria FOREIGN KEY (id_categoria) REFERENCES Categoria_gramatical(id_categoria)
        ON DELETE CASCADE ON UPDATE CASCADE
);
