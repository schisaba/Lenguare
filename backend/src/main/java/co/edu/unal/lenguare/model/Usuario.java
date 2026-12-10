package co.edu.unal.lenguare.model;

import jakarta.persistence.*;
import lombok.Getter;
import org.hibernate.annotations.Immutable;

import java.time.LocalDate;

/**
 * Usuario de la web, leído desde la vista vw_usuarios: no incluye la
 * contraseña. El usuario de MySQL del backend no tiene permiso sobre la
 * tabla Usuario; las cuentas se crean, cambian y validan con
 * sp_registrar_usuario, sp_actualizar_usuario y sp_iniciar_sesion.
 */
@Entity
@Immutable
@Table(name = "vw_usuarios")
@Getter
public class Usuario {

    @Id
    @Column(name = "id_usuario")
    private Integer idUsuario;

    @Column(name = "nombre")
    private String nombre;

    @Column(name = "correo")
    private String correo;

    @Column(name = "rol")
    private String rol;

    @Column(name = "fecha_registro")
    private LocalDate fechaRegistro;
}
