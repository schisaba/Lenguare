package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.repository.UsuarioRepository;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import org.springframework.stereotype.Component;
import org.springframework.web.servlet.HandlerInterceptor;

/**
 * Identifica quién hace la petición. La cookie de sesión solo guarda el id
 * del usuario; aquí se relee desde la vista vw_usuarios y se deja en la
 * petición para que los controladores lo pasen a los procedimientos
 * almacenados como "actor".
 *
 * Esta clase NO decide permisos: no rechaza ninguna petición. Si el
 * usuario puede o no hacer algo lo decide MySQL (sp_verificar_permiso).
 */
@Component
public class SesionUsuario implements HandlerInterceptor {

    /** Atributo de la petición con el Usuario actual (ausente si es anónimo). */
    public static final String USUARIO = "usuarioActual";
    /** Atributo de la sesión HTTP con el id del usuario. */
    public static final String SESION_ID = "idUsuario";

    private final UsuarioRepository usuarios;

    public SesionUsuario(UsuarioRepository usuarios) {
        this.usuarios = usuarios;
    }

    @Override
    public boolean preHandle(HttpServletRequest req, HttpServletResponse res, Object handler) {
        HttpSession s = req.getSession(false);
        if (s != null && s.getAttribute(SESION_ID) instanceof Integer id) {
            Usuario u = usuarios.findById(id).orElse(null);
            if (u == null) {
                s.invalidate(); // la cuenta fue eliminada
            } else {
                req.setAttribute(USUARIO, u);
            }
        }
        return true;
    }

    /** Id del usuario de la petición, o null si no inició sesión. */
    public static Integer actor(Usuario u) {
        return u == null ? null : u.getIdUsuario();
    }
}
