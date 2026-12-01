CREATE DATABASE IF NOT EXISTS lenguare;
USE lenguare;

CREATE TABLE Region (
    id_region INT AUTO_INCREMENT PRIMARY KEY,
    nombre_region VARCHAR(100) NOT NULL,
    departamento VARCHAR(100) NOT NULL
);

CREATE TABLE Lengua (
    id_lengua INT AUTO_INCREMENT PRIMARY KEY,
    nombre_lengua VARCHAR(100) NOT NULL,
    familia_linguistica VARCHAR(100) NULL,
    estado_vitalidad INT NOT NULL,
    CONSTRAINT chk_lengua_vitalidad CHECK (estado_vitalidad BETWEEN 0 AND 100)
);

CREATE TABLE Pueblo_indigena (
    id_pueblo INT AUTO_INCREMENT PRIMARY KEY,
    nombre_pueblo VARCHAR(100) NOT NULL,
    autodenominacion VARCHAR(100) NULL,
    poblacion_estimada INT NULL,
    estado_vitalidad INT NOT NULL,
    id_lengua INT NOT NULL,
    CONSTRAINT chk_pueblo_vitalidad CHECK (estado_vitalidad BETWEEN 0 AND 100),
    CONSTRAINT fk_pueblo_lengua FOREIGN KEY (id_lengua) REFERENCES Lengua(id_lengua)
);

CREATE TABLE Datos_culturales (
    id_dato INT AUTO_INCREMENT PRIMARY KEY,
    tipo_dato VARCHAR(100) NOT NULL,
    descripcion VARCHAR(500) NOT NULL
);

CREATE TABLE Palabra (
    id_palabra INT AUTO_INCREMENT PRIMARY KEY,
    escrito VARCHAR(100) NOT NULL
);

CREATE TABLE Traduccion (
    id_traduccion INT AUTO_INCREMENT PRIMARY KEY,
    contexto_ejemplo VARCHAR(255) NULL,
    traduccion VARCHAR(255) NOT NULL,
    id_palabra INT NOT NULL,
    CONSTRAINT fk_traduccion_palabra FOREIGN KEY (id_palabra) REFERENCES Palabra(id_palabra)
);

CREATE TABLE Categoria_gramatical (
    id_categoria INT AUTO_INCREMENT PRIMARY KEY,
    nombre_categoria VARCHAR(100) NOT NULL,
    abreviatura VARCHAR(20) NULL
);

CREATE TABLE Usuario (
    id_usuario INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    correo VARCHAR(150) NOT NULL UNIQUE,
    fecha_registro DATE NULL
);

CREATE TABLE Historial (
    id_consulta INT AUTO_INCREMENT PRIMARY KEY,
    fecha_hora DATETIME NOT NULL,
    termino_buscado VARCHAR(150) NOT NULL,
    id_usuario INT NOT NULL,
    CONSTRAINT fk_historial_usuario FOREIGN KEY (id_usuario) REFERENCES Usuario(id_usuario)
);


CREATE TABLE Ubicacion (
    id_region INT NOT NULL,
    id_pueblo INT NOT NULL,
    PRIMARY KEY (id_region, id_pueblo),
    CONSTRAINT fk_ubicacion_region FOREIGN KEY (id_region) REFERENCES Region(id_region),
    CONSTRAINT fk_ubicacion_pueblo FOREIGN KEY (id_pueblo) REFERENCES Pueblo_indigena(id_pueblo)
);

CREATE TABLE Curiosidades (
    id_pueblo INT NOT NULL,
    id_dato INT NOT NULL,
    PRIMARY KEY (id_pueblo, id_dato),
    CONSTRAINT fk_curiosidades_pueblo FOREIGN KEY (id_pueblo) REFERENCES Pueblo_indigena(id_pueblo),
    CONSTRAINT fk_curiosidades_dato FOREIGN KEY (id_dato) REFERENCES Datos_culturales(id_dato)
);

CREATE TABLE Lengua_Palabra (
    id_lengua INT NOT NULL,
    id_palabra INT NOT NULL,
    PRIMARY KEY (id_lengua, id_palabra),
    CONSTRAINT fk_lp_lengua FOREIGN KEY (id_lengua) REFERENCES Lengua(id_lengua),
    CONSTRAINT fk_lp_palabra FOREIGN KEY (id_palabra) REFERENCES Palabra(id_palabra)
);

CREATE TABLE Consulta (
    id_palabra INT NOT NULL,
    id_consulta INT NOT NULL,
    PRIMARY KEY (id_palabra, id_consulta),
    CONSTRAINT fk_consulta_palabra FOREIGN KEY (id_palabra) REFERENCES Palabra(id_palabra),
    CONSTRAINT fk_consulta_historial FOREIGN KEY (id_consulta) REFERENCES Historial(id_consulta)
);

CREATE TABLE Palabra_Cate (
    id_palabra INT NOT NULL,
    id_categoria INT NOT NULL,
    PRIMARY KEY (id_palabra, id_categoria),
    CONSTRAINT fk_pc_palabra FOREIGN KEY (id_palabra) REFERENCES Palabra(id_palabra),
    CONSTRAINT fk_pc_categoria FOREIGN KEY (id_categoria) REFERENCES Categoria_gramatical(id_categoria)
);
