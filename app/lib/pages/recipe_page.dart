import 'package:flutter/material.dart';
import 'package:dio/dio.dart';

import '../models/recipe.dart';
import '../models/recipe_request.dart';
import '../services/recipe_service.dart';
import '../widgets/recipe_card.dart';
import '../widgets/recipe_form_dialog.dart';

import 'recipe_detail_page.dart';

class RecipePage extends StatefulWidget {
  const RecipePage({super.key});

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {

  // 1. API 통신 객체
  final RecipeService _recipeService = RecipeService();

  // 2. 서버에서 가져올 레시피 데이터
  late Future<List<Recipe>> _recipesFuture;

  String _searchQuery = '';

  bool _isSaving = false;

  // 로그인 구현 전까지 사용할 임시 좋아요 상태
  final Set<int> _likedRecipeIds = {};

  // 3. 앱이 시작될 때 데이터 조회
  @override
  void initState() {
    super.initState();

    _recipesFuture = _recipeService.fetchRecipes();
  }

  // 4. 목록 새로고침
  void _reloadRecipes() {
    setState(() {
      _recipesFuture = _recipeService.fetchRecipes();
    });
  }

  // 5. 메시지 출력
  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  // 6. 오류 메시지 처리
  String _errorMessage(Object error) {
    if (error is DioException) {
      final statusCode = error.response?.statusCode;

      if (statusCode == 400) {
        return '입력값을 확인해 주세요.';
      }

      if (statusCode == 404) {
        return '레시피가 존재하지 않습니다.';
      }

      if (statusCode == 500) {
        return '서버에서 오류가 발생했습니다.';
      }

      if (statusCode != null) {
        return '서버 요청 실패: HTTP $statusCode';
      }

      return '서버에 연결할 수 없습니다. 연결 상태를 확인하세요.';
    }

    return '데이터 처리 중 오류가 발생했습니다.';
  }

  // 7. 등록, 수정, 삭제 공통 처리
  Future<void> _runMutation(
    Future<void> Function() operation,
    String successMessage, {
    int? deletedId,
  }) async {

    if (_isSaving) return;

    setState(() {
      _isSaving = true;
    });

    try {
      await operation();

      if (!mounted) return;

      setState(() {
        if (deletedId != null) {
          _likedRecipeIds.remove(deletedId);
        }

        // 변경된 서버 데이터 다시 조회
        _recipesFuture = _recipeService.fetchRecipes();
      });

      _showMessage(successMessage);

    } catch (error) {

      if (!mounted) return;

      _showMessage(_errorMessage(error));

    } finally {

      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // 8. 등록 및 수정 Dialog
  Future<void> _showRecipeDialog({
    Recipe? recipe,
  }) async {

    if (_isSaving) return;

    final request = await showDialog<RecipeRequest>(
      context: context,

      builder: (dialogContext) {
        return RecipeFormDialog(
          recipe: recipe,
        );
      },
    );

    if (!mounted || request == null) return;

    if (recipe == null) {

      // 등록
      await _runMutation(
        () => _recipeService.createRecipe(request),
        '레시피가 등록되었습니다.',
      );

    } else {

      // 수정
      await _runMutation(
        () => _recipeService.updateRecipe(
          recipe.id,
          request,
        ),
        '레시피가 수정되었습니다.',
      );
    }
  }

  // 9. 삭제 Dialog
  Future<void> _showDeleteDialog(Recipe recipe) async {

    if (_isSaving) return;

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('레시피 삭제'),

          content: Text(
            '${recipe.title} 레시피를 삭제하시겠습니까?',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },

              child: const Text('취소'),
            ),

            ElevatedButton(
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },

              child: const Text('삭제'),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    await _runMutation(
      () => _recipeService.deleteRecipe(recipe.id),
      '레시피가 삭제되었습니다.',
      deletedId: recipe.id,
    );
  }

  // 10. 좋아요 (현재는 임시 상태)
  void _toggleLike(Recipe recipe) {
    setState(() {
      if (_likedRecipeIds.contains(recipe.id)) {
        _likedRecipeIds.remove(recipe.id);
      } else {
        _likedRecipeIds.add(recipe.id);
      }
    });
  }

  // 11. 검색
  List<Recipe> _filterRecipes(List<Recipe> recipes) {
    final query = _searchQuery.trim().toLowerCase();

    return recipes.where((recipe) {
      return recipe.title.toLowerCase().contains(query) ||
          recipe.author.toLowerCase().contains(query) ||
          recipe.description.toLowerCase().contains(query);
    }).toList();
  }

  // 12. 목록 화면 구성
  Widget _buildRecipeList(
    AsyncSnapshot<List<Recipe>> snapshot,
  ) {

    // 로딩 중
    if (snapshot.connectionState ==
        ConnectionState.waiting) {

      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    // 서버 요청 실패
    if (snapshot.hasError) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            Padding(
              padding: const EdgeInsets.all(16),

              child: Text(
                _errorMessage(snapshot.error!),
                textAlign: TextAlign.center,
              ),
            ),

            ElevatedButton(
              onPressed: _reloadRecipes,
              child: const Text('다시 시도'),
            ),
          ],
        ),
      );
    }

