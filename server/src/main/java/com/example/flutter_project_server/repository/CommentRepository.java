package com.example.flutter_project_server.repository;

import com.example.flutter_project_server.entity.Comment;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface CommentRepository extends JpaRepository<Comment, Long> {
    List<Comment> findByRecipeIdOrderByIdAsc(Long recipeId);
}
