package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.vista.VistaDiccionario;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;

public interface VistaDiccionarioRepository extends JpaRepository<VistaDiccionario, Integer> {

    List<VistaDiccionario> findByIdLenguaOrderByEscrito(Integer idLengua);

    List<VistaDiccionario> findAllByOrderByNombreLenguaAscEscritoAsc();

    List<VistaDiccionario> findByIdPalabraOrderByIdTraduccion(Integer idPalabra);

    /** Palabras de otras lenguas que comparten algún significado con la palabra dada. */
    @Query("""
            SELECT v FROM VistaDiccionario v
             WHERE v.idPalabra <> :id
               AND v.traduccion IN (SELECT v2.traduccion FROM VistaDiccionario v2 WHERE v2.idPalabra = :id)
             ORDER BY v.nombreLengua, v.escrito
            """)
    List<VistaDiccionario> findEquivalentes(@Param("id") Integer idPalabra);
}
