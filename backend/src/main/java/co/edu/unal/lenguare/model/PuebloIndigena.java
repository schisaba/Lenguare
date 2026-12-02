package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

/**
 * Los territorios (Ubicacion) y datos culturales (Curiosidades) no se mapean aquí
 * para que un PUT no borre esos vínculos; se consultan con la vista
 * vw_pueblos_territorio y se crean con procedimientos almacenados.
 */
@Entity
@Table(name = "Pueblo_indigena")
@Getter
@Setter
public class PuebloIndigena {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_pueblo")
    private Integer idPueblo;

    @NotBlank
    @Size(max = 100)
    @Column(name = "nombre_pueblo", nullable = false)
    private String nombrePueblo;

    @Size(max = 100)
    @Column(name = "autodenominacion")
    private String autodenominacion;

    @Min(0)
    @Column(name = "poblacion_estimada")
    private Integer poblacionEstimada;

    @NotNull
    @Min(0)
    @Max(100)
    @Column(name = "estado_vitalidad", nullable = false)
    private Integer estadoVitalidad;

    /** En el JSON basta con enviar {"lengua": {"idLengua": 1}}. */
    @NotNull
    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "id_lengua", nullable = false)
    private Lengua lengua;
}
