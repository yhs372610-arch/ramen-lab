package com.example.flutter_project_server.service;

import com.example.flutter_project_server.dto.RecipeRequest;
import com.example.flutter_project_server.entity.Recipe;
import com.example.flutter_project_server.repository.RecipeRepository;

import lombok.RequiredArgsConstructor;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

@Service
@RequiredArgsConstructor
public class RecipeService {

    private final RecipeRepository recipeRepository;

    // 전체 조회
    public List<Recipe> findAll() {

        return recipeRepository.findAll();
    }

    // 상세 조회
    public Recipe findById(Long id) {

        return recipeRepository.findById(id)
                .orElseThrow(() ->
                        new ResponseStatusException(
                                HttpStatus.NOT_FOUND,
                                "레시피가 존재하지 않습니다."
                        )
                );
    }

    // 등록
    public Recipe create(RecipeRequest request) {

        validateRequest(request);

        Recipe recipe = new Recipe();

        recipe.setTitle(request.getTitle().trim());
        recipe.setAuthor(request.getAuthor().trim());
        recipe.setDescription(request.getDescription().trim());
        recipe.setCookingTime(request.getCookingTime());

        return recipeRepository.save(recipe);
    }

    // 수정
    @Transactional
    public Recipe update(Long id, RecipeRequest request) {

        validateRequest(request);

        Recipe recipe = findById(id);

        recipe.setTitle(request.getTitle().trim());
        recipe.setAuthor(request.getAuthor().trim());
        recipe.setDescription(request.getDescription().trim());
        recipe.setCookingTime(request.getCookingTime());

        return recipeRepository.save(recipe);
    }

    // 삭제
    @Transactional
    public void delete(Long id) {

        Recipe recipe = findById(id);

        recipeRepository.delete(recipe);
    }

    // 입력값 검증
    private void validateRequest(RecipeRequest request) {

        if (request.getTitle() == null ||
                request.getTitle().isBlank()) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "제목을 입력해 주세요."
            );
        }

        if (request.getTitle().trim().length() > 120) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "제목은 120자 이하여야 합니다."
            );
        }

        if (request.getAuthor() == null ||
                request.getAuthor().isBlank()) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "작성자를 입력해 주세요."
            );
        }

        if (request.getAuthor().trim().length() > 50) {
            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "작성자는 50자 이하여야 합니다."
            );
        }

        if (request.getDescription() == null ||
                request.getDescription().isBlank()) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "설명을 입력해 주세요."
            );
        }

        if (request.getCookingTime() == null ||
                request.getCookingTime() <= 0) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "조리 시간은 1분 이상이어야 합니다."
            );
        }
    }
}
