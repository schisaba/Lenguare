package co.edu.unal.lenguare.model.vista;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/** Vista vw_estado_lenguas. */
@Entity
@Immutable
@Table(name = "vw_estado_lenguas")
@Getter
public class VistaEstadoLengua {

    @Id
    @Column(name = "id_lengua")
    private Integer idLengua;

    @Column(name = "nombre_lengua")
    private String nombreLengua;

    @Column(name = "familia_linguistica")
    private String familiaLinguistica;

    @Column(name = "estado_vitalidad")
    private Integer estadoVitalidad;

    @Column(name = "nivel_riesgo")
    private String nivelRiesgo;

    @Column(name = "total_palabras")
    private Long totalPalabras;

    @Column(name = "total_pueblos")
    private Long totalPueblos;
}
