package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.RiesgoLenguaResponse;
import co.edu.unal.lenguare.model.Lengua;
import co.edu.unal.lenguare.model.vista.VistaEstadoLengua;
import co.edu.unal.lenguare.repository.LenguaRepository;
import co.edu.unal.lenguare.repository.VistaEstadoLenguaRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/lenguas")
@Tag(name = "Lenguas")
public class LenguaController extends CrudController<Lengua> {

    private final VistaEstadoLenguaRepository vistaEstado;
    private final BaseDatosService bd;

    public LenguaController(LenguaRepository repo, VistaEstadoLenguaRepository vistaEstado, BaseDatosService bd) {
        super(repo, "Lengua");
        this.vistaEstado = vistaEstado;
        this.bd = bd;
    }

    @Override
    protected Integer obtenerId(Lengua e) {
        return e.getIdLengua();
    }

    @Override
    protected void asignarId(Lengua e, Integer id) {
        e.setIdLengua(id);
    }

    @Operation(summary = "Estado de todas las lenguas (vista vw_estado_lenguas). "
            + "Con ?vitalidadMenorA=60 devuelve solo las lenguas en riesgo.")
    @GetMapping("/estado")
    public List<VistaEstadoLengua> estado(@RequestParam(required = false) Integer vitalidadMenorA) {
        return vitalidadMenorA == null
                ? vistaEstado.findAllByOrderByEstadoVitalidadAsc()
                : vistaEstado.findByEstadoVitalidadLessThanOrderByEstadoVitalidadAsc(vitalidadMenorA);
    }

    @Operation(summary = "Nivel de riesgo y total de palabras de una lengua "
            + "(funciones fn_nivel_riesgo y fn_total_palabras_lengua)")
    @GetMapping("/{id}/riesgo")
    public RiesgoLenguaResponse riesgo(@PathVariable Integer id) {
        Lengua l = obtener(id);
        return new RiesgoLenguaResponse(
                l.getIdLengua(),
                l.getNombreLengua(),
                l.getEstadoVitalidad(),
                bd.nivelRiesgo(l.getEstadoVitalidad()),
                bd.totalPalabrasLengua(id));
    }
}
