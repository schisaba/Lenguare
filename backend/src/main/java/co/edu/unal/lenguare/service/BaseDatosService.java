package co.edu.unal.lenguare.service;

import co.edu.unal.lenguare.dto.Dtos.*;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.model.vista.VistaDiccionario;
import jakarta.persistence.EntityManager;
import jakarta.persistence.ParameterMode;
import jakarta.persistence.PersistenceContext;
import jakarta.persistence.StoredProcedureQuery;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.sql.Timestamp;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * Puente entre la API y la lógica que vive en MySQL. Cada método hace un
 * CALL a un procedimiento almacenado (o un SELECT a una función) y
 * convierte el resultado a objetos Java. Aquí NO hay reglas de negocio:
 * validaciones, permisos, cifrado de contraseñas, transacciones y el
 * algoritmo del traductor están en database/02_objetos.sql.
 *
 * El parámetro "actor" es el id del usuario con sesión iniciada (null si
 * es anónimo); la base decide si puede hacer la acción.
 *
 * Los métodos no se marcan readOnly: Connector/J rechaza cualquier CALL en
 * conexiones de solo lectura porque no sabe si el procedimiento escribe.
 */
@Service
public class BaseDatosService {

    @PersistenceContext
    private EntityManager em;

    // ------------------------------------------------------------------
    // Seguridad: cuentas e inicio de sesión
    // ------------------------------------------------------------------

    /** sp_registrar_usuario: crea la cuenta y cifra la contraseña en MySQL. Devuelve el id. */
    @Transactional
    public Integer registrarUsuario(Integer actor, String nombre, String correo, String clave, String rol) {
        return llamar("sp_registrar_usuario")
                .entero(actor).texto(nombre).texto(correo).texto(clave).texto(rol)
                .ejecutarConSalida();
    }

    /** sp_iniciar_sesion: compara la contraseña en MySQL. Devuelve el id o lanza 45401. */
    @Transactional
    public Integer iniciarSesion(String correo, String clave) {
        return llamar("sp_iniciar_sesion").texto(correo).texto(clave).ejecutarConSalida();
    }

    /** sp_listar_usuarios: solo administradores. */
    @Transactional
    @SuppressWarnings("unchecked")
    public List<Usuario> listarUsuarios(Integer actor) {
        return llamar("sp_listar_usuarios", Usuario.class).entero(actor).filas();
    }

    /** sp_actualizar_usuario: solo administradores. */
    @Transactional
    public void actualizarUsuario(Integer actor, Integer idUsuario, UsuarioRequest r) {
        llamar("sp_actualizar_usuario")
                .entero(actor).entero(idUsuario).texto(r.nombre()).texto(r.correo()).texto(r.rol()).texto(r.clave())
                .ejecutar();
    }

    /** sp_eliminar_usuario: solo administradores. */
    @Transactional
    public void eliminarUsuario(Integer actor, Integer idUsuario) {
        llamar("sp_eliminar_usuario").entero(actor).entero(idUsuario).ejecutar();
    }

    // ------------------------------------------------------------------
    // Contenido: palabras, traducciones, lenguas y pueblos
    // ------------------------------------------------------------------

    /** sp_registrar_palabra: Palabra + Lengua_Palabra + Palabra_Cate + Traduccion en una transacción. */
    @Transactional
    public Integer registrarPalabra(Integer actor, RegistroPalabraRequest r) {
        return llamar("sp_registrar_palabra")
                .entero(actor).texto(r.escrito()).entero(r.idLengua()).entero(r.idCategoria())
                .texto(r.traduccion()).texto(r.contextoEjemplo())
                .ejecutarConSalida();
    }

    /** sp_actualizar_palabra. */
    @Transactional
    public void actualizarPalabra(Integer actor, Integer idPalabra, String escrito) {
        llamar("sp_actualizar_palabra").entero(actor).entero(idPalabra).texto(escrito).ejecutar();
    }

    /** sp_agregar_traduccion. Devuelve el id de la traducción. */
    @Transactional
    public Integer agregarTraduccion(Integer actor, Integer idPalabra, TraduccionRequest r) {
        return llamar("sp_agregar_traduccion")
                .entero(actor).entero(idPalabra).texto(r.traduccion()).texto(r.contextoEjemplo())
                .ejecutarConSalida();
    }

    /** sp_eliminar_palabra: solo administradores. */
    @Transactional
    public void eliminarPalabra(Integer actor, Integer idPalabra) {
        llamar("sp_eliminar_palabra").entero(actor).entero(idPalabra).ejecutar();
    }

