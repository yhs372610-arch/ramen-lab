import '../models/comment.dart';

import 'package:dio/dio.dart';
import 'package:dio/browser.dart';

import '../models/recipe.dart';
import '../models/recipe_request.dart';

class RecipeService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: recipeApiUrl,

      connectTimeout: const Duration(seconds: 5),

      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  // 생성자
  RecipeService() {
    _dio.httpClientAdapter = BrowserHttpClientAdapter(withCredentials: true);
  }

  // CSRF 토큰 조회 및 요청 설정
  Future<Options> _csrfOptions() async {
    final response = await _dio.get('/auth/csrf');

    final token = response.data['token'] as String;

    return Options(
      contentType: Headers.jsonContentType,

      headers: {'X-CSRF-TOKEN': token},
    );
  }

  // 전체 레시피 조회
  Future<List<Recipe>> fetchRecipes({String query = ''}) async {
    final response = await _dio.get('/recipes', queryParameters: {'q': query});

    final List<dynamic> data = response.data;

    return data.map((json) => Recipe.fromJson(json)).toList();
  }

  // 레시피 상세 조회
  Future<Recipe> fetchRecipe(int id) async {
    final response = await _dio.get('/recipes/$id');

    return Recipe.fromJson(response.data);
  }

  // 레시피 등록
  Future<Recipe> createRecipe(RecipeRequest request) async {
    final response = await _dio.post(
      '/recipes',

      data: request.toJson(),

      options: await _csrfOptions(),
    );

    return Recipe.fromJson(response.data);
  }

  // 레시피 수정
  Future<Recipe> updateRecipe(int id, RecipeRequest request) async {
    final response = await _dio.put(
      '/recipes/$id',

      data: request.toJson(),

      options: await _csrfOptions(),
    );

    return Recipe.fromJson(response.data);
  }

  Future<void> savePhoto(int id, RecipeRequest request) async {
    final path = '/recipes/$id/image';
    final bytes = request.photo;
    if (bytes != null) {
      final png = bytes.first == 137;
      final options = await _csrfOptions();
      options.contentType = Headers.multipartFormDataContentType;
      options.receiveTimeout = const Duration(seconds: 30);
      // 서버의 @RequestParam("file")과 같은 이름으로 바이트를 보낸다.
      final data = FormData.fromMap({
        'file': MultipartFile.fromBytes(
          bytes,
          filename: png ? 'recipe.png' : 'recipe.jpg',
          contentType: DioMediaType('image', png ? 'png' : 'jpeg'),
        ),
      });
      await _dio.put(path, data: data, options: options);
    } else if (request.removePhoto) {
      await _dio.delete(path, options: await _csrfOptions());
    }
  }

  // 레시피 삭제
  Future<void> deleteRecipe(int id) async {
    await _dio.delete('/recipes/$id', options: await _csrfOptions());
  }

  // 좋아요 등록
  Future<void> likeRecipe(int id) async {
    await _dio.put('/recipes/$id/like', options: await _csrfOptions());
  }

  // 좋아요 취소
  Future<void> unlikeRecipe(int id) async {
    await _dio.delete('/recipes/$id/like', options: await _csrfOptions());
  }

  Future<List<Comment>> fetchComments(int recipeId) async {
    final response = await _dio.get('/recipes/$recipeId/comments');
    final List<dynamic> rows = response.data;
    return rows.map((row) => Comment.fromJson(row)).toList();
  }

  // 작성자 정보는 서버가 로그인 세션으로 확인한다.
  Future<void> saveComment(int recipeId, String content, {int? id}) async {
    final path = '/recipes/$recipeId/comments';
    final data = {'content': content};
    final options = await _csrfOptions();
    if (id == null) {
      await _dio.post(path, data: data, options: options);
    } else {
      await _dio.put('$path/$id', data: data, options: options);
    }
  }

  Future<void> deleteComment(int recipeId, int id) async {
    await _dio.delete(
      '/recipes/$recipeId/comments/$id',
      options: await _csrfOptions(),
    );
  }

  // Dio 종료
  void dispose() {
    _dio.close(force: true);
  }
}
