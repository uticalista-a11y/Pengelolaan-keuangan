import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import 'home_page.dart';
import 'login_page.dart';
import 'sign_up_page.dart';

/// Gerbang autentikasi yang melindungi halaman utama dari pengguna yang belum login.
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({
    super.key,
    required this.authService,
    required this.onShowSuccess,
    required this.onShowError,
  });

  final AuthService authService;
  final ValueChanged<String> onShowSuccess;
  final ValueChanged<String> onShowError;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: authService.userChanges,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(color: AppColors.emerald),
            ),
          );
        }

        if (snapshot.data != null) {
          return HomePage(
            authService: authService,
            onShowSuccess: onShowSuccess,
            onShowError: onShowError,
          );
        }

        return _AuthGate(
          authService: authService,
          onShowSuccess: onShowSuccess,
        );
      },
    );
  }
}

/// Mengatur perpindahan antara halaman Login dan Sign Up tanpa menumpuk route.
class _AuthGate extends StatefulWidget {
  const _AuthGate({
    required this.authService,
    required this.onShowSuccess,
  });

  final AuthService authService;
  final ValueChanged<String> onShowSuccess;

  @override
  State<_AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<_AuthGate> {
  bool _showLogin = true;

  @override
  Widget build(BuildContext context) {
    if (_showLogin) {
      return LoginPage(
        authService: widget.authService,
        onSwitchToSignUp: () => setState(() => _showLogin = false),
        onShowSuccess: widget.onShowSuccess,
      );
    }

    return SignUpPage(
      authService: widget.authService,
      onSwitchToLogin: () => setState(() => _showLogin = true),
      onShowSuccess: widget.onShowSuccess,
    );
  }
}
