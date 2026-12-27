import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/income_model.dart';
import '../utils/firestore_error_mapper.dart';

/// Exception khusus operasi pemasukan dengan pesan ramah pengguna.
class IncomeFailure implements Exception {
  const IncomeFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Layanan CRUD transaksi pemasukan pada Cloud Firestore yang terikat dengan UID pengguna.
class IncomeService {
  IncomeService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _incomesRef =>
      _firestore.collection('incomes');

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw const IncomeFailure(
        'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  /// Memantau daftar pemasukan milik pengguna yang sedang login secara real-time.
  Stream<List<Income>> watchIncomes() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return Stream.error(
        const IncomeFailure(
          'Sesi Anda telah berakhir. Silakan masuk kembali.',
        ),
      );
    }

    return _incomesRef
        .where('user_id', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs.map(Income.fromFirestore).toList();
      items.sort((a, b) {
        final dateComparison = b.tanggal.compareTo(a.tanggal);
        if (dateComparison != 0) return dateComparison;
        return b.createdAt.compareTo(a.createdAt);
      });
      return items;
    });
  }

  /// Menambahkan transaksi pemasukan baru milik pengguna saat ini.
  Future<void> addIncome({
    required String namaTransaksi,
    required IncomeCategory kategori,
    required double jumlah,
    required DateTime tanggal,
  }) async {
    final uid = _requireUid();
    try {
      final income = Income(
        id: '',
        userId: uid,
        namaTransaksi: namaTransaksi.trim(),
        kategori: kategori,
        jumlah: jumlah,
        tanggal: tanggal,
        createdAt: DateTime.now(),
      );
      await _incomesRef.add(income.toFirestore(isCreate: true));
    } on FirebaseException catch (e) {
      throw IncomeFailure(_mapFirestoreException(e));
    } catch (e) {
      if (e is IncomeFailure) rethrow;
      throw const IncomeFailure(
        'Terjadi kesalahan saat menyimpan pemasukan. Silakan coba lagi.',
      );
    }
  }

  /// Memperbarui transaksi pemasukan yang dimiliki oleh pengguna saat ini.
  Future<void> updateIncome({
    required Income existing,
    required String namaTransaksi,
    required IncomeCategory kategori,
    required double jumlah,
    required DateTime tanggal,
  }) async {
    final uid = _requireUid();
    if (existing.userId != uid) {
      throw const IncomeFailure(
        'Anda tidak memiliki izin untuk mengubah data ini.',
      );
    }

    try {
      final updated = Income(
        id: existing.id,
        userId: uid,
        namaTransaksi: namaTransaksi.trim(),
        kategori: kategori,
        jumlah: jumlah,
        tanggal: tanggal,
        createdAt: existing.createdAt,
      );
      await _incomesRef
          .doc(existing.id)
          .update(updated.toFirestore(isCreate: false));
    } on FirebaseException catch (e) {
      throw IncomeFailure(_mapFirestoreException(e));
    } catch (e) {
      if (e is IncomeFailure) rethrow;
      throw const IncomeFailure(
        'Terjadi kesalahan saat memperbarui pemasukan. Silakan coba lagi.',
      );
    }
  }

  /// Menghapus transaksi pemasukan milik pengguna saat ini.
  Future<void> deleteIncome(Income income) async {
    final uid = _requireUid();
    if (income.userId != uid) {
      throw const IncomeFailure(
        'Anda tidak memiliki izin untuk menghapus data ini.',
      );
    }

    try {
      await _incomesRef.doc(income.id).delete();
    } on FirebaseException catch (e) {
      throw IncomeFailure(_mapFirestoreException(e));
    } catch (e) {
      if (e is IncomeFailure) rethrow;
      throw const IncomeFailure(
        'Terjadi kesalahan saat menghapus pemasukan. Silakan coba lagi.',
      );
    }
  }

  String _mapFirestoreException(FirebaseException e) => mapFirestoreException(
        e,
        fallback:
            'Terjadi kesalahan saat memproses data pemasukan. Silakan coba lagi.',
      );
}
