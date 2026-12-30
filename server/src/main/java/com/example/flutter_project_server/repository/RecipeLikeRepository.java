package com.example.flutter_project_server.repository;

import com.example.flutter_project_server.entity.RecipeLike;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface RecipeLikeRepository extends JpaRepository<RecipeLike, Long> {
    List<RecipeLike> findByMemberId(Long memberId);
    boolean existsByRecipeIdAndMemberId(Long recipeId, Long memberId);
    @org.springframework.data.jpa.repository.Modifying
    @org.springframework.data.jpa.repository.Query("delete from RecipeLike l where l.recipeId = ?1 and l.memberId = ?2")
    int removeLike(Long recipeId, Long memberId);
}
