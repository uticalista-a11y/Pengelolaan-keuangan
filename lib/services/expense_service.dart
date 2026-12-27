import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/expense_model.dart';
import '../utils/firestore_error_mapper.dart';

/// Exception khusus operasi pengeluaran dengan pesan ramah pengguna.
class ExpenseFailure implements Exception {
  const ExpenseFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Layanan CRUD transaksi pengeluaran pada Cloud Firestore yang terikat dengan UID pengguna.
class ExpenseService {
  ExpenseService({
    FirebaseFirestore? firestore,
    FirebaseAuth? firebaseAuth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = firebaseAuth ?? FirebaseAuth.instance;

  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  CollectionReference<Map<String, dynamic>> get _expensesRef =>
      _firestore.collection('expenses');

  String _requireUid() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      throw const ExpenseFailure(
        'Sesi Anda telah berakhir. Silakan masuk kembali.',
      );
    }
    return uid;
  }

  /// Memantau daftar pengeluaran milik pengguna yang sedang login secara real-time.
  Stream<List<Expense>> watchExpenses() {
    final uid = _auth.currentUser?.uid;
    if (uid == null || uid.isEmpty) {
      return Stream.error(
        const ExpenseFailure(
          'Sesi Anda telah berakhir. Silakan masuk kembali.',
        ),
      );
    }

    return _expensesRef
        .where('user_id', isEqualTo: uid)
        .snapshots()
        .map((snapshot) {
      final items = snapshot.docs.map(Expense.fromFirestore).toList();
      items.sort((a, b) {
        final dateComparison = b.tanggal.compareTo(a.tanggal);
        if (dateComparison != 0) return dateComparison;
        return b.createdAt.compareTo(a.createdAt);
      });
      return items;
    });
  }

  /// Menambahkan transaksi pengeluaran baru milik pengguna saat ini.
  Future<void> addExpense({
    required String namaTransaksi,
    required ExpenseCategory kategori,
    required double jumlah,
    required DateTime tanggal,
  }) async {
    final uid = _requireUid();
    try {
      final expense = Expense(
        id: '',
        userId: uid,
        namaTransaksi: namaTransaksi.trim(),
        kategori: kategori,
        jumlah: jumlah,
        tanggal: tanggal,
        createdAt: DateTime.now(),
      );
      await _expensesRef.add(expense.toFirestore(isCreate: true));
    } on FirebaseException catch (e) {
      throw ExpenseFailure(
        mapFirestoreException(
          e,
          fallback:
              'Terjadi kesalahan saat menyimpan pengeluaran. Silakan coba lagi.',
        ),
      );
    } catch (e) {
      if (e is ExpenseFailure) rethrow;
      throw const ExpenseFailure(
        'Terjadi kesalahan saat menyimpan pengeluaran. Silakan coba lagi.',
      );
    }
  }

  /// Memperbarui transaksi pengeluaran yang dimiliki oleh pengguna saat ini.
  Future<void> updateExpense({
    required Expense existing,
    required String namaTransaksi,
    required ExpenseCategory kategori,
    required double jumlah,
    required DateTime tanggal,
  }) async {
    final uid = _requireUid();
    if (existing.userId != uid) {
      throw const ExpenseFailure(
        'Anda tidak memiliki izin untuk mengubah data ini.',
      );
    }

    try {
      final updated = Expense(
        id: existing.id,
        userId: uid,
        namaTransaksi: namaTransaksi.trim(),
        kategori: kategori,
        jumlah: jumlah,
        tanggal: tanggal,
        createdAt: existing.createdAt,
      );
      await _expensesRef
          .doc(existing.id)
          .update(updated.toFirestore(isCreate: false));
    } on FirebaseException catch (e) {
      throw ExpenseFailure(
        mapFirestoreException(
          e,
          fallback:
              'Terjadi kesalahan saat memperbarui pengeluaran. Silakan coba lagi.',
        ),
      );
    } catch (e) {
      if (e is ExpenseFailure) rethrow;
      throw const ExpenseFailure(
        'Terjadi kesalahan saat memperbarui pengeluaran. Silakan coba lagi.',
      );
    }
  }

  /// Menghapus transaksi pengeluaran milik pengguna saat ini.
  Future<void> deleteExpense(Expense expense) async {
    final uid = _requireUid();
    if (expense.userId != uid) {
      throw const ExpenseFailure(
        'Anda tidak memiliki izin untuk menghapus data ini.',
      );
    }

    try {
      await _expensesRef.doc(expense.id).delete();
    } on FirebaseException catch (e) {
      throw ExpenseFailure(
        mapFirestoreException(
          e,
          fallback:
              'Terjadi kesalahan saat menghapus pengeluaran. Silakan coba lagi.',
        ),
      );
    } catch (e) {
      if (e is ExpenseFailure) rethrow;
      throw const ExpenseFailure(
        'Terjadi kesalahan saat menghapus pengeluaran. Silakan coba lagi.',
      );
    }
  }
}
