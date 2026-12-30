import 'package:flutter/material.dart';

import 'models/member.dart';
import 'services/auth_service.dart';

import 'pages/login_page.dart';
import 'pages/recipe_page.dart';

void main() {
  runApp(const MyeonApp());
}

class MyeonApp extends StatelessWidget {
  const MyeonApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      title: '면연구소',
      debugShowCheckedModeBanner: false,
      home: AuthGate(),
    );
  }
}


// 로그인 상태를 관리하는 위젯
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {

  final AuthService _authService = AuthService();

  Member? _member;

  bool _isChecking = true;

  String? _checkError;


  // 앱 처음 실행 시 로그인 상태 확인
  @override
  void initState() {
    super.initState();

    _checkLogin();
  }


  // 현재 로그인 상태 확인
  Future<void> _checkLogin() async {

    setState(() {
      _isChecking = true;
      _checkError = null;
    });

    try {

      final member =
          await _authService.getCurrentMember();

      if (!mounted) return;

      setState(() {
        _member = member;
      });

    } catch (e) {

      if (!mounted) return;

      setState(() {
        _checkError = AuthService.errorMessage(e);
      });

    } finally {

      if (mounted) {
        setState(() {
          _isChecking = false;
        });
      }
    }
  }


  // 로그인 성공 시 회원 정보 저장
  void _onLogin(Member member) {

    setState(() {
      _member = member;
    });
  }


  // 로그아웃
  Future<void> _logout() async {

    await _authService.logout();

    if (!mounted) return;

    setState(() {
      _member = null;
    });
  }


  @override
  void dispose() {

    _authService.dispose();

    super.dispose();
  }


  @override
  Widget build(BuildContext context) {

    // 로그인 상태 확인 중
    if (_isChecking) {

      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }


    // 서버 연결 등의 오류 발생
    if (_checkError != null) {

      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,

            children: [

              const Icon(
                Icons.error_outline,
                size: 50,
                color: Colors.red,
              ),

              const SizedBox(height: 16),

              Text(_checkError!),

              const SizedBox(height: 16),

              ElevatedButton(
                onPressed: _checkLogin,
                child: const Text('다시 시도'),
              ),
            ],
          ),
        ),
      );
    }


    // 로그인하지 않은 상태
    if (_member == null) {

      return LoginPage(
        authService: _authService,
        onLogin: _onLogin,
      );
    }


    // 로그인한 상태
    return RecipePage(
      member: _member!,
      onLogout: _logout,
    );
  }
}