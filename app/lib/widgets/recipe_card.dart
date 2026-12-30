import 'package:flutter/material.dart';

import '../models/recipe.dart';

class RecipeCard extends StatelessWidget {
  final Recipe recipe;
  final bool isLiked;
  final int likeCount;

  final VoidCallback onTap;
  final VoidCallback onLike;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const RecipeCard({
    super.key,
    required this.recipe,
    required this.isLiked,
    required this.likeCount,
    required this.onTap,
    required this.onLike,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),

      elevation: 2,

      margin: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 8,
      ),

      child: Padding(
        padding: const EdgeInsets.all(8),

        child: ListTile(
          onTap: onTap,

          leading: Container(
            padding: const EdgeInsets.all(12),

            decoration: BoxDecoration(
              color: Colors.amber.shade100,
              borderRadius: BorderRadius.circular(10),
            ),

            child: const Icon(
              Icons.restaurant,
              color: Colors.orange,
            ),
          ),

          title: Text(recipe.title),

          subtitle: Text(
            '${recipe.author} - ${recipe.cookingTime}분',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),

          trailing: Row(
            mainAxisSize: MainAxisSize.min,

            children: [
              IconButton(
                onPressed: onLike,

                icon: Icon(
                  isLiked
                      ? Icons.thumb_up
                      : Icons.thumb_up_outlined,

                  color: isLiked
                      ? Colors.orange
                      : Colors.grey,
                ),
              ),

              Text('$likeCount'),

              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    onEdit();
                  } else if (value == 'delete') {
                    onDelete();
                  }
                },

                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: Text('수정'),
                  ),

                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('삭제'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}