import 'package:dio/dio.dart';

import '../models/recipe.dart';
import '../models/recipe_request.dart';

class RecipeService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'http://localhost:8080/api',
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
      contentType: Headers.jsonContentType,
    ),
  );

  // 전체 조회
  Future<List<Recipe>> fetchRecipes() async {
    final response = await _dio.get<List<dynamic>>(
      '/recipes',
    );

    final List<dynamic> data = response.data ?? [];

    return data.map((item) {
      return Recipe.fromJson(
        Map<String, dynamic>.from(item as Map),
      );
    }).toList();
  }

  // 상세 조회
  Future<Recipe> fetchRecipe(int id) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '/recipes/$id',
    );

    return Recipe.fromJson(response.data!);
  }

  // 등록
  Future<void> createRecipe(RecipeRequest request) async {
    await _dio.post(
      '/recipes',
      data: request.toJson(),
    );
  }

  // 수정
  Future<void> updateRecipe(
    int id,
    RecipeRequest request,
  ) async {
    await _dio.put(
      '/recipes/$id',
      data: request.toJson(),
    );
  }

  // 삭제
  Future<void> deleteRecipe(int id) async {
    await _dio.delete(
      '/recipes/$id',
    );
  }

  // 통신 리소스 종료
  void dispose() {
    _dio.close(force: true);
  }
}