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

/** Controladores CRUD simples de las tablas de catálogo. */
public final class CatalogoControllers {

    private CatalogoControllers() {
    }

    @RestController
    @RequestMapping("/api/regiones")
    @Tag(name = "Regiones")
    public static class RegionController extends CrudController<Region> {
        public RegionController(RegionRepository repo) {
            super(repo, "Región");
        }

        @Override
        protected Integer obtenerId(Region e) {
            return e.getIdRegion();
        }

        @Override
        protected void asignarId(Region e, Integer id) {
            e.setIdRegion(id);
        }
    }

    @RestController
    @RequestMapping("/api/categorias")
    @Tag(name = "Categorías gramaticales")
    public static class CategoriaController extends CrudController<CategoriaGramatical> {
        public CategoriaController(CategoriaGramaticalRepository repo) {
            super(repo, "Categoría gramatical");
        }

        @Override
        protected Integer obtenerId(CategoriaGramatical e) {
            return e.getIdCategoria();
        }

        @Override
        protected void asignarId(CategoriaGramatical e, Integer id) {
            e.setIdCategoria(id);
        }
    }

    @RestController
    @RequestMapping("/api/datos-culturales")
    @Tag(name = "Datos culturales")
    public static class DatoCulturalController extends CrudController<DatoCultural> {
        public DatoCulturalController(DatoCulturalRepository repo) {
            super(repo, "Dato cultural");
        }

        @Override
        protected Integer obtenerId(DatoCultural e) {
            return e.getIdDato();
        }

        @Override
        protected void asignarId(DatoCultural e, Integer id) {
            e.setIdDato(id);
        }
    }
}
