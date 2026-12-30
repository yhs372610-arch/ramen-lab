package com.example.flutter_project_server.entity;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

@Entity
@Table(name = "recipe_likes", uniqueConstraints = @UniqueConstraint(columnNames = {"recipe_id", "member_id"}))
@Getter
@Setter
public class RecipeLike {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "recipe_id", nullable = false)
    private Long recipeId;

    @Column(name = "member_id", nullable = false)
    private Long memberId;
}
