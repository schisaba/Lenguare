package co.edu.unal.lenguare.repository;

import co.edu.unal.lenguare.model.Usuario;
import org.springframework.data.jpa.repository.JpaRepository;

/** Lee la vista vw_usuarios (sin contraseñas). */
public interface UsuarioRepository extends JpaRepository<Usuario, Integer> {
}
