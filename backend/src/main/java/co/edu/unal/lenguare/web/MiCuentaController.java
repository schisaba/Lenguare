package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.ResumenCuenta;
import co.edu.unal.lenguare.dto.Dtos.UsuarioSesion;
import co.edu.unal.lenguare.model.Historial;
import co.edu.unal.lenguare.model.Palabra;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.repository.HistorialRepository;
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

    private final HistorialRepository historial;
    private final BaseDatosService bd;

    public MiCuentaController(HistorialRepository historial, BaseDatosService bd) {
        this.historial = historial;
        this.bd = bd;
    }

    @Operation(summary = "Mis búsquedas, de la más reciente a la más antigua")
    @GetMapping("/historial")
    public List<Historial> historial(@RequestAttribute(ControlAcceso.USUARIO) Usuario u) {
        return historial.findByUsuarioIdUsuarioOrderByFechaHoraDesc(u.getIdUsuario());
    }

    @Operation(summary = "Resumen de mi cuenta y tasa de éxito (fn_tasa_exito_usuario)")
    @GetMapping("/resumen")
    public ResumenCuenta resumen(@RequestAttribute(ControlAcceso.USUARIO) Usuario u) {
        List<Historial> h = historial.findByUsuarioIdUsuarioOrderByFechaHoraDesc(u.getIdUsuario());
        long conResultado = h.stream().filter(x -> !x.getPalabrasEncontradas().isEmpty()).count();
        long distintas = h.stream()
                .flatMap(x -> x.getPalabrasEncontradas().stream())
                .map(Palabra::getIdPalabra)
                .distinct()
                .count();
        return new ResumenCuenta(UsuarioSesion.de(u), h.size(), conResultado, distintas,
                bd.tasaExitoUsuario(u.getIdUsuario()));
    }
}
