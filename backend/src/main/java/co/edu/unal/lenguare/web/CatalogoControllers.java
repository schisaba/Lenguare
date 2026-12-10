package co.edu.unal.lenguare.web;

import co.edu.unal.lenguare.model.CategoriaGramatical;
import co.edu.unal.lenguare.model.DatoCultural;
import co.edu.unal.lenguare.model.Region;
import co.edu.unal.lenguare.repository.CategoriaGramaticalRepository;
import co.edu.unal.lenguare.repository.DatoCulturalRepository;
import co.edu.unal.lenguare.repository.RegionRepository;
import io.swagger.v3.oas.annotations.tags.Tag;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

/** Consulta de las tablas de catálogo (solo lectura). */
public final class CatalogoControllers {

    private CatalogoControllers() {
    }

    @RestController
    @RequestMapping("/api/regiones")
    @Tag(name = "Catálogos")
    public static class RegionController extends LecturaController<Region> {
        public RegionController(RegionRepository repo) {
            super(repo, "Región");
        }
    }

    @RestController
    @RequestMapping("/api/categorias")
    @Tag(name = "Catálogos")
    public static class CategoriaController extends LecturaController<CategoriaGramatical> {
        public CategoriaController(CategoriaGramaticalRepository repo) {
            super(repo, "Categoría gramatical");
        }
    }

    @RestController
    @RequestMapping("/api/datos-culturales")
    @Tag(name = "Catálogos")
    public static class DatoCulturalController extends LecturaController<DatoCultural> {
        public DatoCulturalController(DatoCulturalRepository repo) {
            super(repo, "Dato cultural");
        }
    }
}
