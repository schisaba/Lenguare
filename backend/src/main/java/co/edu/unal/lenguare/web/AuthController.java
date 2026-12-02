package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.LoginRequest;
import co.edu.unal.lenguare.dto.Dtos.RegistroUsuarioRequest;
import co.edu.unal.lenguare.dto.Dtos.SesionResponse;
import co.edu.unal.lenguare.dto.Dtos.UsuarioSesion;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.repository.UsuarioRepository;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.util.Locale;

/** Registro, inicio y cierre de sesión de los usuarios de la web. */
@RestController
@RequestMapping("/api/auth")
@Tag(name = "Cuenta: registro e inicio de sesión")
public class AuthController {

    /** Hash de relleno: se compara igual cuando el correo no existe, para no revelar qué correos hay. */
    private static final String HASH_RELLENO = "$2a$10$hn.ZXuW11fdOpckL8dXX8.W2X8Ny.zKCLBhwuxFZVa3rrz7LEp/5a";

    private final UsuarioRepository usuarios;
    private final PasswordEncoder encoder;

    public AuthController(UsuarioRepository usuarios, PasswordEncoder encoder) {
        this.usuarios = usuarios;
        this.encoder = encoder;
    }

    @Operation(summary = "Crea una cuenta de lector e inicia sesión")
    @PostMapping("/registro")
    @ResponseStatus(HttpStatus.CREATED)
    public UsuarioSesion registro(@Valid @RequestBody RegistroUsuarioRequest r, HttpServletRequest req) {
        String correo = normalizar(r.correo());
        if (usuarios.existsByCorreo(correo)) {
            throw new ErrorNegocioException(HttpStatus.CONFLICT, "Ya existe una cuenta con ese correo");
        }
        Usuario u = new Usuario();
        u.setNombre(r.nombre().trim());
        u.setCorreo(correo);
        u.setClaveHash(encoder.encode(r.clave()));
        u.setRol(Usuario.LECTOR);
        Usuario guardado = usuarios.save(u);
        // Se relee para traer la fecha que puso el trigger trg_usuario_bi.
        Usuario completo = usuarios.findById(guardado.getIdUsuario()).orElseThrow();
        iniciarSesion(req, completo);
        return UsuarioSesion.de(completo);
    }

    @Operation(summary = "Inicia sesión con correo y contraseña")
    @PostMapping("/login")
    public UsuarioSesion login(@Valid @RequestBody LoginRequest r, HttpServletRequest req) {
        Usuario u = usuarios.findByCorreo(normalizar(r.correo())).orElse(null);
        boolean valida = encoder.matches(r.clave(), u == null ? HASH_RELLENO : u.getClaveHash());
        if (u == null || !valida) {
            throw new ErrorNegocioException(HttpStatus.UNAUTHORIZED, "Correo o contraseña incorrectos");
        }
        iniciarSesion(req, u);
        return UsuarioSesion.de(u);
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
    public SesionResponse sesion(@RequestAttribute(name = ControlAcceso.USUARIO, required = false) Usuario u) {
        return u == null ? new SesionResponse(false, null) : new SesionResponse(true, UsuarioSesion.de(u));
    }

    /** Descarta la sesión anterior y crea una nueva (evita la fijación de sesión). */
    private static void iniciarSesion(HttpServletRequest req, Usuario u) {
        HttpSession anterior = req.getSession(false);
        if (anterior != null) {
            anterior.invalidate();
        }
        req.getSession(true).setAttribute(ControlAcceso.SESION_ID, u.getIdUsuario());
    }

    private static String normalizar(String correo) {
        return correo.trim().toLowerCase(Locale.ROOT);
    }
}
