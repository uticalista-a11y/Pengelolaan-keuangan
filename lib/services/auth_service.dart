import 'package:firebase_auth/firebase_auth.dart';

/// Exception khusus autentikasi dengan pesan yang ramah pengguna.
class AuthFailure implements Exception {
  const AuthFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Layanan autentikasi pengguna menggunakan Firebase Authentication.
class AuthService {
  AuthService({FirebaseAuth? firebaseAuth})
      : _auth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseAuth _auth;

  /// Memantau perubahan status dan profil pengguna (termasuk displayName).
  Stream<User?> get userChanges => _auth.userChanges();

  /// Mengambil pengguna yang sedang aktif saat ini.
  User? get currentUser => _auth.currentUser;

  /// Masuk menggunakan email dan password.
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthException(e));
    } catch (_) {
      throw const AuthFailure(
        'Terjadi kesalahan saat masuk. Silakan coba lagi.',
      );
    }
  }

  /// Mendaftarkan akun baru menggunakan nama, email, dan password.
  Future<void> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );

      final trimmedName = name.trim();
      if (trimmedName.isNotEmpty) {
        await credential.user?.updateDisplayName(trimmedName);
        await credential.user?.reload();
      }
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthException(e));
    } catch (_) {
      throw const AuthFailure(
        'Terjadi kesalahan saat membuat akun. Silakan coba lagi.',
      );
    }
  }

  /// Keluar dari akun yang sedang aktif.
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(_mapAuthException(e));
    } catch (_) {
      throw const AuthFailure(
        'Gagal keluar dari akun. Silakan coba lagi.',
      );
    }
  }

  String _mapAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'invalid-credential':
        return 'Email atau password yang Anda masukkan salah.';
      case 'user-not-found':
        return 'Akun dengan email tersebut tidak ditemukan.';
      case 'wrong-password':
        return 'Password yang Anda masukkan salah.';
      case 'invalid-email':
        return 'Format alamat email tidak valid.';
      case 'email-already-in-use':
        return 'Email ini sudah terdaftar. Silakan masuk menggunakan akun tersebut.';
      case 'weak-password':
        return 'Password terlalu lemah. Gunakan minimal 6 karakter.';
      case 'too-many-requests':
        return 'Terlalu banyak percobaan gagal. Silakan coba beberapa saat lagi.';
      case 'network-request-failed':
        return 'Koneksi internet bermasalah. Periksa jaringan Anda dan coba lagi.';
      case 'user-disabled':
        return 'Akun ini telah dinonaktifkan.';
      case 'operation-not-allowed':
        return 'Metode login Email/Password belum diaktifkan di Firebase Console.';
      default:
        return 'Terjadi kesalahan saat memproses permintaan. Silakan coba lagi.';
    }
  }
}
