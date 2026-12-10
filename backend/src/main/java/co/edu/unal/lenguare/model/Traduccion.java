package co.edu.unal.lenguare.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import jakarta.persistence.*;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/** Tabla Traduccion: significado en español de una palabra (solo lectura). */
@Entity
@Immutable
@Table(name = "Traduccion")
@Getter
public class Traduccion {

    @Id
    @Column(name = "id_traduccion")
    private Integer idTraduccion;

    @Column(name = "contexto_ejemplo")
    private String contextoEjemplo;

    @Column(name = "traduccion")
    private String traduccion;

    @JsonIgnore
    @ManyToOne(fetch = FetchType.LAZY)
    @JoinColumn(name = "id_palabra")
    private Palabra palabra;
}
