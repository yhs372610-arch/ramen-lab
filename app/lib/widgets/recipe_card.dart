import 'package:flutter/material.dart';

import '../models/recipe.dart';
import 'recipe_image.dart';

class RecipeCard extends StatelessWidget {
  final Recipe recipe;

  final bool isLiked;

  final int likeCount;

  final VoidCallback onTap;

  final VoidCallback onLike;

  // 수정 및 삭제는 null 허용
  final VoidCallback? onEdit;

  final VoidCallback? onDelete;

  const RecipeCard({
    super.key,
    required this.recipe,
    required this.isLiked,
    required this.likeCount,
    required this.onTap,
    required this.onLike,

    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    const muted = Color(0xFF74665D);
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: Color(0xFFF0E6DC)),
        borderRadius: BorderRadius.circular(20),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RecipeImage(title: recipe.title, imageUrl: recipe.imageUrl),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          recipe.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF30251F),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                recipe.author,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: muted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            const Icon(
                              Icons.schedule_rounded,
                              size: 15,
                              color: muted,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${recipe.cookingTime}분',
                              style: const TextStyle(
                                fontSize: 13,
                                color: muted,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  TextButton.icon(
                    onPressed: onLike,
                    style: TextButton.styleFrom(
                      minimumSize: const Size(54, 48),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      foregroundColor: isLiked
                          ? const Color(0xFFD84334)
                          : muted,
                    ),
                    icon: Icon(
                      isLiked ? Icons.favorite : Icons.favorite_border_rounded,
                      semanticLabel: isLiked ? '좋아요 취소' : '좋아요',
                      size: 22,
                    ),
                    label: Text('$likeCount'),
                  ),
                  // 수정 또는 삭제 권한이 있을 때만 메뉴 표시
                  if (onEdit != null || onDelete != null)
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') {
                          onEdit?.call();
                        } else if (value == 'delete') {
                          onDelete?.call();
                        }
                      },

                      itemBuilder: (context) => [
                        if (onEdit != null)
                          const PopupMenuItem(value: 'edit', child: Text('수정')),

                        if (onDelete != null)
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text(
                              '삭제',
                              style: TextStyle(color: Colors.red),
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
