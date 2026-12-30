package com.example.flutter_project_server.service;

import com.example.flutter_project_server.dto.CommentRequest;
import com.example.flutter_project_server.entity.Comment;
import com.example.flutter_project_server.repository.CommentRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import java.util.List;

@Service
@RequiredArgsConstructor
public class CommentService {
    private final CommentRepository comments;
    private final RecipeService recipes;
    private final MemberService members;

    public List<Comment> list(Long recipeId) {
        recipes.findById(recipeId);
        return comments.findByRecipeIdOrderByIdAsc(recipeId);
    }

    private String content(CommentRequest request) {
        String text = request.getContent();
        if (text == null || text.isBlank() || text.trim().length() > 500) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "댓글은 1~500자로 입력하세요.");
        }
        return text.trim();
    }

    @Transactional
    public Comment create(Long recipeId, String username, CommentRequest request) {
        recipes.findById(recipeId);
        var member = members.findProfile(username);
        Comment comment = new Comment();
        comment.setRecipeId(recipeId);
        comment.setMemberId(member.getId());
        comment.setAuthor(member.getNickname());
        comment.setContent(content(request));
        return comments.save(comment);
    }

    // 다른 글에 달린 댓글이거나 다른 회원의 댓글이면 변경을 중단한다.
    private Comment owned(Long recipeId, Long id, String username) {
        Comment comment = comments.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        if (!comment.getRecipeId().equals(recipeId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND);
        }
        if (!comment.getMemberId().equals(members.findProfile(username).getId())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN);
        }
        return comment;
    }

    @Transactional
    public Comment update(Long recipeId, Long id, String username, CommentRequest request) {
        Comment comment = owned(recipeId, id, username);
        comment.setContent(content(request));
        return comments.save(comment);
    }

    @Transactional
    public void delete(Long recipeId, Long id, String username) {
        comments.delete(owned(recipeId, id, username));
    }
}
