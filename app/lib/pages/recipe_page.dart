import 'package:flutter/material.dart';

import '../models/member.dart';
import '../models/recipe.dart';
import '../models/recipe_request.dart';

import '../services/recipe_service.dart';
import '../services/auth_service.dart';

import '../widgets/recipe_card.dart';
import '../widgets/recipe_form_dialog.dart';

import 'recipe_detail_page.dart';

class RecipePage extends StatefulWidget {
  final Member member;

  final Future<void> Function() onLogout;

  const RecipePage({super.key, required this.member, required this.onLogout});

  @override
  State<RecipePage> createState() => _RecipePageState();
}

class _RecipePageState extends State<RecipePage> {
  final RecipeService _recipeService = RecipeService();

  late Future<List<Recipe>> _recipesFuture;

  final _searchController = TextEditingController();
  String _searchQuery = '';

  bool _isSaving = false;

  bool _isLoggingOut = false;

  bool get _isBusy => _isSaving || _isLoggingOut;

  // 처음 화면 실행
  @override
  void initState() {
    super.initState();

    _recipesFuture = _recipeService.fetchRecipes(query: _searchQuery);
  }

  // 메시지 출력
  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  // 레시피 새로고침
  void _reloadRecipes() {
    if (_isBusy) return;

    setState(() {
      _recipesFuture = _recipeService.fetchRecipes(query: _searchQuery);
    });
  }

  // 공통 데이터 변경 함수
  Future<bool> _runMutation(
    Future<void> Function() operation, {
    String? successMessage,
  }) async {
    if (_isBusy) return false;

    setState(() {
      _isSaving = true;
    });

    bool changed = false;

    try {
      await operation();

      changed = true;

      if (!mounted) return false;

      final future = _recipeService.fetchRecipes(query: _searchQuery);

      setState(() {
        _recipesFuture = future;
      });

      await future;

      if (!mounted) return false;

      if (successMessage != null) {
        _showMessage(successMessage);
      }
      return true;
    } catch (e) {
      if (!mounted) return false;

      _showMessage(
        changed ? '변경은 완료됐지만 목록을 불러오지 못했습니다.' : AuthService.errorMessage(e),
      );
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  // 레시피 등록 및 수정
  Future<void> _showRecipeForm({Recipe? recipe}) async {
    if (_isBusy) return;

    final request = await showDialog<RecipeRequest>(
      context: context,

      builder: (context) {
        return RecipeFormDialog(recipe: recipe);
      },
    );

    if (!mounted || request == null) return;

    bool savedAll = false;
    final refreshed = await _runMutation(() async {
      final saved = recipe == null
          ? await _recipeService.createRecipe(request)
          : await _recipeService.updateRecipe(recipe.id, request);
      // 글이 이미 저장됐으므로 사진 실패 시 글 등록을 반복하지 않는다.
      while (mounted) {
        try {
          await _recipeService.savePhoto(saved.id, request);
          break;
        } catch (error) {
          if (!mounted) return;
          final retry = await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('레시피는 저장됐습니다'),
              content: Text(
                '사진 변경을 확인하지 못했습니다. ${AuthService.errorMessage(error)}',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('목록 확인'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('사진만 다시 시도'),
                ),
              ],
            ),
          );
          if (retry != true) {
            return;
          }
        }
      }
      savedAll = true;
    });
    if (mounted && refreshed && savedAll) {
      _showMessage(recipe == null ? '레시피가 등록되었습니다.' : '레시피가 수정되었습니다.');
    }
  }

