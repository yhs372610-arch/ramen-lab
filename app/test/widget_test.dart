import 'package:image_picker/image_picker.dart';
import 'package:flutter_project/widgets/recipe_description.dart';
import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_project/models/recipe.dart';
import 'package:flutter_project/models/recipe_request.dart';
import 'package:flutter_project/widgets/recipe_card.dart';
import 'package:flutter_project/widgets/recipe_image.dart';
import 'package:flutter_project/widgets/recipe_form_dialog.dart';

void main() {
  final recipe = Recipe.fromJson({
    'id': 1,
    'title': '라면',
    'author': '연구원',
    'memberId': 2,
    'description': '끓이기',
    'cookingTime': 4,
    'likes': 1,
    'likedByMe': true,
  });

  test('요청 데이터에 작성자 정보가 들어가지 않는다', () {
    const request = RecipeRequest(
      title: '라면',
      description: '끓이기',
      cookingTime: 4,
    );
    expect(
      request.toJson().keys,
      unorderedEquals(['title', 'description', 'cookingTime']),
    );
  });

  testWidgets('등록 화면에서 작성자 직접 입력과 잘못된 조리 시간을 막는다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: RecipeFormDialog())),
    );
    expect(find.text('작성자'), findsNothing);
    await tester.enterText(find.byType(TextFormField).at(1), '0');
    await tester.tap(find.text('등록'));
    await tester.pump();
    expect(find.text('1 이상의 정수를 입력하세요'), findsOneWidget);
  });

  testWidgets('좋아요 상태와 작성자 메뉴 표시', (tester) async {
    int taps = 0;
    int opens = 0;
    Widget card(bool owner) => MaterialApp(
      home: Scaffold(
        body: RecipeCard(
          recipe: recipe,
          isLiked: recipe.likedByMe,
          likeCount: recipe.likes,
          onTap: () {
            opens++;
          },
          onLike: () {
            taps++;
          },
          onEdit: owner ? () {} : null,
          onDelete: owner ? () {} : null,
        ),
      ),
    );
    await tester.pumpWidget(card(false));
    expect(find.byType(PopupMenuButton<String>), findsNothing);
    await tester.tap(find.byIcon(Icons.favorite));
    expect(taps, 1);
    expect(opens, 0);
    await tester.tap(find.text('라면'));
    expect(opens, 1);
    expect(find.text('AI 기본 이미지'), findsOneWidget);
    await tester.pumpWidget(card(true));
    await tester.tap(find.byType(PopupMenuButton<String>));
    await tester.pumpAndSettle();
    expect(find.text('수정'), findsOneWidget);
    expect(find.text('삭제'), findsOneWidget);
  });

  testWidgets('시연용 사진 네 장과 공통 이미지가 앱에 포함된다', (tester) async {
    final names = {...RecipeImage.examples.values, 'recipe_default'};
    expect(names, hasLength(5));
    for (final name in names) {
      final data = await tester.runAsync(
        () => rootBundle.load('assets/images/$name.webp'),
      );
      expect(data!.lengthInBytes, greaterThan(0));
    }
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RecipeImage(title: '대파 계란라면')),
      ),
    );
    expect(find.text('AI 예시'), findsOneWidget);
    expect(
      tester.widget<Image>(find.byType(Image)).image,
      const AssetImage('assets/images/green_onion_egg.webp'),
    );
  });

  testWidgets('재료와 순서가 있는 설명을 구분한다', (tester) async {
    const text = '재료  ·  대파 반 대, 물 500ml\r\n\r\n1. 물을 끓여요.\n2. 대파를 넣어요.';
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: RecipeDescription(description: text)),
      ),
    );
    for (final label in [
      '재료',
      '대파 반 대',
      '물 500ml',
      '조리 방법',
      '1',
      '물을 끓여요.',
      '2',
      '대파를 넣어요.',
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });

  testWidgets('자유 형식과 단계가 누락된 설명은 원문을 보존한다', (tester) async {
    for (final text in [
      '면을 삶아 비벼요.',
      '재료: 물\n1. 끓이기\n3. 마무리',
      '재료: 면\n1. 삶기\n추가 팁도 유지',
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: RecipeDescription(description: text)),
        ),
      );
      expect(find.text(text), findsOneWidget);
      expect(find.text('조리 방법'), findsNothing);
    }
  });

  testWidgets('수정 중 사진 선택을 취소해도 기존 입력이 남는다', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecipeFormDialog(recipe: recipe, pickPhoto: () async => null),
        ),
      ),
    );
    expect(find.text('레시피 수정'), findsOneWidget);
    await tester.tap(find.text('사진 선택'));
    await tester.pumpAndSettle();
    expect(find.text('라면'), findsOneWidget);
    expect(find.text('끓이기'), findsOneWidget);
    expect(find.text('사진 선택'), findsOneWidget);
    expect(find.text('선택 해제'), findsNothing);
  });

  testWidgets('잘못된 파일과 용량 초과는 미리보기에서 거절한다', (tester) async {
    var bytes = Uint8List.fromList([1, 2, 3]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecipeFormDialog(
            pickPhoto: () async => XFile.fromData(bytes, name: 'test.jpg'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('사진 선택'));
    await tester.pumpAndSettle();
    expect(find.text('JPG 또는 PNG 사진을 선택해 주세요.'), findsOneWidget);
    bytes = Uint8List(5 * 1024 * 1024 + 1);
    await tester.tap(find.text('사진 선택'));
    await tester.pumpAndSettle();
    expect(find.text('5MB 이하의 사진을 선택해 주세요.'), findsOneWidget);
    expect(find.text('사진 변경'), findsNothing);
  });

  test('사진과 삭제 여부는 기존 레시피 JSON에 포함되지 않는다', () {
    final request = RecipeRequest(
      title: '면',
      description: '끓이기',
      cookingTime: 2,
      photo: Uint8List.fromList([137, 80, 78, 71]),
    );
    expect(
      request.toJson().keys,
      unorderedEquals(['title', 'description', 'cookingTime']),
    );
    expect(recipe.imageUrl, isNull);
  });

  testWidgets('원본 사진 삭제는 수정 버튼을 누르기 전까지 취소할 수 있다', (tester) async {
    final saved = Recipe(
      id: 8,
      title: '새 라면',
      description: '면을 삶는다',
      cookingTime: 3,
      author: '연구원',
      likes: 0,
      imageKey: 'example.jpg',
    );
    expect(saved.imageUrl, endsWith('/recipes/8/image?v=example.jpg'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: RecipeFormDialog(recipe: saved)),
      ),
    );
    await tester.tap(find.text('사진 삭제'));
    await tester.pump();
    expect(find.text('삭제 취소'), findsOneWidget);
    await tester.tap(find.text('삭제 취소'));
    await tester.pump();
    expect(find.text('사진 삭제'), findsOneWidget);
  });
}
