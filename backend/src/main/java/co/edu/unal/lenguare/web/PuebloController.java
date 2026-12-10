package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.DatoCulturalRequest;
import co.edu.unal.lenguare.dto.Dtos.RegistroPuebloRequest;
import co.edu.unal.lenguare.model.DatoCultural;
import co.edu.unal.lenguare.model.PuebloIndigena;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.model.vista.VistaPuebloTerritorio;
import co.edu.unal.lenguare.repository.DatoCulturalRepository;
import co.edu.unal.lenguare.repository.PuebloIndigenaRepository;
import co.edu.unal.lenguare.repository.VistaPuebloTerritorioRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/api/pueblos")
@Tag(name = "Pueblos indígenas")
public class PuebloController extends LecturaController<PuebloIndigena> {

    private final VistaPuebloTerritorioRepository vistaTerritorio;
    private final DatoCulturalRepository datos;
    private final BaseDatosService bd;

    public PuebloController(PuebloIndigenaRepository repo, VistaPuebloTerritorioRepository vistaTerritorio,
                            DatoCulturalRepository datos, BaseDatosService bd) {
        super(repo, "Pueblo indígena");
        this.vistaTerritorio = vistaTerritorio;
        this.datos = datos;
        this.bd = bd;
    }

    @Operation(summary = "Pueblos con lengua, nivel de riesgo y territorios (vista vw_pueblos_territorio)")
    @GetMapping("/territorios")
    public List<VistaPuebloTerritorio> territorios() {
        return vistaTerritorio.findAll();
    }

    @Operation(summary = "Registra un pueblo y su región en una sola transacción (sp_registrar_pueblo; editor o admin)")
    @PostMapping("/registro")
    @ResponseStatus(HttpStatus.CREATED)
    public PuebloIndigena registrar(@RequestBody RegistroPuebloRequest r,
                                    @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        return obtener(bd.registrarPueblo(SesionUsuario.actor(u), r));
    }

    @Operation(summary = "Datos culturales de un pueblo (tabla intermedia Curiosidades)")
    @GetMapping("/{id}/datos-culturales")
    public List<DatoCultural> datosCulturales(@PathVariable Integer id) {
        obtener(id);
        return datos.findByPueblo(id);
    }

    @Operation(summary = "Crea un dato cultural y lo asocia al pueblo (sp_asociar_dato_cultural; editor o admin)")
    @PostMapping("/{id}/datos-culturales")
    @ResponseStatus(HttpStatus.CREATED)
    public DatoCultural agregarDato(@PathVariable Integer id, @RequestBody DatoCulturalRequest r,
                                    @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        Integer idDato = bd.asociarDatoCultural(SesionUsuario.actor(u), id, r);
        return datos.findById(idDato).orElseThrow();
    }
}
