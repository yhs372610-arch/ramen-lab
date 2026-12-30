package com.example.flutter_project_server.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

@Entity
@Table(name = "comments")
@Getter
@Setter
public class Comment {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @Column(name = "recipe_id", nullable = false)
    private Long recipeId;
    @Column(name = "member_id", nullable = false)
    private Long memberId;
    @Column(nullable = false, length = 50)
    private String author;
    @Column(nullable = false, length = 500)
    private String content;
}
