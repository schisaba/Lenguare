package co.edu.unal.lenguare.model.vista;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

import java.time.LocalDateTime;

/** Vista vw_ranking_busquedas. */
@Entity
@Immutable
@Table(name = "vw_ranking_busquedas")
@Getter
public class VistaRankingBusqueda {

    @Id
    @Column(name = "id_palabra")
    private Integer idPalabra;

    @Column(name = "escrito")
    private String escrito;

    @Column(name = "lenguas")
    private String lenguas;

    @Column(name = "total_consultas")
    private Long totalConsultas;

    @Column(name = "usuarios_distintos")
    private Long usuariosDistintos;

    @Column(name = "ultima_consulta")
    private LocalDateTime ultimaConsulta;
}
