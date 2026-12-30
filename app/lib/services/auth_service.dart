import 'package:dio/dio.dart';
import 'package:dio/browser.dart';

import '../models/member.dart';

class AuthService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'http://localhost:8080/api/auth',
      connectTimeout: const Duration(seconds: 5),
      receiveTimeout: const Duration(seconds: 5),
    ),
  );

  AuthService() {
    _dio.httpClientAdapter = BrowserHttpClientAdapter(withCredentials: true);
  }

  // CSRF 토큰 조회
  Future<String> _getCsrfToken() async {
    final response = await _dio.get('/csrf');

    return response.data['token'] as String;
  }

  // 회원가입
  Future<void> signup({
    required String username,
    required String password,
    required String nickname,
  }) async {
    final token = await _getCsrfToken();

    await _dio.post(
      '/signup',
      data: {'username': username, 'password': password, 'nickname': nickname},
      options: Options(
        contentType: Headers.jsonContentType,
        headers: {'X-CSRF-TOKEN': token},
      ),
    );
  }

  // 로그인
  Future<Member> login({
    required String username,
    required String password,
  }) async {
    final token = await _getCsrfToken();

    await _dio.post(
      '/login',
      data: {'username': username, 'password': password},
      options: Options(
        contentType: Headers.formUrlEncodedContentType,
        headers: {'X-CSRF-TOKEN': token},
      ),
    );

    final member = await getCurrentMember();

    if (member == null) {
      throw StateError('로그인 세션을 확인할 수 없습니다.');
    }

    return member;
  }

  // 현재 로그인한 회원 조회
  Future<Member?> getCurrentMember() async {
    try {
      final response = await _dio.get('/me');

      return Member.fromJson(response.data);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        return null;
      }

      rethrow;
    }
  }

  // 로그아웃
  Future<void> logout() async {
    final token = await _getCsrfToken();

    await _dio.post(
      '/logout',
      options: Options(headers: {'X-CSRF-TOKEN': token}),
    );
  }

  // 에러 메시지 처리
  static String errorMessage(Object error) {
    if (error is DioException) {
      switch (error.response?.statusCode) {
        case 413:
          return '사진은 5MB 이하로 선택해 주세요.';
        case 400:
          if (error.requestOptions.path.endsWith('/image')) {
            return 'JPG·PNG 형식과 사진 크기를 확인해 주세요.';
          }
          return '입력 정보를 확인해주세요.';
        case 401:
          return error.requestOptions.path.endsWith('/login')
              ? '아이디 또는 비밀번호를 확인해주세요.'
              : '로그인이 만료되었습니다. 새로고침 후 다시 로그인해 주세요.';
        case 403:
          return '요청이 거부되었습니다. 다시 시도해주세요.';
        case 409:
          return error.requestOptions.path.endsWith('/signup')
              ? '이미 사용 중인 아이디입니다.'
              : '정보가 변경되었습니다. 새로고침해 주세요.';
        case 404:
          return '요청한 글이나 댓글이 없습니다.';
      }

      if (error.response == null) {
        return '서버 연결에 실패했습니다.';
      }
    }

    if (error is StateError) {
      return error.message;
    }

    return '요청 처리 중 오류가 발생했습니다.';
  }

  void dispose() {
    _dio.close(force: true);
  }
}
