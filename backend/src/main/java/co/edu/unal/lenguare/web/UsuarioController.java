package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.UsuarioRequest;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.repository.UsuarioRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** Administración de cuentas. Que solo un admin pueda usarla lo revisa MySQL. */
@RestController
@RequestMapping("/api/usuarios")
@Tag(name = "Usuarios (admin)")
public class UsuarioController {

    private final UsuarioRepository usuarios;
    private final BaseDatosService bd;

    public UsuarioController(UsuarioRepository usuarios, BaseDatosService bd) {
        this.usuarios = usuarios;
        this.bd = bd;
    }

    @Operation(summary = "Lista las cuentas sin contraseñas (sp_listar_usuarios; solo admin)")
    @GetMapping
    public List<Usuario> listar(@RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        return bd.listarUsuarios(SesionUsuario.actor(u));
    }

    @Operation(summary = "Crea una cuenta con cualquier rol (sp_registrar_usuario; solo admin para editor/admin)")
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public Usuario crear(@RequestBody UsuarioRequest r,
                         @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        Integer id = bd.registrarUsuario(SesionUsuario.actor(u), r.nombre(), r.correo(), r.clave(), r.rol());
        return usuarios.findById(id).orElseThrow();
    }

    @Operation(summary = "Cambia nombre, correo, rol o contraseña de una cuenta (sp_actualizar_usuario; solo admin)")
    @PutMapping("/{id}")
    public Usuario actualizar(@PathVariable Integer id, @RequestBody UsuarioRequest r,
                              @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        bd.actualizarUsuario(SesionUsuario.actor(u), id, r);
        return usuarios.findById(id).orElseThrow();
    }

    @Operation(summary = "Elimina una cuenta y su historial (sp_eliminar_usuario; solo admin)")
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void eliminar(@PathVariable Integer id,
                         @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        bd.eliminarUsuario(SesionUsuario.actor(u), id);
    }
}
