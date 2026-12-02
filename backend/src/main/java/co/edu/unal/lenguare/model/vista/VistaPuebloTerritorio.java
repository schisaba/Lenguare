package co.edu.unal.lenguare.model.vista;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/** Vista vw_pueblos_territorio. */
@Entity
@Immutable
@Table(name = "vw_pueblos_territorio")
@Getter
public class VistaPuebloTerritorio {

    @Id
    @Column(name = "id_pueblo")
    private Integer idPueblo;

    @Column(name = "nombre_pueblo")
    private String nombrePueblo;

    @Column(name = "autodenominacion")
    private String autodenominacion;

    @Column(name = "poblacion_estimada")
    private Integer poblacionEstimada;

    @Column(name = "vitalidad_pueblo")
    private Integer vitalidadPueblo;

    @Column(name = "id_lengua")
    private Integer idLengua;

    @Column(name = "nombre_lengua")
    private String nombreLengua;

    @Column(name = "vitalidad_lengua")
    private Integer vitalidadLengua;

    @Column(name = "nivel_riesgo_lengua")
    private String nivelRiesgoLengua;

    @Column(name = "territorios")
    private String territorios;
}
