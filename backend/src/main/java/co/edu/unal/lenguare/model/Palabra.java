package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

import java.util.LinkedHashSet;
import java.util.Set;

/**
 * Tabla Palabra con sus traducciones (relación 1:N). Solo lectura: se crea,
 * corrige y elimina con sp_registrar_palabra, sp_actualizar_palabra y
 * sp_eliminar_palabra. Su lengua y categoría se leen con vw_diccionario.
 */
@Entity
@Immutable
@Table(name = "Palabra")
@Getter
public class Palabra {

    @Id
    @Column(name = "id_palabra")
    private Integer idPalabra;

    @Column(name = "escrito")
    private String escrito;

    @OneToMany(mappedBy = "palabra", fetch = FetchType.EAGER)
    private Set<Traduccion> traducciones = new LinkedHashSet<>();
}
