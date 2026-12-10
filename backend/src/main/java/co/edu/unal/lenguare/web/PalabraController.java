package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.dto.Dtos.FichaPalabra;
import co.edu.unal.lenguare.dto.Dtos.PalabraRequest;
import co.edu.unal.lenguare.dto.Dtos.RegistroPalabraRequest;
import co.edu.unal.lenguare.dto.Dtos.TraduccionRequest;
import co.edu.unal.lenguare.model.Palabra;
import co.edu.unal.lenguare.model.Traduccion;
import co.edu.unal.lenguare.model.Usuario;
import co.edu.unal.lenguare.model.vista.VistaDiccionario;
import co.edu.unal.lenguare.repository.PalabraRepository;
import co.edu.unal.lenguare.repository.TraduccionRepository;
import co.edu.unal.lenguare.repository.VistaDiccionarioRepository;
import co.edu.unal.lenguare.service.BaseDatosService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/** Palabras del diccionario. Leer usa JPA y vistas; escribir, procedimientos almacenados. */
@RestController
@RequestMapping("/api/palabras")
@Tag(name = "Palabras y diccionario")
public class PalabraController extends LecturaController<Palabra> {

    private final TraduccionRepository traducciones;
    private final VistaDiccionarioRepository diccionario;
    private final BaseDatosService bd;

    public PalabraController(PalabraRepository palabras, TraduccionRepository traducciones,
                             VistaDiccionarioRepository diccionario, BaseDatosService bd) {
        super(palabras, "Palabra");
        this.traducciones = traducciones;
        this.diccionario = diccionario;
        this.bd = bd;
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

    @Operation(summary = "Ficha de la palabra: sus acepciones (vw_diccionario) y la misma idea en otras "
            + "lenguas (sp_equivalentes_palabra)")
    @GetMapping("/{id}/ficha")
    public FichaPalabra ficha(@PathVariable Integer id) {
        List<VistaDiccionario> equivalentes = bd.equivalentes(id); // 404 si no existe
        return new FichaPalabra(diccionario.findByIdPalabraOrderByIdTraduccion(id), equivalentes);
    }

    @Operation(summary = "Registra palabra + lengua + categoría + traducción en una transacción "
            + "(sp_registrar_palabra; editor o admin)")
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public Palabra crear(@RequestBody RegistroPalabraRequest r,
                         @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        return obtener(bd.registrarPalabra(SesionUsuario.actor(u), r));
    }

    @Operation(summary = "Corrige la forma escrita de una palabra (sp_actualizar_palabra; editor o admin)")
    @PutMapping("/{id}")
    public Palabra actualizar(@PathVariable Integer id, @RequestBody PalabraRequest r,
                              @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        bd.actualizarPalabra(SesionUsuario.actor(u), id, r.escrito());
        return obtener(id);
    }

    @Operation(summary = "Elimina la palabra, sus traducciones y vínculos (sp_eliminar_palabra; solo admin)")
    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void eliminar(@PathVariable Integer id,
                         @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        bd.eliminarPalabra(SesionUsuario.actor(u), id);
    }

    @Operation(summary = "Agrega otra traducción al español (sp_agregar_traduccion; editor o admin)")
    @PostMapping("/{id}/traducciones")
    @ResponseStatus(HttpStatus.CREATED)
    public Traduccion agregarTraduccion(@PathVariable Integer id, @RequestBody TraduccionRequest r,
                                        @RequestAttribute(name = SesionUsuario.USUARIO, required = false) Usuario u) {
        Integer idTraduccion = bd.agregarTraduccion(SesionUsuario.actor(u), id, r);
        return traducciones.findById(idTraduccion).orElseThrow();
    }
}
