package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

@Entity
@Table(name = "Categoria_gramatical")
@Getter
@Setter
public class CategoriaGramatical {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_categoria")
    private Integer idCategoria;

    @NotBlank
    @Size(max = 100)
    @Column(name = "nombre_categoria", nullable = false)
    private String nombreCategoria;

    @Size(max = 20)
    @Column(name = "abreviatura")
    private String abreviatura;
}
