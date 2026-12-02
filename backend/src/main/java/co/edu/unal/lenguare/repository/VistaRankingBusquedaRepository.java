package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.vista.VistaRankingBusqueda;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface VistaRankingBusquedaRepository extends JpaRepository<VistaRankingBusqueda, Integer> {

    List<VistaRankingBusqueda> findAllByOrderByTotalConsultasDesc();
}
