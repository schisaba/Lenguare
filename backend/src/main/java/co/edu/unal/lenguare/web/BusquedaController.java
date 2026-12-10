package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.BusquedaAdmin;
import co.edu.unal.lenguare.dto.Dtos.BusquedaRequest;
import co.edu.unal.lenguare.dto.Dtos.BusquedaResponse;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.model.vista.VistaRankingBusqueda;
import co.edu.unal.lenguare.repository.VistaRankingBusquedaRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/busquedas")
@Tag(name = "Búsquedas e historial")
public class BusquedaController {

    private final BaseDatosService bd;
    private final VistaRankingBusquedaRepository ranking;

    public BusquedaController(BaseDatosService bd, VistaRankingBusquedaRepository ranking) {
        this.bd = bd;
        this.ranking = ranking;
    }

    @Operation(summary = "Guarda la búsqueda del usuario con sesión; el trigger trg_historial_ai vincula "
            + "las palabras encontradas (sp_registrar_busqueda)")
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public BusquedaResponse buscar(@RequestBody BusquedaRequest r,
                                   @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        return bd.registrarBusqueda(SesionUsuario.actor(u), r.termino());
    }

    @Operation(summary = "Todas las búsquedas de todos los usuarios (sp_listar_busquedas; solo admin)")
    @GetMapping
    public List<BusquedaAdmin> listar(@RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        return bd.listarBusquedas(SesionUsuario.actor(u));
    }

    @Operation(summary = "Palabras más consultadas (vista vw_ranking_busquedas)")
    @GetMapping("/ranking")
    public List<VistaRankingBusqueda> ranking() {
        return ranking.findAllByOrderByTotalConsultasDesc();
    }
}
