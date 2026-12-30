package com.example.flutter_project_server.controller;


import com.example.flutter_project_server.dto.RecipeRequest;
import com.example.flutter_project_server.entity.Recipe;
import com.example.flutter_project_server.service.RecipeService;

import lombok.RequiredArgsConstructor;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@CrossOrigin(origins = {
        "http://localhost:5173",
        "http://127.0.0.1:5173"
})

@RestController
@RequestMapping("/api/recipes")
@RequiredArgsConstructor
public class RecipeController {

    private final RecipeService recipeService;

    // 전체 조회
    @GetMapping
    public List<Recipe> findAll() {

        return recipeService.findAll();
    }

    // 상세 조회
    @GetMapping("/{id}")
    public Recipe findById(@PathVariable("id") Long id) {

        return recipeService.findById(id);
    }

    // 등록
    @PostMapping
    public ResponseEntity<Recipe> create(
            @RequestBody RecipeRequest request
    ) {

        Recipe recipe = recipeService.create(request);

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(recipe);
    }

    // 수정
    @PutMapping("/{id}")
    public Recipe update(
            @PathVariable("id") Long id,
            @RequestBody RecipeRequest request
    ) {

        return recipeService.update(id, request);
    }

    // 삭제
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(
            @PathVariable("id") Long id
    ) {

        recipeService.delete(id);

        return ResponseEntity.noContent().build();
    }
}
