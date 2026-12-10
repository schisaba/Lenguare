package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.TraduccionResponse;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/traducir")
@Tag(name = "Traductor")
public class TraductorController {

    private final BaseDatosService bd;

    public TraductorController(BaseDatosService bd) {
        this.bd = bd;
    }

    @Operation(summary = "Traduce un texto palabra por palabra; el algoritmo completo está en el "
            + "procedimiento sp_traducir. direccion=es: del español a la lengua; direccion=ind: de la "
            + "lengua al español. Sin idLengua busca en todas las lenguas.")
    @GetMapping
    public TraduccionResponse traducir(@RequestParam String texto,
                                       @RequestParam(required = false) Integer idLengua,
                                       @RequestParam(defaultValue = "es") String direccion) {
        return bd.traducir(texto, idLengua, direccion);
    }
}
