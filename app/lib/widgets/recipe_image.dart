import 'package:flutter/material.dart';

class RecipeImage extends StatelessWidget {
  final String title;
  final String? imageUrl;
  const RecipeImage({super.key, required this.title, this.imageUrl});

  // 제목으로 연결하는 사진은 AI 시연용이며 회원이 올린 사진이 아니다.
  static const examples = {
    '대파 계란라면': 'green_onion_egg',
    '김치 콩나물라면': 'kimchi_sprout',
    '참깨 비빔라면': 'sesame_bibim',
    '버터 마늘 볶음면': 'butter_garlic',
  };

  @override
  Widget build(BuildContext context) {
    final url = imageUrl;
    if (url != null) {
      return AspectRatio(
        aspectRatio: 2,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          semanticLabel: '$title 사진',
          errorBuilder: (context, error, stack) => const RecipeImage(title: ''),
        ),
      );
    }
    final file = examples[title.trim()];
    return AspectRatio(
      aspectRatio: 2,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/${file ?? 'recipe_default'}.webp',
            fit: BoxFit.cover,
            excludeFromSemantics: true,
            errorBuilder: (context, error, stack) => const ColoredBox(
              color: Color(0xFFFFE9D5),
              child: Icon(
                Icons.ramen_dining,
                size: 54,
                color: Color(0xFFC2410C),
              ),
            ),
          ),
          Positioned(
            left: 12,
            bottom: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xB32D2118),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Text(
                file == null ? 'AI 기본 이미지' : 'AI 예시',
                style: const TextStyle(color: Colors.white, fontSize: 11),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
