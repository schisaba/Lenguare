package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.LoginRequest;
import co.edu.unal.lenguare.dto.Dtos.RegistroUsuarioRequest;
import co.edu.unal.lenguare.dto.Dtos.SesionResponse;
import co.edu.unal.lenguare.dto.Dtos.UsuarioSesion;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.repository.UsuarioRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

/**
 * Registro, inicio y cierre de sesión. Validar los datos, cifrar la
 * contraseña y comprobarla lo hace MySQL (sp_registrar_usuario y
 * sp_iniciar_sesion); Java solo guarda el id en la cookie de sesión.
 */
@RestController
@RequestMapping("/api/auth")
@Tag(name = "Cuenta: registro e inicio de sesión")
public class AuthController {

    private final UsuarioRepository usuarios;
    private final BaseDatosService bd;

    public AuthController(UsuarioRepository usuarios, BaseDatosService bd) {
        this.usuarios = usuarios;
        this.bd = bd;
    }

    @Operation(summary = "Crea una cuenta de lector e inicia sesión (sp_registrar_usuario)")
    @PostMapping("/registro")
    @ResponseStatus(HttpStatus.CREATED)
    public UsuarioSesion registro(@RequestBody RegistroUsuarioRequest r, HttpServletRequest req) {
        Integer id = bd.registrarUsuario(null, r.nombre(), r.correo(), r.clave(), null);
        return iniciarSesion(req, id);
    }

    @Operation(summary = "Inicia sesión con correo y contraseña (sp_iniciar_sesion)")
    @PostMapping("/login")
    public UsuarioSesion login(@RequestBody LoginRequest r, HttpServletRequest req) {
        Integer id = bd.iniciarSesion(r.correo(), r.clave());
        return iniciarSesion(req, id);
    }

    @Operation(summary = "Cierra la sesión")
    @PostMapping("/logout")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void logout(HttpServletRequest req) {
        HttpSession s = req.getSession(false);
        if (s != null) {
            s.invalidate();
        }
    }

    @Operation(summary = "Usuario con sesión iniciada (autenticado=false si es anónimo)")
    @GetMapping("/sesion")
    public SesionResponse sesion(@RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        return u == null ? new SesionResponse(false, null) : new SesionResponse(true, UsuarioSesion.de(u));
    }

    /** Descarta la sesión anterior y crea una nueva (evita la fijación de sesión). */
    private UsuarioSesion iniciarSesion(HttpServletRequest req, Integer idUsuario) {
        HttpSession anterior = req.getSession(false);
        if (anterior != null) {
            anterior.invalidate();
        }
        req.getSession(true).setAttribute(SesionUsuario.SESION_ID, idUsuario);
        return UsuarioSesion.de(usuarios.findById(idUsuario).orElseThrow());
    }
}
