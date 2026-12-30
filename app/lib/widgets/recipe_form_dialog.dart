import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';

import 'recipe_image.dart';
import '../models/recipe.dart';
import '../models/recipe_request.dart';

class RecipeFormDialog extends StatefulWidget {
  final Recipe? recipe;

  final Future<XFile?> Function()? pickPhoto;
  const RecipeFormDialog({super.key, this.recipe, this.pickPhoto});

  @override
  State<RecipeFormDialog> createState() => _RecipeFormDialogState();
}

class _RecipeFormDialogState extends State<RecipeFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _titleController;
  late final TextEditingController _timeController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();

    final recipe = widget.recipe;

    _titleController = TextEditingController(text: recipe?.title ?? '');

    _timeController = TextEditingController(
      text: recipe?.cookingTime.toString() ?? '',
    );

    _descriptionController = TextEditingController(
      text: recipe?.description ?? '',
    );
  }

  Uint8List? _preview;
  bool _picking = false;
  bool _removePhoto = false;
  String? _photoError;
  static const _orange = Color(0xFFC2410C);

  Future<void> _selectPhoto() async {
    if (_picking) return;
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final file =
          await (widget.pickPhoto?.call() ??
              ImagePicker().pickImage(
                source: ImageSource.gallery,
                requestFullMetadata: false,
              ));
      // 선택 창을 취소하면 이전 사진과 입력한 글을 유지한다.
      if (file == null || !mounted) return;
      const limit = 5 * 1024 * 1024;
      if (await file.length() > limit) {
        throw const FormatException('5MB 이하의 사진을 선택해 주세요.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > limit) {
        throw const FormatException('5MB 이하의 사진을 선택해 주세요.');
      }
      final jpg =
          bytes.length >= 3 &&
          bytes[0] == 255 &&
          bytes[1] == 216 &&
          bytes[2] == 255;
      final png =
          bytes.length >= 8 &&
          bytes[0] == 137 &&
          bytes[1] == 80 &&
          bytes[2] == 78 &&
          bytes[3] == 71;
      if (!jpg && !png) {
        throw const FormatException('JPG 또는 PNG 사진을 선택해 주세요.');
      }
      // 확장자와 별개로 실제로 읽을 수 있는 사진인지 확인한 뒤 교체한다.
      try {
        final codec = await ui.instantiateImageCodec(
          bytes,
          targetWidth: 640,
          allowUpscaling: false,
        );
        try {
          final frame = await codec.getNextFrame();
          frame.image.dispose();
        } finally {
          codec.dispose();
        }
      } catch (_) {
        throw const FormatException('사진을 열 수 없습니다. 다른 사진을 선택해 주세요.');
      }
      if (mounted) setState(() => _preview = bytes);
    } on FormatException catch (error) {
      if (mounted) setState(() => _photoError = error.message);
    } catch (_) {
      if (mounted) {
        setState(() => _photoError = '사진을 가져오지 못했습니다. 접근 권한과 파일을 확인해 주세요.');
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Widget _photoField() {
    final bytes = _preview;
    final original = widget.recipe?.imageUrl;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (bytes != null)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.memory(
              bytes,
              height: 146,
              cacheWidth: 640,
              fit: BoxFit.cover,
              semanticLabel: '선택한 레시피 사진',
              errorBuilder: (_, error, stack) => const Text('사진을 표시할 수 없습니다.'),
            ),
          ),
        if (bytes == null && original != null && !_removePhoto)
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: RecipeImage(title: widget.recipe!.title, imageUrl: original),
          ),
        const SizedBox(height: 6),
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: _picking ? null : _selectPhoto,
              style: OutlinedButton.styleFrom(
                foregroundColor: _orange,
                side: const BorderSide(color: Color(0xFFE9BA9B)),
              ),
              icon: const Icon(Icons.add_photo_alternate_outlined, size: 20),
              label: Text(
                _picking
                    ? '확인 중…'
                    : bytes == null && (original == null || _removePhoto)
                    ? '사진 선택'
                    : '사진 변경',
              ),
            ),
            if (bytes != null)
              TextButton(
                onPressed: _picking
                    ? null
                    : () => setState(() {
                        _preview = null;
                        _photoError = null;
                      }),
                style: TextButton.styleFrom(foregroundColor: _orange),
                child: const Text('선택 해제'),
              ),
            if (bytes == null && original != null)
              TextButton(
                onPressed: _picking
                    ? null
                    : () => setState(() {
                        _removePhoto = !_removePhoto;
                        _photoError = null;
                      }),
                style: TextButton.styleFrom(foregroundColor: _orange),
                child: Text(_removePhoto ? '삭제 취소' : '사진 삭제'),
              ),
          ],
        ),
        const SizedBox(height: 4),
        const Text(
          'JPG · PNG / 최대 5MB',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Color(0xFF74665D)),
        ),
        if (_removePhoto && bytes == null)
          const Text(
            '수정 버튼을 누르면 기존 사진이 삭제됩니다.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: _orange),
          ),
        if (_photoError != null)
          Semantics(
            liveRegion: true,
            child: Text(
              _photoError!,
              style: const TextStyle(color: Color(0xFFB42318)),
            ),
          ),
        const SizedBox(height: 16),
      ],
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
      photo: _preview,
      removePhoto: _preview == null && _removePhoto,
      description: _descriptionController.text.trim(),
      cookingTime: int.parse(_timeController.text.trim()),
    );

    // 입력한 데이터를 부모 화면으로 반환
    Navigator.pop(context, request);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _timeController.dispose();
    _descriptionController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.recipe != null;

    return Theme(
      data: Theme.of(context).copyWith(
        colorScheme: ColorScheme.fromSeed(
          seedColor: _orange,
          primary: _orange,
          surface: Colors.white,
        ),
      ),
      child: AlertDialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        constraints: const BoxConstraints(minWidth: 400, maxWidth: 460),
        titleTextStyle: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: Color(0xFF30251F),
        ),
        title: Text(isEditing ? '레시피 수정' : '레시피 등록'),

        scrollable: true,

        content: Form(
          key: _formKey,

          child: Column(
            mainAxisSize: MainAxisSize.min,

            children: [
              _photoField(),
              TextFormField(
                controller: _titleController,
                maxLength: 120,
                decoration: const InputDecoration(labelText: '레시피 제목'),
                validator: _requiredField,
              ),

              TextFormField(
                controller: _timeController,
                keyboardType: TextInputType.number,

                decoration: const InputDecoration(labelText: '조리 시간(분)'),

                validator: (value) {
                  final time = int.tryParse(value?.trim() ?? '');

                  if (time == null || time <= 0 || time > 2147483647) {
                    return '1 이상의 정수를 입력하세요';
                  }

                  return null;
                },
              ),

              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                maxLength: 10000,

                decoration: const InputDecoration(labelText: '레시피 설명'),

                validator: _requiredField,
              ),
            ],
          ),
        ),

        actions: [
          TextButton(
            style: TextButton.styleFrom(foregroundColor: _orange),
            onPressed: () {
              Navigator.pop(context);
            },

            child: const Text('취소'),
          ),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _orange,
              foregroundColor: Colors.white,
            ),
            onPressed: _picking ? null : _submit,

            child: Text(isEditing ? '수정' : '등록'),
          ),
        ],
      ),
    );
  }
}
