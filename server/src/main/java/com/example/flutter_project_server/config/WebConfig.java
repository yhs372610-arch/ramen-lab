package com.example.flutter_project_server.config;

import org.springframework.context.annotation.Configuration;

import org.springframework.web.servlet.config.annotation.CorsRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

@Configuration
public class WebConfig implements WebMvcConfigurer {

    @Override
    public void addCorsMappings(CorsRegistry registry) {

        registry.addMapping("/api/**")

                .allowedOrigins(
                        "http://localhost:5173",
                        "http://127.0.0.1:5173"
                )

                .allowedMethods(
                        "GET",
                        "POST",
                        "PUT",
                        "DELETE",
                        "OPTIONS"
                )

                .allowedHeaders(
                        "Content-Type",
                        "X-CSRF-TOKEN"
                )

                .allowCredentials(true);
    }
}