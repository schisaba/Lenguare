package co.edu.unal.lenguare.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

/** Traducción al español de una palabra. */
@Entity
@Table(name = "Traduccion")
@Getter
@Setter
public class Traduccion {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_traduccion")
    private Integer idTraduccion;

    @Size(max = 255)
    @Column(name = "contexto_ejemplo")
    private String contextoEjemplo;

    @NotBlank
    @Size(max = 255)
    @Column(name = "traduccion", nullable = false)
    private String traduccion;

    @JsonIgnore
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "id_palabra", nullable = false)
    private Palabra palabra;
}
