package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

@Entity
@Table(name = "Lengua")
@Getter
@Setter
public class Lengua {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_lengua")
    private Integer idLengua;

    @NotBlank
    @Size(max = 100)
    @Column(name = "nombre_lengua", nullable = false, unique = true)
    private String nombreLengua;

    @Size(max = 100)
    @Column(name = "familia_linguistica")
    private String familiaLinguistica;

    @NotNull
    @Min(0)
    @Max(100)
    @Column(name = "estado_vitalidad", nullable = false)
    private Integer estadoVitalidad;
}
