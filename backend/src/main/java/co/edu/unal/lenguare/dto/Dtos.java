package co.edu.unal.lenguare.dto;

import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.model.vista.VistaDiccionario;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.util.List;

/** Objetos de entrada/salida de las rutas que llaman procedimientos y funciones. */
public final class Dtos {

    private Dtos() {
    }

    /** Entrada de sp_registrar_palabra. */
    public record RegistroPalabraRequest(
            @NotBlank @Size(max = 100) String escrito,
            @NotNull Integer idLengua,
            @NotNull Integer idCategoria,
            @NotBlank @Size(max = 255) String traduccion,
            @Size(max = 255) String contextoEjemplo) {
    }

    /** Entrada de sp_registrar_pueblo. */
    public record RegistroPuebloRequest(
            @NotBlank @Size(max = 100) String nombrePueblo,
            @Size(max = 100) String autodenominacion,
            @Min(0) Integer poblacionEstimada,
            @NotNull @Min(0) @Max(100) Integer estadoVitalidad,
            @NotNull Integer idLengua,
            @NotNull Integer idRegion) {
    }

    /** Entrada de sp_asociar_dato_cultural. */
    public record DatoCulturalRequest(
            @NotBlank @Size(max = 100) String tipoDato,
            @NotBlank @Size(max = 500) String descripcion) {
    }

    /** Entrada de sp_registrar_busqueda (el usuario sale de la sesión). */
    public record BusquedaRequest(
            @NotBlank @Size(max = 150) String termino) {
    }

    // ------------------------------------------------------------------
    // Cuentas de usuario de la web
    // ------------------------------------------------------------------

    public record RegistroUsuarioRequest(
            @NotBlank @Size(max = 100) String nombre,
            @NotBlank @Email @Size(max = 150) String correo,
            @NotBlank @Size(min = 8, max = 72) String clave) {
    }

    public record LoginRequest(
            @NotBlank String correo,
            @NotBlank String clave) {
    }

    /** Datos públicos del usuario con sesión iniciada (sin la clave). */
    public record UsuarioSesion(Integer idUsuario, String nombre, String correo, String rol,
                                LocalDate fechaRegistro) {
        public static UsuarioSesion de(Usuario u) {
            return new UsuarioSesion(u.getIdUsuario(), u.getNombre(), u.getCorreo(), u.getRol(),
                    u.getFechaRegistro());
        }
    }

    public record SesionResponse(boolean autenticado, UsuarioSesion usuario) {
    }

    /** Resumen de la cuenta: búsquedas hechas y tasa de éxito (fn_tasa_exito_usuario). */
    public record ResumenCuenta(UsuarioSesion usuario, long totalBusquedas, long busquedasConResultado,
                                long palabrasDistintas, BigDecimal tasaExito) {
    }

    // ------------------------------------------------------------------
    // Traductor y ficha de palabra
    // ------------------------------------------------------------------

    /**
     * Un trozo del texto (palabra o frase) con sus posibles equivalentes.
     * funcional = artículo o preposición del español que no se traduce.
     */
    public record Segmento(String fragmento, List<VistaDiccionario> opciones, boolean funcional) {
    }

    public record TraduccionResponse(String texto, String direccion, Integer idLengua,
                                     List<Segmento> segmentos) {
    }

    /** Acepciones de una palabra y palabras de otras lenguas con el mismo significado. */
    public record FichaPalabra(List<VistaDiccionario> acepciones, List<VistaDiccionario> equivalentes) {
    }

    /** Salida de una búsqueda registrada. */
    public record BusquedaResponse(
            Integer idConsulta,
            Integer coincidencias,
            List<VistaDiccionario> resultados) {
    }

    /** Salida de las funciones sobre una lengua. */
    public record RiesgoLenguaResponse(
            Integer idLengua,
            String nombreLengua,
            Integer estadoVitalidad,
            String nivelRiesgo,
            Integer totalPalabras) {
    }

    /** Salida de fn_tasa_exito_usuario. */
    public record TasaExitoResponse(Integer idUsuario, BigDecimal tasaExito) {
    }

    /** Respuesta de error uniforme. */
    public record ErrorResponse(int status, String error, String mensaje) {
    }
}
