package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import org.hibernate.annotations.Immutable;

import java.time.LocalDateTime;
import java.util.LinkedHashSet;
import java.util.Set;

/**
 * Solo lectura desde la API: las búsquedas se registran con
 * sp_registrar_busqueda y el trigger trg_historial_ai llena la tabla Consulta.
 */
@Entity
@Immutable
@Table(name = "Historial")
@Getter
@Setter
public class Historial {

    @Id
    @Column(name = "id_consulta")
    private Integer idConsulta;

    @Column(name = "fecha_hora", nullable = false)
    private LocalDateTime fechaHora;

    @Column(name = "termino_buscado", nullable = false)
    private String terminoBuscado;

    @ManyToOne(fetch = FetchType.EAGER, optional = false)
    @JoinColumn(name = "id_usuario", nullable = false)
    private Usuario usuario;

    /** Palabras encontradas en esta búsqueda (tabla intermedia Consulta). */
    @ManyToMany(fetch = FetchType.EAGER)
    @JoinTable(name = "Consulta",
            joinColumns = @JoinColumn(name = "id_consulta"),
            inverseJoinColumns = @JoinColumn(name = "id_palabra"))
    private Set<Palabra> palabrasEncontradas = new LinkedHashSet<>();
}
