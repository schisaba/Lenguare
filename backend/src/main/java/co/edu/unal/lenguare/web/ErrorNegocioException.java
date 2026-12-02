package co.edu.unal.lenguare.web;

import lombok.Getter;
import org.springframework.http.HttpStatus;

/** Error esperado de la aplicación con su código HTTP (400, 401, 403, 409...). */
@Getter
public class ErrorNegocioException extends RuntimeException {

    private final HttpStatus status;

    public ErrorNegocioException(HttpStatus status, String mensaje) {
        super(mensaje);
        this.status = status;
    }
}
