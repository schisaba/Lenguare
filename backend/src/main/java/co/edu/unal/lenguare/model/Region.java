package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

@Entity
@Table(name = "Region")
@Getter
@Setter
public class Region {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_region")
    private Integer idRegion;

    @NotBlank
    @Size(max = 100)
    @Column(name = "nombre_region", nullable = false)
    private String nombreRegion;

    @NotBlank
    @Size(max = 100)
    @Column(name = "departamento", nullable = false)
    private String departamento;
}
