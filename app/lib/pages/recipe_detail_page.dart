import 'package:flutter/material.dart';

import '../widgets/recipe_image.dart';
import '../widgets/recipe_description.dart';
import '../models/comment.dart';
import '../models/recipe.dart';
import '../services/auth_service.dart';
import '../services/recipe_service.dart';

class RecipeDetailPage extends StatefulWidget {
  final Recipe recipe;
  final int memberId;
  const RecipeDetailPage({
    super.key,
    required this.recipe,
    required this.memberId,
  });

  @override
  State<RecipeDetailPage> createState() => _RecipeDetailPageState();
}

class _RecipeDetailPageState extends State<RecipeDetailPage> {
  final _service = RecipeService();
  late Future<List<Comment>> _comments;
  late Future<Recipe> _detail;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _detail = _service.fetchRecipe(widget.recipe.id);
    _comments = _service.fetchComments(widget.recipe.id);
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  Future<void> _change(Future<void> Function() action) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await action();
      // 저장에 성공한 뒤 DB의 최신 목록을 다시 읽는다.
      if (mounted) {
        setState(() => _comments = _service.fetchComments(widget.recipe.id));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AuthService.errorMessage(e))));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _edit([Comment? comment]) async {
    final key = GlobalKey<FormState>();
    String text = comment?.content ?? '';
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        scrollable: true,
        title: Text(comment == null ? '댓글 작성' : '댓글 수정'),
        content: Form(
          key: key,
          child: TextFormField(
            initialValue: text,
            autofocus: true,
            maxLength: 500,
            maxLines: 4,
            decoration: const InputDecoration(hintText: '레시피에 대한 의견을 남겨 주세요.'),
            onChanged: (value) => text = value,
            validator: (value) =>
                text.trim().isEmpty || text.trim().length > 500
                ? '1~500자로 입력하세요.'
                : null,
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _orange),
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _orange),
            onPressed: () {
              if (key.currentState!.validate()) {
                Navigator.pop(context, text.trim());
              }
            },
            child: const Text('저장'),
          ),
        ],
      ),
    );
    if (mounted && result != null) {
      await _change(
        () => _service.saveComment(widget.recipe.id, result, id: comment?.id),
      );
    }
  }

  Future<void> _delete(Comment comment) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('댓글을 삭제하시겠습니까?'),
        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _orange),
            onPressed: () => Navigator.pop(context),
            child: const Text('취소'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _orange),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      await _change(() => _service.deleteComment(widget.recipe.id, comment.id));
    }
  }

  static const _cream = Color(0xFFFFF8F0);
  static const _ink = Color(0xFF30251F);
  static const _orange = Color(0xFFC2410C);

  Widget _summary(Recipe recipe) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 목록과 같은 시연용 사진과 대체 이미지를 사용한다.
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: RecipeImage(title: recipe.title, imageUrl: recipe.imageUrl),
        ),
        const SizedBox(height: 16),
        Text(
          recipe.title,
          style: const TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: _ink,
          ),
        ),
        const SizedBox(height: 9),
        DefaultTextStyle(
          style: const TextStyle(color: Color(0xFF74665D), fontSize: 14),
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text(recipe.author, semanticsLabel: '작성자 ${recipe.author}'),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 17,
                    color: Color(0xFF74665D),
                  ),
                  const SizedBox(width: 4),
                  Text('${recipe.cookingTime}분'),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    recipe.likedByMe
                        ? Icons.favorite
                        : Icons.favorite_border_rounded,
                    size: 18,
                    color: _orange,
                  ),
                  const SizedBox(width: 4),
                  Text('좋아요 ${recipe.likes}'),
                ],
              ),
            ],
          ),
        ),
        const Divider(height: 36, color: Color(0xFFEADDD1)),
        RecipeDescription(description: recipe.description),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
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
        backgroundColor: _cream,
        appBar: AppBar(
          title: const Text(
            '면연구소',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          centerTitle: true,
          foregroundColor: _ink,
          backgroundColor: _cream,
          scrolledUnderElevation: 0,
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                children: [
                  FutureBuilder<Recipe>(
                    future: _detail,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return TextButton(
                          onPressed: () => setState(
                            () => _detail = _service.fetchRecipe(
                              widget.recipe.id,
                            ),
                          ),
                          child: Text(
                            '${AuthService.errorMessage(snapshot.error!)} 다시 시도',
                          ),
                        );
                      }
                      return _summary(snapshot.data ?? widget.recipe);
                    },
                  ),
                  const Divider(height: 36, color: Color(0xFFEADDD1)),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          '댓글',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      FilledButton.icon(
                        onPressed: _saving ? null : () => _edit(),
                        icon: const Icon(Icons.edit_outlined, size: 16),
                        label: const Text('댓글 작성'),
                      ),
                    ],
                  ),
                  FutureBuilder<List<Comment>>(
                    future: _comments,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return TextButton(
                          onPressed: () => setState(
                            () => _comments = _service.fetchComments(
                              widget.recipe.id,
                            ),
                          ),
                          child: Text(
                            '${AuthService.errorMessage(snapshot.error!)} 다시 시도',
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const LinearProgressIndicator();
                      }
                      final comments = snapshot.data!;
                      if (comments.isEmpty) {
                        return const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Text(
                            '아직 댓글이 없습니다.',
                            style: TextStyle(color: Color(0xFF74665D)),
                          ),
                        );
                      }
                      return Column(
                        children: [
                          for (final comment in comments)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(comment.author),
                              subtitle: Text(comment.content),
                              trailing: comment.memberId != widget.memberId
                                  ? null
                                  : Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          tooltip: '댓글 수정',
                                          onPressed: _saving
                                              ? null
                                              : () => _edit(comment),
                                          icon: const Icon(Icons.edit_outlined),
                                        ),
                                        IconButton(
                                          tooltip: '댓글 삭제',
                                          onPressed: _saving
                                              ? null
                                              : () => _delete(comment),
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                        ],
                      );
                    },
                  ),
                  TextButton(
                    style: TextButton.styleFrom(foregroundColor: _orange),
                    onPressed: () => Navigator.pop(context),
                    child: const Text('목록으로 돌아가기'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
