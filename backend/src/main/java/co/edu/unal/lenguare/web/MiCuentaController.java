package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.HistorialItem;
import co.edu.unal.lenguare.dto.Dtos.ResumenCuenta;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestAttribute;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Datos de la cuenta del usuario con sesión iniciada. */
@RestController
@RequestMapping("/api/mi")
@Tag(name = "Cuenta: mis datos")
public class MiCuentaController {

    private final BaseDatosService bd;

    public MiCuentaController(BaseDatosService bd) {
        this.bd = bd;
    }

    @Operation(summary = "Mis búsquedas, de la más reciente a la más antigua (sp_historial_usuario)")
    @GetMapping("/historial")
    public List<HistorialItem> historial(@RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        return bd.historialUsuario(SesionUsuario.actor(u));
    }

    @Operation(summary = "Resumen de mi cuenta y tasa de éxito (sp_resumen_usuario + vw_resumen_usuarios)")
    @GetMapping("/resumen")
    public ResumenCuenta resumen(@RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        return bd.resumenUsuario(SesionUsuario.actor(u));
    }
}
