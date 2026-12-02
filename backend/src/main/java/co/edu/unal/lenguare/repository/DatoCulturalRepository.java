package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.DatoCultural;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface DatoCulturalRepository extends JpaRepository<DatoCultural, Integer> {

    /** Datos culturales de un pueblo (tabla intermedia Curiosidades). */
    @Query(nativeQuery = true, value = """
            SELECT d.* FROM Datos_culturales d
              JOIN Curiosidades c ON c.id_dato = d.id_dato
             WHERE c.id_pueblo = :idPueblo
             ORDER BY d.tipo_dato
            """)
    List<DatoCultural> findByPueblo(@Param("idPueblo") Integer idPueblo);
}
