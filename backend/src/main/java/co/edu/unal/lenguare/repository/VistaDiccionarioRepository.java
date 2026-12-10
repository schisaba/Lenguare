package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.vista.VistaDiccionario;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

/** Lee la vista vw_diccionario. */
public interface VistaDiccionarioRepository extends JpaRepository<VistaDiccionario, Integer> {

    List<VistaDiccionario> findByIdLenguaOrderByEscrito(Integer idLengua);

    List<VistaDiccionario> findAllByOrderByNombreLenguaAscEscritoAsc();

    List<VistaDiccionario> findByIdPalabraOrderByIdTraduccion(Integer idPalabra);
}
