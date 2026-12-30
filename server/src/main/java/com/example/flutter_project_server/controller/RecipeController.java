package com.example.flutter_project_server.controller;


import com.example.flutter_project_server.dto.RecipeRequest;
import com.example.flutter_project_server.entity.Recipe;
import com.example.flutter_project_server.service.RecipeService;

import lombok.RequiredArgsConstructor;

import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.security.Principal;

@RestController
@RequestMapping("/api/recipes")
@RequiredArgsConstructor
public class RecipeController {

    private final RecipeService recipeService;

    // 전체 조회
    @GetMapping
    public List<Recipe> findAll(Principal principal, @RequestParam(name = "q", defaultValue = "") String query) {

        return recipeService.findAll(principal == null ? null : principal.getName(), query);
    }

    // 상세 조회
    @GetMapping("/{id}")
    public Recipe findById(@PathVariable("id") Long id, Principal principal) {

        return recipeService.detail(id, principal == null ? null : principal.getName());
    }

    // 등록
    @PostMapping
    public ResponseEntity<Recipe> create(
            @RequestBody RecipeRequest request, Principal principal
    ) {

        Recipe recipe = recipeService.create(request, principal.getName());

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(recipe);
    }

    // 수정
    @PutMapping("/{id}")
    public Recipe update(
            @PathVariable("id") Long id,
            @RequestBody RecipeRequest request, Principal principal
    ) {

        return recipeService.update(id, request, principal.getName());
    }

    // 삭제
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> delete(
            @PathVariable("id") Long id, Principal principal
    ) {

        recipeService.delete(id, principal.getName());

        return ResponseEntity.noContent().build();
    }

    @PutMapping("/{id}/like")
    public ResponseEntity<Void> like(@PathVariable("id") Long id, Principal principal) {
        recipeService.changeLike(id, principal.getName(), true);
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping("/{id}/like")
    public ResponseEntity<Void> unlike(@PathVariable("id") Long id, Principal principal) {
        recipeService.changeLike(id, principal.getName(), false);
        return ResponseEntity.noContent().build();
    }
}
