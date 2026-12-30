package com.example.flutter_project_server.controller;

import com.example.flutter_project_server.dto.CommentRequest;
import com.example.flutter_project_server.entity.Comment;
import com.example.flutter_project_server.service.CommentService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import java.security.Principal;
import java.util.List;

@RestController
@RequestMapping("/api/recipes/{recipeId}/comments")
@RequiredArgsConstructor
public class CommentController {
    private final CommentService service;

    @GetMapping
    public List<Comment> list(@PathVariable("recipeId") Long recipeId) {
        return service.list(recipeId);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public Comment create(@PathVariable("recipeId") Long recipeId, Principal principal,
                          @RequestBody CommentRequest request) {
        return service.create(recipeId, principal.getName(), request);
    }

    @PutMapping("/{id}")
    public Comment update(@PathVariable("recipeId") Long recipeId, @PathVariable("id") Long id,
                          Principal principal, @RequestBody CommentRequest request) {
        return service.update(recipeId, id, principal.getName(), request);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@PathVariable("recipeId") Long recipeId, @PathVariable("id") Long id,
                       Principal principal) {
        service.delete(recipeId, id, principal.getName());
    }
}