    /** sp_registrar_lengua. Devuelve el id de la lengua. */
    @Transactional
    public Integer registrarLengua(Integer actor, LenguaRequest r) {
        return llamar("sp_registrar_lengua")
                .entero(actor).texto(r.nombreLengua()).texto(r.familiaLinguistica()).entero(r.estadoVitalidad())
                .ejecutarConSalida();
    }

    /** sp_registrar_pueblo: Pueblo_indigena + Ubicacion en una transacción. */
    @Transactional
    public Integer registrarPueblo(Integer actor, RegistroPuebloRequest r) {
        return llamar("sp_registrar_pueblo")
                .entero(actor).texto(r.nombrePueblo()).texto(r.autodenominacion()).entero(r.poblacionEstimada())
                .entero(r.estadoVitalidad()).entero(r.idLengua()).entero(r.idRegion())
                .ejecutarConSalida();
    }

    /** sp_asociar_dato_cultural: Datos_culturales + Curiosidades en una transacción. */
    @Transactional
    public Integer asociarDatoCultural(Integer actor, Integer idPueblo, DatoCulturalRequest r) {
        return llamar("sp_asociar_dato_cultural")
                .entero(actor).texto(r.tipoDato()).texto(r.descripcion()).entero(idPueblo)
                .ejecutarConSalida();
    }

    // ------------------------------------------------------------------
    // Consultas: búsqueda, traductor e historial
    // ------------------------------------------------------------------

    /** sp_buscar_palabra: búsqueda parcial, exactas primero. */
    @Transactional
    @SuppressWarnings("unchecked")
    public List<VistaDiccionario> buscarPalabra(String termino) {
        return llamar("sp_buscar_palabra", VistaDiccionario.class).texto(termino).filas();
    }

    /** sp_equivalentes_palabra: la misma idea en otras lenguas. */
    @Transactional
    @SuppressWarnings("unchecked")
    public List<VistaDiccionario> equivalentes(Integer idPalabra) {
        return llamar("sp_equivalentes_palabra", VistaDiccionario.class).entero(idPalabra).filas();
    }

    /**
     * sp_traducir: el algoritmo completo está en MySQL. Aquí solo se agrupan
     * las filas que devuelve (una por opción) en segmentos del texto.
     */
    @Transactional
    @SuppressWarnings("unchecked")
    public TraduccionResponse traducir(String texto, Integer idLengua, String direccion) {
        List<Object[]> filas = llamar("sp_traducir").texto(texto).entero(idLengua).texto(direccion).filas();

        Map<Integer, Segmento> segmentos = new LinkedHashMap<>();
        for (Object[] f : filas) {
            Integer numero = entero(f[0]);
            Segmento s = segmentos.computeIfAbsent(numero,
                    n -> new Segmento((String) f[1], new ArrayList<>(), entero(f[2]) == 1));
            if (f[3] != null) {
                s.opciones().add(new OpcionTraduccion(entero(f[3]), entero(f[4]), (String) f[5], entero(f[6]),
                        (String) f[7], (String) f[8], (String) f[9], (String) f[10], (String) f[11]));
            }
        }
        String dir = "ind".equals(direccion) ? "ind" : "es";
        return new TraduccionResponse(texto, dir, idLengua, new ArrayList<>(segmentos.values()));
    }