    // 정상적으로 데이터를 받아온 경우
    final recipes = snapshot.data ?? [];

    final filteredRecipes = _filterRecipes(recipes);

    return Column(
      children: [
        Text(
          '검색 결과: ${filteredRecipes.length}개',
        ),

        Expanded(
          child: filteredRecipes.isEmpty

              ? Center(
                  child: Text(
                    recipes.isEmpty
                        ? '등록된 레시피가 없습니다.'
                        : '검색 결과가 없습니다.',
                  ),
                )

              : ListView.builder(
                  itemCount: filteredRecipes.length,

                  itemBuilder: (context, index) {
                    final recipe = filteredRecipes[index];

                    final isLiked =
                        _likedRecipeIds.contains(recipe.id);

                    final likeCount =
                        recipe.likes + (isLiked ? 1 : 0);

                    return RecipeCard(
                      recipe: recipe,
                      isLiked: isLiked,
                      likeCount: likeCount,

                      onTap: () {
                        Navigator.push(
                          context,

                          MaterialPageRoute(
                            builder: (context) =>
                                RecipeDetailPage(
                              recipe: recipe,
                              likeCount: likeCount,
                            ),
                          ),
                        );
                      },

                      onLike: () {
                        _toggleLike(recipe);
                      },

                      onEdit: () {
                        _showRecipeDialog(recipe: recipe);
                      },

                      onDelete: () {
                        _showDeleteDialog(recipe);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }

  @override
  void dispose() {
    _recipeService.dispose();
    super.dispose();
  }

  // 13. 전체 화면 구성
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAF5EF),

      appBar: AppBar(
        title: const Text('라면연구소'),
        backgroundColor: Colors.amber,
        centerTitle: true,

        actions: [
          IconButton(
            onPressed: _isSaving ? null : _reloadRecipes,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: Column(
        children: [

          // 등록, 수정, 삭제 처리 중 표시
          if (_isSaving)
            const LinearProgressIndicator(),

          // 검색창
          Padding(
            padding: const EdgeInsets.all(16),

            child: TextField(
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },

              decoration: InputDecoration(
                hintText: '레시피 검색',
                prefixIcon: const Icon(Icons.search),

                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),

                filled: true,
                fillColor: Colors.white,
              ),
            ),
          ),

          // 서버에서 받아온 데이터 출력
          Expanded(
            child: FutureBuilder<List<Recipe>>(
              future: _recipesFuture,

              builder: (context, snapshot) {
                return _buildRecipeList(snapshot);
              },
            ),
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        onPressed: _isSaving
            ? null
            : () {
                _showRecipeDialog();
              },

        backgroundColor: Colors.amber,
        child: const Icon(Icons.add),
      ),
    );
  }
}