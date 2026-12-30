package com.example.flutter_project_server.repository;

import com.example.flutter_project_server.entity.Recipe;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Lock;
import jakarta.persistence.LockModeType;
import java.util.Optional;
import org.springframework.data.jpa.repository.Query;

public interface RecipeRepository
        extends JpaRepository<Recipe, Long> {
    java.util.List<Recipe> findByTitleContainingIgnoreCaseOrAuthorContainingIgnoreCase(
            String title, String author);

    // 같은 글의 사진 교체와 글 수정·삭제가 겹치면 앞선 저장이 끝날 때까지 기다린다.
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select r from Recipe r where r.id = ?1")
    Optional<Recipe> findForUpdate(Long id);

    // 서로 다른 회원이 동시에 눌러도 DB의 현재 값에 더한다.
    @Modifying
    @Query("update Recipe r set r.likes = r.likes + ?2 where r.id = ?1")
    int changeLikes(Long recipeId, int delta);

}
