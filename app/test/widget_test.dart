import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_project/models/recipe.dart';
import 'package:flutter_project/models/recipe_request.dart';
import 'package:flutter_project/widgets/recipe_form_dialog.dart';

void main() {
  test('likes가 없는 JSON은 좋아요 0으로 변환한다', () {
    final recipe = Recipe.fromJson({
      'id': 1,
      'title': '치즈라면',
      'author': '홍길동',
      'description': '치즈를 마지막에 넣는다',
      'cookingTime': 5,
    });

    expect(recipe.title, '치즈라면');
    expect(recipe.cookingTime, 5);
    expect(recipe.likes, 0);
  });

  group('RecipeFormDialog', () {
    RecipeRequest? result;

    Future<void> openDialog(WidgetTester tester) async {
      result = null;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await showDialog<RecipeRequest>(
                  context: context,
                  builder: (_) => const RecipeFormDialog(),
                );
              },
              child: const Text('열기'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();
    }

    testWidgets('빈 값으로 등록하면 검증 메시지를 보여준다', (tester) async {
      await openDialog(tester);
      await tester.tap(find.text('등록'));
      await tester.pumpAndSettle();

      expect(find.text('필수 입력 항목입니다'), findsNWidgets(3));
      expect(find.text('1 이상의 정수를 입력하세요'), findsOneWidget);
      expect(result, isNull);
    });

    testWidgets('올바른 값을 입력하면 공백을 제거한 요청을 반환한다', (tester) async {
      await openDialog(tester);
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), ' 치즈라면 ');
      await tester.enterText(fields.at(1), '홍길동');
      await tester.enterText(fields.at(2), '5');
      await tester.enterText(fields.at(3), '치즈를 마지막에 넣는다');
      await tester.tap(find.text('등록'));
      await tester.pumpAndSettle();

      expect(result?.toJson(), {
        'title': '치즈라면',
        'author': '홍길동',
        'description': '치즈를 마지막에 넣는다',
        'cookingTime': 5,
      });
    });
  });
}
