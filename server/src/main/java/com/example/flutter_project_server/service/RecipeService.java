package com.example.flutter_project_server.service;

import com.example.flutter_project_server.dto.RecipeRequest;
import com.example.flutter_project_server.entity.Recipe;
import com.example.flutter_project_server.repository.RecipeRepository;

import com.example.flutter_project_server.entity.RecipeLike;
import com.example.flutter_project_server.repository.RecipeLikeRepository;
import lombok.RequiredArgsConstructor;

import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;

@Service
@RequiredArgsConstructor
public class RecipeService {

    private final RecipeRepository recipeRepository;
    private final MemberService memberService;
    private final RecipeImageStore images;
    private final RecipeLikeRepository likeRepository;

    // 전체 조회
    public List<Recipe> findAll(String username, String query) {
        String keyword = query.trim();
        List<Recipe> recipes = keyword.isEmpty() ? recipeRepository.findAll()
                : recipeRepository.findByTitleContainingIgnoreCaseOrAuthorContainingIgnoreCase(keyword, keyword);
        if (username != null) {
            Long memberId = memberService.findProfile(username).getId();
            List<RecipeLike> mine = likeRepository.findByMemberId(memberId);
            for (Recipe recipe : recipes) {
                for (RecipeLike like : mine) {
                    if (like.getRecipeId().equals(recipe.getId())) {
                        recipe.setLikedByMe(true);
                        break;
                    }
                }
            }
        }
        return recipes;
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

    public Recipe detail(Long id, String username) {
        Recipe recipe = findById(id);
        if (username != null) {
            Long memberId = memberService.findProfile(username).getId();
            recipe.setLikedByMe(likeRepository.existsByRecipeIdAndMemberId(id, memberId));
        }
        return recipe;
    }

    @Transactional
    public void changeLike(Long id, String username, boolean liked) {
        // 좋아요 행을 추가하면 외래키 때문에 레시피 행에 공유 잠금이 걸린다. 이후 합계를 바꾸려는
        // 요청끼리 서로를 기다려 교착 상태가 되므로, 처음부터 쓰기 잠금을 얻어 순서대로 처리한다.
        recipeRepository.findForUpdate(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        Long memberId = memberService.findProfile(username).getId();
        // 실제로 행이 추가되거나 삭제될 때만 개수를 변경한다.
        if (liked) {
            if (likeRepository.existsByRecipeIdAndMemberId(id, memberId)) return;
            RecipeLike like = new RecipeLike();
            like.setMemberId(memberId);
            like.setRecipeId(id);
            try {
                likeRepository.saveAndFlush(like);
            } catch (org.springframework.dao.DataIntegrityViolationException ex) {
                throw new ResponseStatusException(HttpStatus.CONFLICT, "좋아요 상태를 다시 확인해 주세요.");
            }
            recipeRepository.changeLikes(id, 1);
        } else if (likeRepository.removeLike(id, memberId) == 1) {
            recipeRepository.changeLikes(id, -1);
        }
    }

    // 등록
    public Recipe create(RecipeRequest request, String username) {

        validateRequest(request);

        Recipe recipe = new Recipe();

        recipe.setTitle(request.getTitle().trim());
        // 세션에서 확인한 회원의 ID와 닉네임만 저장한다.
        var member = memberService.findProfile(username);
        recipe.setMemberId(member.getId());
        recipe.setAuthor(member.getNickname());
        recipe.setDescription(request.getDescription().trim());
        recipe.setCookingTime(request.getCookingTime());

        return recipeRepository.save(recipe);
    }

    // 수정
    @Transactional
    public Recipe update(Long id, RecipeRequest request, String username) {

        validateRequest(request);

        Recipe recipe = ownedRecipe(id, username);

        recipe.setTitle(request.getTitle().trim());
        recipe.setDescription(request.getDescription().trim());
        recipe.setCookingTime(request.getCookingTime());

        return recipeRepository.save(recipe);
    }

    // 삭제
    @Transactional
    public void delete(Long id, String username) {

        Recipe recipe = ownedRecipe(id, username);

        images.onCompletion(recipe.getImageKey(), null);
        recipeRepository.delete(recipe);
    }

    @Transactional
    public void replaceImage(Long id, String username, MultipartFile file) {
        Recipe recipe = ownedRecipe(id, username);
        String newKey = images.store(file);
        images.onCompletion(recipe.getImageKey(), newKey);
        recipe.setImageKey(newKey);
        recipeRepository.save(recipe);
    }

    @Transactional
    public void deleteImage(Long id, String username) {
        Recipe recipe = ownedRecipe(id, username);
        images.onCompletion(recipe.getImageKey(), null);
        recipe.setImageKey(null);
        recipeRepository.save(recipe);
    }

    private Recipe ownedRecipe(Long id, String username) {
        Recipe recipe = recipeRepository.findForUpdate(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        // 닉네임은 중복될 수 있으므로 회원 PK로 비교한다.
        if (!recipe.getMemberId().equals(memberService.findProfile(username).getId())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "작성자만 변경할 수 있습니다.");
        }
        return recipe;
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

        if (request.getDescription() == null ||
                request.getDescription().isBlank() || request.getDescription().length() > 10000) {

            throw new ResponseStatusException(
                    HttpStatus.BAD_REQUEST,
                    "설명은 1~10000자로 입력해 주세요."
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
