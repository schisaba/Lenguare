package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.FichaPalabra;
import co.edu.unal.lenguare.dto.Dtos.RegistroPalabraRequest;
import co.edu.unal.lenguare.model.Palabra;
import co.edu.unal.lenguare.model.Traduccion;
import co.edu.unal.lenguare.model.vista.VistaDiccionario;
import co.edu.unal.lenguare.repository.PalabraRepository;
import co.edu.unal.lenguare.repository.TraduccionRepository;
import co.edu.unal.lenguare.repository.VistaDiccionarioRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * Palabras del diccionario. Crear y eliminar pasan por procedimientos
 * almacenados porque tocan varias tablas a la vez.
 */
@RestController
@RequestMapping("/api/palabras")
@Tag(name = "Palabras y diccionario")
public class PalabraController {

    private final PalabraRepository palabras;
    private final TraduccionRepository traducciones;
    private final VistaDiccionarioRepository diccionario;
    private final BaseDatosService bd;

    public PalabraController(PalabraRepository palabras, TraduccionRepository traducciones,
                             VistaDiccionarioRepository diccionario, BaseDatosService bd) {
        this.palabras = palabras;
        this.traducciones = traducciones;
        this.diccionario = diccionario;
        this.bd = bd;
    }

    @Operation(summary = "Lista las palabras con sus traducciones")
    @GetMapping
    public List<Palabra> listar() {
        return palabras.findAll();
    }

    @GetMapping("/{id}")
    public Palabra obtener(@PathVariable Integer id) {
        return palabras.findById(id)
                .orElseThrow(() -> new RecursoNoEncontradoException("Palabra con id " + id + " no existe"));
    }

    @Operation(summary = "Ficha de la palabra: sus acepciones (vw_diccionario) y palabras de otras "
            + "lenguas con el mismo significado")
    @GetMapping("/{id}/ficha")
    public FichaPalabra ficha(@PathVariable Integer id) {
        List<VistaDiccionario> acepciones = diccionario.findByIdPalabraOrderByIdTraduccion(id);
        if (acepciones.isEmpty()) {
            obtener(id); // 404 si no existe
        }
        return new FichaPalabra(acepciones, diccionario.findEquivalentes(id));
    }

    @Operation(summary = "Registra palabra + lengua + categoría + traducción en una transacción (sp_registrar_palabra)")
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public Palabra crear(@Valid @RequestBody RegistroPalabraRequest r) {
        return obtener(bd.registrarPalabra(r));
    }

    @Operation(summary = "Corrige la forma escrita de una palabra")
    @PutMapping("/{id}")
    public Palabra actualizar(@PathVariable Integer id, @Valid @RequestBody Palabra cambios) {
        Palabra p = obtener(id);
        p.setEscrito(cambios.getEscrito());
        palabras.save(p);
        return obtener(id);
    }

    @Operation(summary = "Elimina la palabra, sus traducciones y vínculos (sp_eliminar_palabra)")
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void eliminar(@PathVariable Integer id) {
        bd.eliminarPalabra(id);
    }

    @Operation(summary = "Agrega otra traducción al español a una palabra existente")
    @PostMapping("/{id}/traducciones")
    @ResponseStatus(HttpStatus.CREATED)
    public Traduccion agregarTraduccion(@PathVariable Integer id, @Valid @RequestBody Traduccion t) {
        t.setIdTraduccion(null);
        t.setPalabra(obtener(id));
        return traducciones.save(t);
    }

    @Operation(summary = "Diccionario completo o de una lengua (vista vw_diccionario)")
    @GetMapping("/diccionario")
    public List<VistaDiccionario> diccionario(@RequestParam(required = false) Integer idLengua) {
        return idLengua == null
                ? diccionario.findAllByOrderByNombreLenguaAscEscritoAsc()
                : diccionario.findByIdLenguaOrderByEscrito(idLengua);
    }

    @Operation(summary = "Busca por forma escrita o significado, sin registrar historial (sp_buscar_palabra)")
    @GetMapping("/buscar")
    public List<VistaDiccionario> buscar(@RequestParam String q) {
        return bd.buscarPalabra(q);
    }
}
