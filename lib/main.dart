import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'firebase_options.dart';
import 'pages/auth_wrapper.dart';
import 'services/auth_service.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  String? firebaseInitError;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    firebaseInitError = e.toString();
  }

  runApp(MoneyTrackApp(firebaseInitError: firebaseInitError));
}

class MoneyTrackApp extends StatefulWidget {
  const MoneyTrackApp({super.key, this.firebaseInitError});

  final String? firebaseInitError;

  @override
  State<MoneyTrackApp> createState() => _MoneyTrackAppState();
}

class _MoneyTrackAppState extends State<MoneyTrackApp> {
  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();
  late final AuthService? _authService = widget.firebaseInitError == null
      ? AuthService()
      : null;

  void _showSnackBar(String message, {required bool isError}) {
    final messenger = _scaffoldMessengerKey.currentState;
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          backgroundColor: isError
              ? AppColors.errorText
              : AppColors.emeraldDark,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          margin: const EdgeInsets.all(16),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Money Track',
      debugShowCheckedModeBanner: false,
      scaffoldMessengerKey: _scaffoldMessengerKey,
      theme: AppTheme.lightTheme,
      home: widget.firebaseInitError != null
          ? _FirebaseConfigErrorScreen(errorDetail: widget.firebaseInitError!)
          : AuthWrapper(
              authService: _authService!,
              onShowSuccess: (msg) => _showSnackBar(msg, isError: false),
              onShowError: (msg) => _showSnackBar(msg, isError: true),
            ),
    );
  }
}

class _FirebaseConfigErrorScreen extends StatelessWidget {
  const _FirebaseConfigErrorScreen({required this.errorDetail});

  final String errorDetail;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(
                        Icons.settings_suggest_rounded,
                        color: AppColors.emerald,
                        size: 36,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Konfigurasi Firebase Diperlukan',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Aplikasi belum terhubung ke proyek Firebase. Pastikan file konfigurasi Firebase (seperti google-services.json, GoogleService-Info.plist, atau firebase_options.dart) sudah ditambahkan dan provider Email/Password diaktifkan.',
                        style: TextStyle(
                          color: AppColors.textSecondary,
                          height: 1.46,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorBg,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.errorBorder),
                        ),
                        child: Text(
                          errorDetail,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.errorText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
