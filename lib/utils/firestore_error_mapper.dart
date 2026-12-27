import 'package:cloud_firestore/cloud_firestore.dart';

/// Memetakan [FirebaseException] dari Cloud Firestore ke pesan Bahasa Indonesia.
String mapFirestoreException(
  FirebaseException e, {
  String fallback =
      'Terjadi kesalahan saat memproses data transaksi. Silakan coba lagi.',
}) {
  switch (e.code) {
    case 'permission-denied':
      return 'Anda tidak memiliki izin untuk mengakses atau mengubah data ini.';
    case 'unavailable':
      return 'Layanan sedang tidak tersedia. Periksa koneksi internet Anda.';
    case 'not-found':
      return 'Data transaksi tidak ditemukan atau sudah dihapus.';
    case 'unauthenticated':
      return 'Sesi Anda telah berakhir. Silakan masuk kembali.';
    case 'deadline-exceeded':
      return 'Koneksi terlalu lama. Silakan coba lagi.';
    default:
      return fallback;
  }
}
