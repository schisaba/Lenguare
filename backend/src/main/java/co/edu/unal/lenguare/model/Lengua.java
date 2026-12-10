package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/** Tabla Lengua (solo lectura; se crean con sp_registrar_lengua). */
@Entity
@Immutable
@Table(name = "Lengua")
@Getter
public class Lengua {

    @Id
    @Column(name = "id_lengua")
    private Integer idLengua;

    @Column(name = "nombre_lengua")
    private String nombreLengua;

    @Column(name = "familia_linguistica")
    private String familiaLinguistica;

    @Column(name = "estado_vitalidad")
    private Integer estadoVitalidad;
}
