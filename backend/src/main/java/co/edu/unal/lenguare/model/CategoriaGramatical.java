package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/** Tabla Categoria_gramatical (solo lectura). */
@Entity
@Immutable
@Table(name = "Categoria_gramatical")
@Getter
public class CategoriaGramatical {

    @Id
    @Column(name = "id_categoria")
    private Integer idCategoria;

    @Column(name = "nombre_categoria")
    private String nombreCategoria;

    @Column(name = "abreviatura")
    private String abreviatura;
}