    /**
     * sp_registrar_busqueda: guarda la búsqueda en Historial; el trigger
     * trg_historial_ai llena Consulta con las palabras encontradas.
     */
    @Transactional
    @SuppressWarnings("unchecked")
    public BusquedaResponse registrarBusqueda(Integer actor, String termino) {
        StoredProcedureQuery q = em.createStoredProcedureQuery("sp_registrar_busqueda");
        q.registerStoredProcedureParameter(1, Integer.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(2, String.class, ParameterMode.IN);
        q.registerStoredProcedureParameter(3, Integer.class, ParameterMode.OUT);
        q.registerStoredProcedureParameter(4, Integer.class, ParameterMode.OUT);
        q.setParameter(1, actor);
        q.setParameter(2, termino);
        q.execute();
        Integer idConsulta = entero(q.getOutputParameterValue(3));
        Integer coincidencias = entero(q.getOutputParameterValue(4));

        List<VistaDiccionario> resultados = llamar("sp_resultados_busqueda", VistaDiccionario.class)
                .entero(actor).entero(idConsulta).filas();
        return new BusquedaResponse(idConsulta, coincidencias, resultados);
    }

    /** sp_historial_usuario: agrupa las filas (una por palabra) en búsquedas. */
    @Transactional
    @SuppressWarnings("unchecked")
    public List<HistorialItem> historialUsuario(Integer actor) {
        List<Object[]> filas = llamar("sp_historial_usuario").entero(actor).filas();
        Map<Integer, HistorialItem> items = new LinkedHashMap<>();
        for (Object[] f : filas) {
            HistorialItem h = items.computeIfAbsent(entero(f[0]),
                    id -> new HistorialItem(id, fechaHora(f[1]), (String) f[2], new ArrayList<>()));
            if (f[3] != null) {
                h.palabrasEncontradas().add(new PalabraEncontrada(entero(f[3]), (String) f[4]));
            }
        }
        return new ArrayList<>(items.values());
    }

    /** sp_resumen_usuario: datos de la vista vw_resumen_usuarios. */
    @Transactional
    @SuppressWarnings("unchecked")
    public ResumenCuenta resumenUsuario(Integer actor) {
        List<Object[]> filas = llamar("sp_resumen_usuario").entero(actor).filas();
        Object[] f = filas.get(0);
        UsuarioSesion u = new UsuarioSesion(entero(f[0]), (String) f[1], (String) f[2], (String) f[3], fecha(f[4]));
        return new ResumenCuenta(u, largo(f[5]), largo(f[6]), largo(f[7]), new BigDecimal(f[8].toString()));
    }

    /** sp_listar_busquedas: todas las búsquedas (solo administradores). */
    @Transactional
    @SuppressWarnings("unchecked")
    public List<BusquedaAdmin> listarBusquedas(Integer actor) {
        List<Object[]> filas = llamar("sp_listar_busquedas").entero(actor).filas();
        return filas.stream()
                .map(f -> new BusquedaAdmin(entero(f[0]), fechaHora(f[1]), (String) f[2], entero(f[3]),
                        (String) f[4], entero(f[5])))
                .toList();
    }

    // ------------------------------------------------------------------
    // Funciones
    // ------------------------------------------------------------------

    @Transactional(readOnly = true)
    public String nivelRiesgo(Integer vitalidad) {
        Object r = em.createNativeQuery("SELECT fn_nivel_riesgo(?1)").setParameter(1, vitalidad).getSingleResult();
        return r == null ? null : r.toString();
    }

    @Transactional(readOnly = true)
    public Integer totalPalabrasLengua(Integer idLengua) {
        return entero(em.createNativeQuery("SELECT fn_total_palabras_lengua(?1)")
                .setParameter(1, idLengua).getSingleResult());
    }

    // ------------------------------------------------------------------
    // Utilidades para armar un CALL
    // ------------------------------------------------------------------

    private Llamada llamar(String procedimiento) {
        return new Llamada(em.createStoredProcedureQuery(procedimiento));
    }

    private Llamada llamar(String procedimiento, Class<?> resultado) {
        return new Llamada(em.createStoredProcedureQuery(procedimiento, resultado));
    }

    /** Agrega los parámetros IN en orden; ejecutarConSalida() agrega un OUT entero al final. */
    private static final class Llamada {
        private final StoredProcedureQuery q;
        private int posicion = 0;

        Llamada(StoredProcedureQuery q) {
            this.q = q;
        }

        Llamada entero(Integer valor) {
            return entrada(Integer.class, valor);
        }

        Llamada texto(String valor) {
            return entrada(String.class, valor);
        }

        private <T> Llamada entrada(Class<T> tipo, T valor) {
            posicion++;
            q.registerStoredProcedureParameter(posicion, tipo, ParameterMode.IN);
            q.setParameter(posicion, valor);
            return this;
        }

        void ejecutar() {
            q.execute();
        }

        Integer ejecutarConSalida() {
            posicion++;
            q.registerStoredProcedureParameter(posicion, Integer.class, ParameterMode.OUT);
            q.execute();
            return BaseDatosService.entero(q.getOutputParameterValue(posicion));
        }

        @SuppressWarnings("rawtypes")
        List filas() {
            return q.getResultList();
        }
    }

    private static Integer entero(Object valor) {
        if (valor instanceof Boolean b) {
            return b ? 1 : 0;
        }
        return valor == null ? null : ((Number) valor).intValue();
    }

    private static long largo(Object valor) {
        return valor == null ? 0 : ((Number) valor).longValue();
    }

    private static LocalDateTime fechaHora(Object valor) {
        if (valor instanceof Timestamp t) {
            return t.toLocalDateTime();
        }
        return (LocalDateTime) valor;
    }

    private static LocalDate fecha(Object valor) {
        if (valor instanceof java.sql.Date d) {
            return d.toLocalDate();
        }
        return (LocalDate) valor;
    }
}
