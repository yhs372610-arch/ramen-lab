package com.example.flutter_project_server.repository;

import com.example.flutter_project_server.entity.Recipe;
import org.springframework.data.jpa.repository.JpaRepository;

public interface RecipeRepository
        extends JpaRepository<Recipe, Long> {

}
