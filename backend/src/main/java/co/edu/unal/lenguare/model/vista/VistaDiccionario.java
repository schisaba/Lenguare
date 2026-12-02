package co.edu.unal.lenguare.model.vista;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

/** Vista vw_diccionario: una fila por traducción de cada palabra. */
@Entity
@Immutable
@Table(name = "vw_diccionario")
@Getter
public class VistaDiccionario {

    @Id
    @Column(name = "id_traduccion")
    private Integer idTraduccion;

    @Column(name = "id_palabra")
    private Integer idPalabra;

    @Column(name = "escrito")
    private String escrito;

    @Column(name = "id_lengua")
    private Integer idLengua;

    @Column(name = "nombre_lengua")
    private String nombreLengua;

    @Column(name = "familia_linguistica")
    private String familiaLinguistica;

    @Column(name = "categorias")
    private String categorias;

    @Column(name = "traduccion")
    private String traduccion;

    @Column(name = "contexto_ejemplo")
    private String contextoEjemplo;
}
