package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.Traduccion;
import org.springframework.data.jpa.repository.JpaRepository;

public interface TraduccionRepository extends JpaRepository<Traduccion, Integer> {
}