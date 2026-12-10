package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/** Tabla Datos_culturales (solo lectura; se crean con sp_asociar_dato_cultural). */
@Entity
@Immutable
@Table(name = "Datos_culturales")
@Getter
public class DatoCultural {

    @Id
    @Column(name = "id_dato")
    private Integer idDato;

    @Column(name = "tipo_dato")
    private String tipoDato;

    @Column(name = "descripcion")
    private String descripcion;
}
