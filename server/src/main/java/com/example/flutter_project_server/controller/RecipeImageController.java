package com.example.flutter_project_server.controller;

import com.example.flutter_project_server.service.RecipeImageStore;
import com.example.flutter_project_server.service.RecipeService;
import lombok.RequiredArgsConstructor;
import org.springframework.http.CacheControl;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import java.security.Principal;

@RestController
@RequestMapping("/api/recipes/{id}/image")
@RequiredArgsConstructor
public class RecipeImageController {
    private final RecipeService recipes;
    private final RecipeImageStore images;

    @GetMapping
    public ResponseEntity<byte[]> image(@PathVariable("id") Long id) {
        byte[] data = images.read(recipes.findById(id).getImageKey());
        return ResponseEntity.ok().contentType(MediaType.IMAGE_JPEG)
                .cacheControl(CacheControl.noStore()).body(data);
    }

    @PutMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<Void> upload(@PathVariable("id") Long id,
            @RequestParam("file") MultipartFile file, Principal principal) {
        recipes.replaceImage(id, principal.getName(), file);
        return ResponseEntity.noContent().build();
    }

    @DeleteMapping
    public ResponseEntity<Void> delete(@PathVariable("id") Long id, Principal principal) {
        recipes.deleteImage(id, principal.getName());
        return ResponseEntity.noContent().build();
    }
}
