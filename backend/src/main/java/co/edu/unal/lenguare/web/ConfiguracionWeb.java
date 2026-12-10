package co.edu.unal.lenguare.web;

import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.InterceptorRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class ConfiguracionWeb implements WebMvcConfigurer {

    private final SesionUsuario sesionUsuario;

    public ConfiguracionWeb(SesionUsuario sesionUsuario) {
        this.sesionUsuario = sesionUsuario;
    }

    @Override
    public void addInterceptors(InterceptorRegistry registry) {
        registry.addInterceptor(sesionUsuario).addPathPatterns("/api/**");
    }
}
