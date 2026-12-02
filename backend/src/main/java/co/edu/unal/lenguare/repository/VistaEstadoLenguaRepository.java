package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.vista.VistaEstadoLengua;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface VistaEstadoLenguaRepository extends JpaRepository<VistaEstadoLengua, Integer> {

    List<VistaEstadoLengua> findAllByOrderByEstadoVitalidadAsc();

    List<VistaEstadoLengua> findByEstadoVitalidadLessThanOrderByEstadoVitalidadAsc(Integer limite);
}
