package co.edu.unal.lenguare.web;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;

import java.util.List;

/**
 * Lectura genérica (listar y obtener por id) de una tabla mapeada con JPA.
 * Las escrituras no pasan por aquí: cada controlador llama a su
 * procedimiento almacenado.
 */
public abstract class LecturaController<T> {

    protected final JpaRepository<T, Integer> repo;
    private final String nombreRecurso;

    protected LecturaController(JpaRepository<T, Integer> repo, String nombreRecurso) {
        this.repo = repo;
        this.nombreRecurso = nombreRecurso;
    }

    @GetMapping
    public List<T> listar() {
        return repo.findAll();
    }

    @GetMapping("/{id}")
    public T obtener(@PathVariable Integer id) {
        return repo.findById(id).orElseThrow(
                () -> new RecursoNoEncontradoException(nombreRecurso + " con id " + id + " no existe"));
    }
}
