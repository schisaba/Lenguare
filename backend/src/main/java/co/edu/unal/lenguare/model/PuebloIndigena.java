package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/**
 * Tabla Pueblo_indigena con su lengua (relación N:1). Solo lectura: se crea
 * con sp_registrar_pueblo. Territorios y datos culturales se leen con la
 * vista vw_pueblos_territorio y la tabla intermedia Curiosidades.
 */
@Entity
@Immutable
@Table(name = "Pueblo_indigena")
@Getter
public class PuebloIndigena {

    @Id
    @Column(name = "id_pueblo")
    private Integer idPueblo;

    @Column(name = "nombre_pueblo")
    private String nombrePueblo;

    @Column(name = "autodenominacion")
    private String autodenominacion;

    @Column(name = "poblacion_estimada")
    private Integer poblacionEstimada;

    @Column(name = "estado_vitalidad")
    private Integer estadoVitalidad;

    @ManyToOne(fetch = FetchType.EAGER)
    @JoinColumn(name = "id_lengua")
    private Lengua lengua;
}
