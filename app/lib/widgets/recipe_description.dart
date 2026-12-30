import 'package:flutter/material.dart';

class RecipeDescription extends StatelessWidget {
  final String description;
  const RecipeDescription({super.key, required this.description});

  // 저장된 설명은 변경하지 않는다. 형식이 모호하면 원문 전체를 보여 준다.
  @override
  Widget build(BuildContext context) {
    final lines = description
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    if (lines.length < 2 || !lines.first.startsWith('재료')) {
      return _original();
    }
    final header = lines.first.substring(2).trim();
    if (!header.startsWith('·') && !header.startsWith(':')) {
      return _original();
    }
    final ingredients = header
        .substring(1)
        .split(',')
        .map((item) => item.trim())
        .toList();
    if (ingredients.contains('')) return _original();

    final steps = <String>[];
    for (int i = 1; i < lines.length; i++) {
      final prefix = '$i. ';
      if (!lines[i].startsWith(prefix)) return _original();
      steps.add(lines[i].substring(prefix.length).trim());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _heading('재료'),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in ingredients)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFEBD7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  item,
                  style: const TextStyle(
                    color: Color(0xFF713819),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        _heading('조리 방법'),
        for (int i = 0; i < steps.length; i++)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: const Color(0xFFC2410C),
                  child: Text(
                    '${i + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(steps[i], style: _body)),
              ],
            ),
          ),
      ],
    );
  }

  static const _body = TextStyle(
    fontSize: 16,
    height: 1.55,
    color: Color(0xFF40332C),
  );

  Widget _heading(String label) => Text(
    label,
    style: const TextStyle(
      color: Color(0xFF30251F),
      fontSize: 19,
      fontWeight: FontWeight.bold,
    ),
  );

  Widget _original() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      _heading('레시피 설명'),
      const SizedBox(height: 10),
      Text(description, style: _body),
    ],
  );
}
