package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.Palabra;
import org.springframework.data.jpa.repository.JpaRepository;

public interface PalabraRepository extends JpaRepository<Palabra, Integer> {
}