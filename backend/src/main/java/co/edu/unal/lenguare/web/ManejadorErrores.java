package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.ErrorResponse;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.sql.SQLException;

/**
 * Traduce los errores de MySQL a respuestas HTTP. Los procedimientos y
 * triggers lanzan SIGNAL SQLSTATE '45xxx'; los tres últimos dígitos son el
 * código HTTP (45401 -> 401, 45403 -> 403, 45404 -> 404, 45409 -> 409) y
 * 45000 es un dato inválido (400). El mensaje es el de la base de datos.
 */
@RestControllerAdvice
public class ManejadorErrores {

    private static final int ERROR_CHECK_CONSTRAINT = 3819;

    @ExceptionHandler(RecursoNoEncontradoException.class)
    public ResponseEntity<ErrorResponse> noEncontrado(RecursoNoEncontradoException e) {
        return respuesta(HttpStatus.NOT_FOUND, e.getMessage());
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ErrorResponse> jsonInvalido(HttpMessageNotReadableException e) {
        return respuesta(HttpStatus.BAD_REQUEST, "El cuerpo JSON no es válido");
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<ErrorResponse> general(Exception e) {
        // Errores propios de Spring MVC (ruta inexistente, método no permitido, parámetro faltante...).
        if (e instanceof org.springframework.web.ErrorResponse er) {
            return respuesta(HttpStatus.valueOf(er.getStatusCode().value()), e.getMessage());
        }
        SQLException sql = buscarSqlException(e);
        if (sql != null && sql.getSQLState() != null) {
            String estado = sql.getSQLState();
            if (estado.startsWith("45")) {
                return respuesta(estadoDeSignal(estado), sql.getMessage());
            }
            if (estado.startsWith("22") || sql.getErrorCode() == ERROR_CHECK_CONSTRAINT) {
                return respuesta(HttpStatus.BAD_REQUEST, "Dato inválido: " + sql.getMessage());
            }
            if (estado.startsWith("23")) {
                return respuesta(HttpStatus.CONFLICT,
                        "Viola una restricción de integridad (registro duplicado o en uso): " + sql.getMessage());
            }
        }
        if (e instanceof DataIntegrityViolationException) {
            return respuesta(HttpStatus.CONFLICT, "Viola una restricción de integridad");
        }
        return respuesta(HttpStatus.INTERNAL_SERVER_ERROR, e.getMessage());
    }

    /** 45401 -> 401, 45403 -> 403, ...; 45000 u otro valor -> 400. */
    private static HttpStatus estadoDeSignal(String sqlState) {
        HttpStatus status = HttpStatus.resolve(Integer.parseInt(sqlState.substring(2)));
        return status != null && status.is4xxClientError() ? status : HttpStatus.BAD_REQUEST;
    }

    private static SQLException buscarSqlException(Throwable t) {
        while (t != null) {
            if (t instanceof SQLException s) {
                return s;
            }
            t = t.getCause();
        }
        return null;
    }

    static ResponseEntity<ErrorResponse> respuesta(HttpStatus status, String mensaje) {
        return ResponseEntity.status(status)
                .body(new ErrorResponse(status.value(), status.getReasonPhrase(), mensaje));
    }
}
