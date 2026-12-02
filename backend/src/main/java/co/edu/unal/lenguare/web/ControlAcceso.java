package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.ErrorResponse;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.repository.UsuarioRepository;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

import java.io.IOException;
import java.nio.charset.StandardCharsets;

/**
 * Control de acceso por rol de la aplicación web (lector, editor, admin).
 * La sesión solo guarda el id del usuario; en cada petición se relee de la
 * base para que un cambio de rol o un borrado se apliquen de inmediato.
 *
 * Reglas:
 *  - /api/auth/**                 público
 *  - GET (consultas)              público
 *  - /api/mi/**, POST /api/busquedas    sesión iniciada
 *  - POST / PUT de contenido      editor o admin
 *  - DELETE, /api/usuarios/**, GET /api/busquedas   solo admin
 */
@Component
public class ControlAcceso implements HandlerInterceptor {

    /** Atributo de la petición con el Usuario actual (o ausente si es anónimo). */
    public static final String USUARIO = "usuarioActual";
    /** Atributo de la sesión HTTP con el id del usuario. */
    public static final String SESION_ID = "idUsuario";

    private enum Nivel { PUBLICO, SESION, EDITOR, ADMIN }

    private final UsuarioRepository usuarios;
    private final ObjectMapper json;

    public ControlAcceso(UsuarioRepository usuarios, ObjectMapper json) {
        this.usuarios = usuarios;
        this.json = json;
    }

    @Override
    public boolean preHandle(HttpServletRequest req, HttpServletResponse res, Object handler) throws IOException {
        Usuario u = usuarioDeSesion(req);
        if (u != null) {
            req.setAttribute(USUARIO, u);
        }

        String ruta = req.getRequestURI().substring(req.getContextPath().length());
        Nivel requerido = nivelRequerido(ruta, req.getMethod());

        if (requerido == Nivel.PUBLICO) {
            return true;
        }
        if (u == null) {
            return rechazar(res, HttpStatus.UNAUTHORIZED, "Debes iniciar sesión");
        }
        boolean permitido = switch (requerido) {
            case SESION -> true;
            case EDITOR -> Usuario.EDITOR.equals(u.getRol()) || Usuario.ADMIN.equals(u.getRol());
            case ADMIN -> Usuario.ADMIN.equals(u.getRol());
            default -> false;
        };
        return permitido || rechazar(res, HttpStatus.FORBIDDEN, "Tu cuenta no tiene permiso para esta acción");
    }

    private Usuario usuarioDeSesion(HttpServletRequest req) {
        HttpSession s = req.getSession(false);
        if (s == null || !(s.getAttribute(SESION_ID) instanceof Integer id)) {
            return null;
        }
        Usuario u = usuarios.findById(id).orElse(null);
        if (u == null) {
            s.invalidate(); // el usuario fue eliminado
        }
        return u;
    }

    private static Nivel nivelRequerido(String ruta, String metodo) {
        if (ruta.startsWith("/api/auth/") || "OPTIONS".equals(metodo)) {
            return Nivel.PUBLICO;
        }
        if (ruta.startsWith("/api/mi/") || ruta.equals("/api/mi")) {
            return Nivel.SESION;
        }
        if (ruta.startsWith("/api/usuarios")) {
            return Nivel.ADMIN;
        }
        if (ruta.equals("/api/busquedas")) {
            return "GET".equals(metodo) ? Nivel.ADMIN : Nivel.SESION;
        }
        return switch (metodo) {
            case "GET", "HEAD" -> Nivel.PUBLICO;
            case "DELETE" -> Nivel.ADMIN;
            default -> Nivel.EDITOR;
        };
    }

    private boolean rechazar(HttpServletResponse res, HttpStatus status, String mensaje) throws IOException {
        res.setStatus(status.value());
        res.setContentType(MediaType.APPLICATION_JSON_VALUE);
        res.setCharacterEncoding(StandardCharsets.UTF_8.name());
        json.writeValue(res.getOutputStream(), new ErrorResponse(status.value(), status.getReasonPhrase(), mensaje));
        return false;
    }
}
