package co.edu.unal.lenguare.model;

import com.fasterxml.jackson.annotation.JsonIgnore;
import com.fasterxml.jackson.annotation.JsonProperty;
import jakarta.persistence.*;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Getter;
import lombok.Setter;

import java.time.LocalDate;

/**
 * Si fechaRegistro llega vacía, el trigger trg_usuario_bi pone la fecha actual.
 * La contraseña nunca se devuelve: solo se recibe en "clave" y se guarda cifrada.
 */
@Entity
@Table(name = "Usuario")
@Getter
@Setter
public class Usuario {

    public static final String LECTOR = "lector";
    public static final String EDITOR = "editor";
    public static final String ADMIN = "admin";

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "id_usuario")
    private Integer idUsuario;

    @NotBlank
    @Size(max = 100)
    @Column(name = "nombre", nullable = false)
    private String nombre;

    @NotBlank
    @Email
    @Size(max = 150)
    @Column(name = "correo", nullable = false, unique = true)
    private String correo;

    @JsonIgnore
    @Column(name = "clave_hash", nullable = false)
    private String claveHash;

    @Pattern(regexp = "lector|editor|admin")
    @Column(name = "rol", nullable = false)
    private String rol = LECTOR;

    @Column(name = "fecha_registro")
    private LocalDate fechaRegistro;

    /** Contraseña en texto plano: solo de entrada, no se guarda ni se devuelve. */
    @Transient
    @JsonProperty(access = JsonProperty.Access.WRITE_ONLY)
    @Size(min = 8, max = 72)
    private String clave;
}