  // 레시피 삭제
  Future<void> _deleteRecipe(Recipe recipe) async {
    if (_isBusy) return;

    final confirmed = await showDialog<bool>(
      context: context,

      builder: (context) {
        return AlertDialog(
          title: const Text('레시피 삭제'),

          content: Text(
            '${recipe.title}을 삭제하시겠습니까? 연결된 사진, 좋아요와 댓글도 함께 삭제됩니다.',
          ),

          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },

              child: const Text('취소'),
            ),

            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },

              child: const Text('삭제', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (!mounted || confirmed != true) return;

    await _runMutation(() async {
      await _recipeService.deleteRecipe(recipe.id);
    }, successMessage: '레시피가 삭제되었습니다.');
  }

  // 좋아요 등록 및 취소
  Future<void> _toggleLike(Recipe recipe) async {
    await _runMutation(() async {
      if (recipe.likedByMe) {
        await _recipeService.unlikeRecipe(recipe.id);
      } else {
        await _recipeService.likeRecipe(recipe.id);
      }
    });
  }

  // 상세 페이지 이동
  void _openDetail(Recipe recipe) {
    Navigator.push(
      context,

      MaterialPageRoute(
        builder: (context) =>
            RecipeDetailPage(recipe: recipe, memberId: widget.member.id),
      ),
    );
  }

  // 로그아웃
  Future<void> _handleLogout() async {
    if (_isBusy) return;

    setState(() {
      _isLoggingOut = true;
    });

    try {
      await widget.onLogout();
    } catch (e) {
      if (!mounted) return;

      _showMessage(AuthService.errorMessage(e));
    } finally {
      if (mounted) {
        setState(() {
          _isLoggingOut = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _recipeService.dispose();

    super.dispose();
  }

  void _search(String value) {
    setState(() {
      _searchQuery = value.trim();
      _recipesFuture = _recipeService.fetchRecipes(query: _searchQuery);
    });
  }

  Widget _card(Recipe recipe) {
    final isOwner = recipe.memberId == widget.member.id;
    return RecipeCard(
      recipe: recipe,
      isLiked: recipe.likedByMe,
      likeCount: recipe.likes,
      onTap: () => _openDetail(recipe),
      onLike: () => _toggleLike(recipe),
      onEdit: isOwner && !_isBusy
          ? () => _showRecipeForm(recipe: recipe)
          : null,
      onDelete: isOwner && !_isBusy ? () => _deleteRecipe(recipe) : null,
    );
  }

  Widget _list(BuildContext context, AsyncSnapshot<List<Recipe>> snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(child: CircularProgressIndicator());
    }
    if (snapshot.hasError) {
      return Center(
        child: TextButton.icon(
          onPressed: _isBusy ? null : _reloadRecipes,
          icon: const Icon(Icons.refresh),
          label: const Text('목록을 불러오지 못했습니다. 다시 시도'),
        ),
      );
    }
    final recipes = snapshot.data ?? [];
    // 한 줄에 들어갈 카드 수만 바꾸고 같은 카드와 버튼을 사용한다.
    final width = MediaQuery.sizeOf(context).width;
    final columns = width >= 1080
        ? 3
        : width >= 720
        ? 2
        : 1;
    final rows = (recipes.length + columns - 1) ~/ columns;
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 96),
      itemCount: 1 + rows,
      itemBuilder: (context, row) {
        if (row == 0) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 22, bottom: 14),
                child: Row(
                  children: [
                    Text(
                      _searchQuery.isEmpty ? '레시피 둘러보기' : '검색 결과',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: _ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${recipes.length}개',
                      style: const TextStyle(
                        color: _orange,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (recipes.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 36),
                  child: Text(
                    _searchQuery.isEmpty
                        ? '첫 레시피를 등록해 보세요.'
                        : '일치하는 레시피가 없습니다.',
                  ),
                ),
            ],
          );
        }
        final first = (row - 1) * columns;
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < columns; i++) ...[
                if (i > 0) const SizedBox(width: 16),
                Expanded(
                  child: first + i < recipes.length
                      ? _card(recipes[first + i])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  static const _ink = Color(0xFF30251F);
  static const _orange = Color(0xFFC2410C);

  @override
  Widget build(BuildContext context) {
    final compact =
        MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom <
        520;
    // 테마 범위를 메인 화면 안으로 한정한다.
    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _orange,
          primary: _orange,
          surface: Colors.white,
          onSurface: _ink,
        ),
      ),
      child: Scaffold(
        backgroundColor: const Color(0xFFFFF8F0),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Column(
                  children: [
                    if (MediaQuery.viewInsetsOf(context).bottom == 0 ||
                        !compact) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          const Icon(
                            Icons.ramen_dining_rounded,
                            color: Color(0xFFF26616),
                            size: 32,
                          ),
                          const SizedBox(width: 7),
                          const Expanded(
                            child: Text(
                              '면연구소',
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w900,
                                letterSpacing: -1,
                                color: _ink,
                              ),
                            ),
                          ),
                          IconButton(
                            tooltip: '새로고침',
                            onPressed: _isBusy ? null : _reloadRecipes,
                            icon: const Icon(
                              Icons.refresh_rounded,
                              color: _ink,
                            ),
                          ),
                          IconButton(
                            tooltip: '로그아웃',
                            onPressed: _isBusy ? null : _handleLogout,
                            icon: const Icon(Icons.logout_rounded, color: _ink),
                          ),
                        ],
                      ),
                    ],
                    if (!compact) ...[
                      const SizedBox(height: 12),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          '${widget.member.nickname}님, 오늘은 어떤 라면을 만들까요?',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: _ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ] else
                      const SizedBox(height: 8),
                    TextField(
                      controller: _searchController,
                      onChanged: _search,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: '레시피 또는 작성자 검색',
                        hintStyle: const TextStyle(
                          color: Color(0xFF82756A),
                          fontSize: 15,
                        ),
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: _orange,
                        ),
                        suffixIcon: _searchController.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: '검색어 지우기',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _searchController.clear();
                                  _search('');
                                },
                              ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 14,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(
                            color: Color(0xFFEADDD1),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: const BorderSide(color: _orange),
                        ),
                      ),
                    ),
                    if (_isBusy) const LinearProgressIndicator(),
                    Expanded(
                      child: FutureBuilder<List<Recipe>>(
                        future: _recipesFuture,
                        builder: _list,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _isBusy ? null : () => _showRecipeForm(),
          backgroundColor: _orange,
          foregroundColor: Colors.white,
          elevation: 2,
          shape: const StadiumBorder(),
          icon: const Icon(Icons.add),
          label: const Text(
            '레시피 등록',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }
}
