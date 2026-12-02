package co.edu.unal.lenguare.web;

import jakarta.validation.Valid;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;

import java.util.List;

/**
 * CRUD genérico (listar, obtener, crear, actualizar, eliminar) sobre una
 * entidad JPA. Cada controlador concreto define la ruta base.
 */
public abstract class CrudController<T> {

    protected final JpaRepository<T, Integer> repo;
    private final String nombreRecurso;

    protected CrudController(JpaRepository<T, Integer> repo, String nombreRecurso) {
        this.repo = repo;
        this.nombreRecurso = nombreRecurso;
    }

    protected abstract Integer obtenerId(T entidad);

    protected abstract void asignarId(T entidad, Integer id);

    /** Ajustes antes de guardar; idExistente es null al crear. Por defecto no hace nada. */
    protected void prepararParaGuardar(T entidad, Integer idExistente) {
    }

    @GetMapping
    public List<T> listar() {
        return repo.findAll();
    }

    @GetMapping("/{id}")
    public T obtener(@PathVariable Integer id) {
        return repo.findById(id).orElseThrow(() -> noEncontrado(id));
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public T crear(@Valid @RequestBody T entidad) {
        asignarId(entidad, null);
        prepararParaGuardar(entidad, null);
        T guardada = repo.save(entidad);
        // Se relee para devolver lo que dejaron los triggers y las relaciones completas.
        return obtener(obtenerId(guardada));
    }

    @PutMapping("/{id}")
    public T actualizar(@PathVariable Integer id, @Valid @RequestBody T entidad) {
        if (!repo.existsById(id)) {
            throw noEncontrado(id);
        }
        asignarId(entidad, id);
        prepararParaGuardar(entidad, id);
        repo.save(entidad);
        return obtener(id);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void eliminar(@PathVariable Integer id) {
        if (!repo.existsById(id)) {
            throw noEncontrado(id);
        }
        repo.deleteById(id);
    }

    protected RecursoNoEncontradoException noEncontrado(Integer id) {
        return new RecursoNoEncontradoException(nombreRecurso + " con id " + id + " no existe");
    }
}
