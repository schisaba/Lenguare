package co.edu.unal.lenguare.web;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class ConfiguracionWeb implements WebMvcConfigurer {

    private final ControlAcceso controlAcceso;

    public ConfiguracionWeb(ControlAcceso controlAcceso) {
        this.controlAcceso = controlAcceso;
    }

    /** Las contraseñas se guardan con BCrypt (columna Usuario.clave_hash). */
    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(controlAcceso).addPathPatterns("/api/**");
    }
}
