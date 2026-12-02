package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.TasaExitoResponse;
import co.edu.unal.lenguare.model.Historial;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.repository.HistorialRepository;
import co.edu.unal.lenguare.repository.UsuarioRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** Administración de usuarios (solo rol admin, ver ControlAcceso). */
@RestController
@RequestMapping("/api/usuarios")
@Tag(name = "Usuarios (admin)")
public class UsuarioController extends CrudController<Usuario> {

    private final HistorialRepository historial;
    private final BaseDatosService bd;
    private final PasswordEncoder encoder;

    public UsuarioController(UsuarioRepository repo, HistorialRepository historial, BaseDatosService bd,
                             PasswordEncoder encoder) {
        super(repo, "Usuario");
        this.historial = historial;
        this.bd = bd;
        this.encoder = encoder;
    }

    @Override
    protected Integer obtenerId(Usuario e) {
        return e.getIdUsuario();
    }

    @Override
    protected void asignarId(Usuario e, Integer id) {
        e.setIdUsuario(id);
    }

    /** Cifra la clave nueva; al actualizar sin clave conserva la anterior y la fecha de registro. */
    @Override
    protected void prepararParaGuardar(Usuario u, Integer idExistente) {
        Usuario anterior = idExistente == null ? null : obtener(idExistente);
        if (u.getClave() != null && !u.getClave().isBlank()) {
            u.setClaveHash(encoder.encode(u.getClave()));
        } else if (anterior != null) {
            u.setClaveHash(anterior.getClaveHash());
        } else {
            throw new ErrorNegocioException(HttpStatus.BAD_REQUEST, "clave: es obligatoria al crear un usuario");
        }
        if (u.getRol() == null) {
            u.setRol(Usuario.LECTOR);
        }
        if (u.getFechaRegistro() == null && anterior != null) {
            u.setFechaRegistro(anterior.getFechaRegistro());
        }
    }

    @Operation(summary = "Historial de búsquedas de un usuario, de la más reciente a la más antigua")
    @GetMapping("/{id}/historial")
    public List<Historial> historial(@PathVariable Integer id) {
        obtener(id);
        return historial.findByUsuarioIdUsuarioOrderByFechaHoraDesc(id);
    }

    @Operation(summary = "Porcentaje de búsquedas con resultado (función fn_tasa_exito_usuario)")
    @GetMapping("/{id}/tasa-exito")
    public TasaExitoResponse tasaExito(@PathVariable Integer id) {
        obtener(id);
        return new TasaExitoResponse(id, bd.tasaExitoUsuario(id));
    }
}
