package co.edu.unal.lenguare.dto;

import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.model.vista.VistaDiccionario;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;

/**
 * Objetos de entrada y salida de la API. No llevan validaciones: los datos
 * los valida la base de datos (procedimientos y triggers).
 */
public final class Dtos {

    private Dtos() {
    }

    // ------------------------------------------------------------------
    // Entradas
    // ------------------------------------------------------------------

    /** Entrada de sp_registrar_palabra. */
    public record RegistroPalabraRequest(String escrito, Integer idLengua, Integer idCategoria,
                                         String traduccion, String contextoEjemplo) {
    }

    /** Entrada de sp_actualizar_palabra. */
    public record PalabraRequest(String escrito) {
    }

    /** Entrada de sp_agregar_traduccion. */
    public record TraduccionRequest(String traduccion, String contextoEjemplo) {
    }

    /** Entrada de sp_registrar_lengua. */
    public record LenguaRequest(String nombreLengua, String familiaLinguistica, Integer estadoVitalidad) {
    }

    /** Entrada de sp_registrar_pueblo. */
    public record RegistroPuebloRequest(String nombrePueblo, String autodenominacion, Integer poblacionEstimada,
                                        Integer estadoVitalidad, Integer idLengua, Integer idRegion) {
    }

    /** Entrada de sp_asociar_dato_cultural. */
    public record DatoCulturalRequest(String tipoDato, String descripcion) {
    }

    /** Entrada de sp_registrar_busqueda (el usuario sale de la sesión). */
    public record BusquedaRequest(String termino) {
    }

    /** Registro público de una cuenta (sp_registrar_usuario con rol lector). */
    public record RegistroUsuarioRequest(String nombre, String correo, String clave) {
    }

    /** Creación o cambio de una cuenta por el administrador. */
    public record UsuarioRequest(String nombre, String correo, String clave, String rol) {
    }

    public record LoginRequest(String correo, String clave) {
    }

    // ------------------------------------------------------------------
    // Salidas
    // ------------------------------------------------------------------

    /** Datos públicos del usuario con sesión iniciada (sin la contraseña). */
    public record UsuarioSesion(Integer idUsuario, String nombre, String correo, String rol,
                                LocalDate fechaRegistro) {
        public static UsuarioSesion de(Usuario u) {
            return new UsuarioSesion(u.getIdUsuario(), u.getNombre(), u.getCorreo(), u.getRol(),
                    u.getFechaRegistro());
        }
    }

    public record SesionResponse(boolean autenticado, UsuarioSesion usuario) {
    }

    /** Resumen de la cuenta (vista vw_resumen_usuarios vía sp_resumen_usuario). */
    public record ResumenCuenta(UsuarioSesion usuario, long totalBusquedas, long busquedasConResultado,
                                long palabrasDistintas, BigDecimal tasaExito) {
    }

    /** Palabra encontrada en una búsqueda del historial. */
    public record PalabraEncontrada(Integer idPalabra, String escrito) {
    }

    /** Una búsqueda del historial con las palabras que encontró. */
    public record HistorialItem(Integer idConsulta, LocalDateTime fechaHora, String terminoBuscado,
                                List<PalabraEncontrada> palabrasEncontradas) {
    }

    /** Una búsqueda de cualquier usuario (vista del administrador). */
    public record BusquedaAdmin(Integer idConsulta, LocalDateTime fechaHora, String terminoBuscado,
                                Integer idUsuario, String nombreUsuario, Integer coincidencias) {
    }

    /** Una opción de traducción: una fila de vw_diccionario. */
    public record OpcionTraduccion(Integer idTraduccion, Integer idPalabra, String escrito, Integer idLengua,
                                   String nombreLengua, String familiaLinguistica, String categorias,
                                   String traduccion, String contextoEjemplo) {
    }

    /**
     * Un trozo del texto (palabra o frase) con sus posibles equivalentes.
     * funcional = artículo o preposición del español que no se traduce.
     */
    public record Segmento(String fragmento, List<OpcionTraduccion> opciones, boolean funcional) {
    }

    public record TraduccionResponse(String texto, String direccion, Integer idLengua,
                                     List<Segmento> segmentos) {
    }

    /** Acepciones de una palabra y palabras de otras lenguas con el mismo significado. */
    public record FichaPalabra(List<VistaDiccionario> acepciones, List<VistaDiccionario> equivalentes) {
    }

    /** Salida de una búsqueda registrada. */
    public record BusquedaResponse(Integer idConsulta, Integer coincidencias, List<VistaDiccionario> resultados) {
    }

    /** Salida de las funciones sobre una lengua. */
    public record RiesgoLenguaResponse(Integer idLengua, String nombreLengua, Integer estadoVitalidad,
                                       String nivelRiesgo, Integer totalPalabras) {
    }

    /** Respuesta de error uniforme. */
    public record ErrorResponse(int status, String error, String mensaje) {
    }
}
