package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.BusquedaRequest;
import co.edu.unal.lenguare.dto.Dtos.BusquedaResponse;
import co.edu.unal.lenguare.model.Historial;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.model.vista.VistaRankingBusqueda;
import co.edu.unal.lenguare.repository.HistorialRepository;
import co.edu.unal.lenguare.repository.VistaRankingBusquedaRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/busquedas")
@Tag(name = "Búsquedas e historial")
public class BusquedaController {

    private final BaseDatosService bd;
    private final HistorialRepository historial;
    private final VistaRankingBusquedaRepository ranking;

    public BusquedaController(BaseDatosService bd, HistorialRepository historial,
                              VistaRankingBusquedaRepository ranking) {
        this.bd = bd;
        this.historial = historial;
        this.ranking = ranking;
    }

    @Operation(summary = "El usuario con sesión busca un término: se guarda en Historial y el trigger "
            + "vincula las palabras encontradas (sp_registrar_busqueda + trg_historial_ai)")
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public BusquedaResponse buscar(@Valid @RequestBody BusquedaRequest r,
                                   @RequestAttribute(ControlAcceso.USUARIO) Usuario u) {
        return bd.registrarBusqueda(u.getIdUsuario(), r.termino());
    }

    @Operation(summary = "Historial completo de búsquedas (solo admin)")
    @GetMapping
    public List<Historial> listar() {
        return historial.findAllByOrderByFechaHoraDesc();
    }

    @Operation(summary = "Palabras más consultadas (vista vw_ranking_busquedas)")
    @GetMapping("/ranking")
    public List<VistaRankingBusqueda> ranking() {
        return ranking.findAllByOrderByTotalConsultasDesc();
    }
}
