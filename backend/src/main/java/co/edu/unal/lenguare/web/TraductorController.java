package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.TraduccionResponse;
import co.edu.unal.lenguare.service.TraductorService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/traducir")
@Tag(name = "Traductor")
public class TraductorController {

    private final TraductorService traductor;

    public TraductorController(TraductorService traductor) {
        this.traductor = traductor;
    }

    @Operation(summary = "Traduce un texto palabra por palabra (sp_traducir). "
            + "direccion=es: del español a la lengua; direccion=ind: de la lengua al español. "
            + "Sin idLengua busca en todas las lenguas.")
    @GetMapping
    public TraduccionResponse traducir(@RequestParam String texto,
                                       @RequestParam(required = false) Integer idLengua,
                                       @RequestParam(defaultValue = "es") String direccion) {
        if (texto.isBlank() || texto.length() > 500) {
            throw new ErrorNegocioException(HttpStatus.BAD_REQUEST, "El texto debe tener entre 1 y 500 caracteres");
        }
        return traductor.traducir(texto, idLengua, direccion);
    }
}
