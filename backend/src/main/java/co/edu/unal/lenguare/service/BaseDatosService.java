package co.edu.unal.lenguare.service;

import co.edu.unal.lenguare.dto.Dtos.BusquedaResponse;
import co.edu.unal.lenguare.dto.Dtos.RegistroPalabraRequest;
import co.edu.unal.lenguare.dto.Dtos.RegistroPuebloRequest;
import co.edu.unal.lenguare.model.vista.VistaDiccionario;
import jakarta.persistence.EntityManager;
import jakarta.persistence.ParameterMode;
import jakarta.persistence.PersistenceContext;
import jakarta.persistence.StoredProcedureQuery;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.util.List;

/**
 * Puente entre la API y la lógica que vive en MySQL: procedimientos
 * almacenados y funciones. El backend no reimplementa reglas de negocio.
 * Las transacciones y el ROLLBACK los maneja cada procedimiento.
 */
@Service
public class BaseDatosService {

    @PersistenceContext
    private EntityManager em;

    // ------------------------------------------------------------------
    // Procedimientos almacenados
    // ------------------------------------------------------------------

    /** CALL sp_registrar_palabra(...) -> id de la nueva palabra. */
    @Transactional
    public Integer registrarPalabra(RegistroPalabraRequest r) {
        StoredProcedureQuery q = em.createStoredProcedureQuery("sp_registrar_palabra");
        q.registerStoredProcedureParameter(1, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(2, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(3, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(4, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(5, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(6, Integer.class, ParameterMode.OUT);
        q.setParameter(1, r.escrito());
        q.setParameter(2, r.idLengua());
        q.setParameter(3, r.idCategoria());
        q.setParameter(4, r.traduccion());
        q.setParameter(5, vacioSiNulo(r.contextoEjemplo())); // el SP convierte '' en NULL
        q.execute();
        return entero(q.getOutputParameterValue(6));
    }

    /** CALL sp_registrar_pueblo(...) -> id del nuevo pueblo. */
    @Transactional
    public Integer registrarPueblo(RegistroPuebloRequest r) {
        StoredProcedureQuery q = em.createStoredProcedureQuery("sp_registrar_pueblo");
        q.registerStoredProcedureParameter(1, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(2, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(3, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(4, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(5, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(6, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(7, Integer.class, ParameterMode.OUT);
        q.setParameter(1, r.nombrePueblo());
        q.setParameter(2, vacioSiNulo(r.autodenominacion()));
        q.setParameter(3, r.poblacionEstimada());
        q.setParameter(4, r.estadoVitalidad());
        q.setParameter(5, r.idLengua());
        q.setParameter(6, r.idRegion());
        q.execute();
        return entero(q.getOutputParameterValue(7));
    }

    /** CALL sp_asociar_dato_cultural(...) -> id del nuevo dato cultural. */
    @Transactional
    public Integer asociarDatoCultural(Integer idPueblo, String tipo, String descripcion) {
        StoredProcedureQuery q = em.createStoredProcedureQuery("sp_asociar_dato_cultural");
        q.registerStoredProcedureParameter(1, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(2, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(3, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(4, Integer.class, ParameterMode.OUT);
        q.setParameter(1, tipo);
        q.setParameter(2, descripcion);
        q.setParameter(3, idPueblo);
        q.execute();
        return entero(q.getOutputParameterValue(4));
    }

    /** CALL sp_registrar_busqueda(...) y devuelve las palabras encontradas. */
    @Transactional
    public BusquedaResponse registrarBusqueda(Integer idUsuario, String termino) {
        StoredProcedureQuery q = em.createStoredProcedureQuery("sp_registrar_busqueda");
        q.registerStoredProcedureParameter(1, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(2, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(3, Integer.class, ParameterMode.OUT);
        q.registerStoredProcedureParameter(4, Integer.class, ParameterMode.OUT);
        q.setParameter(1, idUsuario);
        q.setParameter(2, termino);
        q.execute();
        Integer idConsulta = entero(q.getOutputParameterValue(3));
        Integer coincidencias = entero(q.getOutputParameterValue(4));

        @SuppressWarnings("unchecked")
        List<VistaDiccionario> resultados = em.createNativeQuery("""
                        SELECT v.* FROM vw_diccionario v
                          JOIN Consulta c ON c.id_palabra = v.id_palabra
                         WHERE c.id_consulta = ?1
                         ORDER BY v.nombre_lengua, v.escrito
                        """, VistaDiccionario.class)
                .setParameter(1, idConsulta)
                .getResultList();

        return new BusquedaResponse(idConsulta, coincidencias, resultados);
    }

    /** CALL sp_eliminar_palabra(id). */
    @Transactional
    public void eliminarPalabra(Integer idPalabra) {
        StoredProcedureQuery q = em.createStoredProcedureQuery("sp_eliminar_palabra");
        q.registerStoredProcedureParameter(1, Integer.class, ParameterMode.IN);
        q.setParameter(1, idPalabra);
        q.execute();
    }

    /**
     * CALL sp_buscar_palabra(termino): búsqueda parcial sin registrar historial.
     * No se marca readOnly: Connector/J rechaza cualquier CALL en conexiones de
     * solo lectura porque no puede saber si el procedimiento modifica datos.
     */
    @Transactional
    @SuppressWarnings("unchecked")
    public List<VistaDiccionario> buscarPalabra(String termino) {
        StoredProcedureQuery q = em.createStoredProcedureQuery("sp_buscar_palabra", VistaDiccionario.class);
        q.registerStoredProcedureParameter(1, String.class, ParameterMode.IN);
        q.setParameter(1, termino);
        return q.getResultList();
    }

    /**
     * CALL sp_traducir(texto, idLengua, direccion). direccion 'ind' busca la
     * forma escrita indígena; 'es' busca el significado en español.
     * idLengua null = todas las lenguas.
     */
    @Transactional
    @SuppressWarnings("unchecked")
    public List<VistaDiccionario> traducir(String texto, Integer idLengua, String direccion) {
        StoredProcedureQuery q = em.createStoredProcedureQuery("sp_traducir", VistaDiccionario.class);
        q.registerStoredProcedureParameter(1, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(2, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(3, String.class, ParameterMode.IN);
        q.setParameter(1, texto);
        q.setParameter(2, idLengua);
        q.setParameter(3, direccion);
        return q.getResultList();
    }

    // ------------------------------------------------------------------
    // Funciones
    // ------------------------------------------------------------------

    @Transactional(readOnly = true)
    public String nivelRiesgo(Integer vitalidad) {
        Object r = em.createNativeQuery("SELECT fn_nivel_riesgo(?1)")
                .setParameter(1, vitalidad)
                .getSingleResult();
        return r == null ? null : r.toString();
    }

    @Transactional(readOnly = true)
    public Integer totalPalabrasLengua(Integer idLengua) {
        Object r = em.createNativeQuery("SELECT fn_total_palabras_lengua(?1)")
                .setParameter(1, idLengua)
                .getSingleResult();
        return entero(r);
    }

    @Transactional(readOnly = true)
    public BigDecimal tasaExitoUsuario(Integer idUsuario) {
        Object r = em.createNativeQuery("SELECT fn_tasa_exito_usuario(?1)")
                .setParameter(1, idUsuario)
                .getSingleResult();
        return r == null ? BigDecimal.ZERO : new BigDecimal(r.toString());
    }

    // ------------------------------------------------------------------

    private static Integer entero(Object valor) {
        return valor == null ? null : ((Number) valor).intValue();
    }

    private static String vacioSiNulo(String s) {
        return s == null ? "" : s;
    }
}
