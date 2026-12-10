package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/** Tabla Region. Solo lectura: Java no escribe en tablas (ver 02_objetos.sql). */
@Entity
@Immutable
@Table(name = "Region")
@Getter
public class Region {

    @Id
    @Column(name = "id_region")
    private Integer idRegion;

    @Column(name = "nombre_region")
    private String nombreRegion;

    @Column(name = "departamento")
    private String departamento;
}
