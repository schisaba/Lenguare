package co.edu.unal.lenguare.model;

import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

import java.util.LinkedHashSet;
import java.util.Set;

/**
 * Lengua y categoría de la palabra viven en tablas intermedias que llena
 * sp_registrar_palabra; para leerlas completas se usa la vista vw_diccionario.
 */
@Entity
@Table(name = "Palabra")
@Getter
@Setter
public class Palabra {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_palabra")
    private Integer idPalabra;

    @NotBlank
    @Size(max = 100)
    @Column(name = "escrito", nullable = false)
    private String escrito;

    @JsonProperty(access = JsonProperty.Access.READ_ONLY)
    @OneToMany(mappedBy = "palabra", fetch = FetchType.EAGER)
    private Set<Traduccion> traducciones = new LinkedHashSet<>();
}
