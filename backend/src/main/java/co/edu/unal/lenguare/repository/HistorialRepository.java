package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.Historial;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface HistorialRepository extends JpaRepository<Historial, Integer> {

    List<Historial> findByUsuarioIdUsuarioOrderByFechaHoraDesc(Integer idUsuario);

    List<Historial> findAllByOrderByFechaHoraDesc();
}
