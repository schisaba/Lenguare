package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

@Entity
@Table(name = "Datos_culturales")
@Getter
@Setter
public class DatoCultural {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_dato")
    private Integer idDato;

    @NotBlank
    @Size(max = 100)
    @Column(name = "tipo_dato", nullable = false)
    private String tipoDato;

    @NotBlank
    @Size(max = 500)
    @Column(name = "descripcion", nullable = false)
    private String descripcion;
}
