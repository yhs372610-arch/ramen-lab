package com.example.flutter_project_server.dto;

import lombok.Getter;
import lombok.Setter;
import lombok.NoArgsConstructor;

@Getter
@Setter
@NoArgsConstructor
public class RecipeRequest {

    private String title;
    private String author;
    private String description;
    private Integer cookingTime;

}
