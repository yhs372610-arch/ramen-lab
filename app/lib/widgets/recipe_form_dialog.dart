import 'package:flutter/material.dart';

import '../models/recipe.dart';
import '../models/recipe_request.dart';

class RecipeFormDialog extends StatefulWidget {
  final Recipe? recipe;

  const RecipeFormDialog({
    super.key,
    this.recipe,
  });

  @override
  State<RecipeFormDialog> createState() =>
      _RecipeFormDialogState();
}

class _RecipeFormDialogState
    extends State<RecipeFormDialog> {

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _authorController;
  late final TextEditingController _timeController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();

    final recipe = widget.recipe;

    _titleController = TextEditingController(
      text: recipe?.title ?? '',
    );

    _authorController = TextEditingController(
      text: recipe?.author ?? '',
    );

    _timeController = TextEditingController(
      text: recipe?.cookingTime.toString() ?? '',
    );

    _descriptionController = TextEditingController(
      text: recipe?.description ?? '',
    );
  }

  String? _requiredField(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '필수 입력 항목입니다';
    }

    return null;
  }

  void _submit() {
    if (_formKey.currentState?.validate() != true) {
      return;
    }

    final request = RecipeRequest(
      title: _titleController.text.trim(),
      author: _authorController.text.trim(),
      description: _descriptionController.text.trim(),
      cookingTime: int.parse(
        _timeController.text.trim(),
      ),
    );

    // 입력한 데이터를 부모 화면으로 반환
    Navigator.pop(context, request);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _authorController.dispose();
    _timeController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.recipe != null;

    return AlertDialog(
      title: Text(
        isEditing ? '레시피 수정' : '레시피 등록',
      ),

      scrollable: true,

      content: Form(
        key: _formKey,

        child: Column(
          mainAxisSize: MainAxisSize.min,

          children: [
            TextFormField(
              controller: _titleController,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: '레시피 제목',
              ),
              validator: _requiredField,
            ),

            TextFormField(
              controller: _authorController,
              maxLength: 50,
              decoration: const InputDecoration(
                labelText: '작성자',
              ),
              validator: _requiredField,
            ),

            TextFormField(
              controller: _timeController,
              keyboardType: TextInputType.number,

              decoration: const InputDecoration(
                labelText: '조리 시간(분)',
              ),

              validator: (value) {
                final time = int.tryParse(
                  value?.trim() ?? '',
                );

                if (time == null || time <= 0) {
                  return '1 이상의 정수를 입력하세요';
                }

                return null;
              },
            ),

            TextFormField(
              controller: _descriptionController,
              maxLines: 3,

              decoration: const InputDecoration(
                labelText: '레시피 설명',
              ),

              validator: _requiredField,
            ),
          ],
        ),
      ),

      actions: [
        TextButton(
          onPressed: () {
            Navigator.pop(context);
          },

          child: const Text('취소'),
        ),

        ElevatedButton(
          onPressed: _submit,

          child: Text(
            isEditing ? '수정' : '등록',
          ),
        ),
      ],
    );
  }
}