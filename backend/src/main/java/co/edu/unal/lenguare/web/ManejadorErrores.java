package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.ErrorResponse;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.http.converter.HttpMessageNotReadableException;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;

import java.sql.SQLException;
import java.util.stream.Collectors;

/**
 * Traduce los errores de MySQL a respuestas HTTP. Los SIGNAL SQLSTATE '45000'
 * de procedimientos y triggers llegan como 400 con el mensaje de la base.
 */
@RestControllerAdvice
public class ManejadorErrores {

    private static final int ERROR_CHECK_CONSTRAINT = 3819;

    @ExceptionHandler(RecursoNoEncontradoException.class)
    public ResponseEntity<ErrorResponse> noEncontrado(RecursoNoEncontradoException e) {
        return respuesta(HttpStatus.NOT_FOUND, e.getMessage());
    }

    @ExceptionHandler(ErrorNegocioException.class)
    public ResponseEntity<ErrorResponse> negocio(ErrorNegocioException e) {
        return respuesta(e.getStatus(), e.getMessage());
    }

    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ErrorResponse> validacion(MethodArgumentNotValidException e) {
        String detalle = e.getBindingResult().getFieldErrors().stream()
                .map(f -> f.getField() + ": " + f.getDefaultMessage())
                .collect(Collectors.joining("; "));
        return respuesta(HttpStatus.BAD_REQUEST, detalle);
    }

    @ExceptionHandler(HttpMessageNotReadableException.class)
    public ResponseEntity<ErrorResponse> jsonInvalido(HttpMessageNotReadableException e) {
        return respuesta(HttpStatus.BAD_REQUEST, "El cuerpo JSON no es válido");
    }

    @ExceptionHandler(jakarta.validation.ConstraintViolationException.class)
    public ResponseEntity<ErrorResponse> restriccion(jakarta.validation.ConstraintViolationException e) {
        return respuesta(HttpStatus.BAD_REQUEST, e.getMessage());
    }

    @ExceptionHandler(Exception.class)
    public ResponseEntity<ErrorResponse> general(Exception e) {
        // Errores propios de Spring MVC (ruta inexistente, método no permitido, parámetro faltante...).
        if (e instanceof org.springframework.web.ErrorResponse er) {
            HttpStatus status = HttpStatus.valueOf(er.getStatusCode().value());
            return respuesta(status, e.getMessage());
        }
        SQLException sql = buscarSqlException(e);
        if (sql != null) {
            if ("45000".equals(sql.getSQLState()) || sql.getErrorCode() == ERROR_CHECK_CONSTRAINT) {
                return respuesta(HttpStatus.BAD_REQUEST, sql.getMessage());
            }
            if (sql.getSQLState() != null && sql.getSQLState().startsWith("23")) {
                return respuesta(HttpStatus.CONFLICT,
                        "Viola una restricción de integridad (registro duplicado o en uso): " + sql.getMessage());
            }
        }
        if (e instanceof DataIntegrityViolationException) {
            return respuesta(HttpStatus.CONFLICT, "Viola una restricción de integridad");
        }
        return respuesta(HttpStatus.INTERNAL_SERVER_ERROR, e.getMessage());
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
