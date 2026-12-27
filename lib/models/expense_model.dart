import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Kategori pengeluaran yang didukung pada aplikasi Money Track.
enum ExpenseCategory {
  makanan('Makanan', Icons.restaurant_outlined),
  transportasi('Transportasi', Icons.directions_car_outlined),
  belanja('Belanja', Icons.shopping_bag_outlined),
  pendidikan('Pendidikan', Icons.school_outlined),
  tagihan('Tagihan', Icons.receipt_long_outlined),
  kesehatan('Kesehatan', Icons.medical_services_outlined),
  lainnya('Lainnya', Icons.category_outlined);

  const ExpenseCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  /// Mengembalikan kategori dari string Firestore, dengan fallback ke Lainnya.
  static ExpenseCategory fromLabel(String? value) {
    for (final category in ExpenseCategory.values) {
      if (category.label == value) {
        return category;
      }
    }
    return ExpenseCategory.lainnya;
  }
}

/// Model data transaksi pengeluaran pada Cloud Firestore.
class Expense {
  const Expense({
    required this.id,
    required this.userId,
    required this.namaTransaksi,
    required this.kategori,
    required this.jumlah,
    required this.tanggal,
    required this.createdAt,
  });

  final String id;
  final String userId;
  final String namaTransaksi;
  final ExpenseCategory kategori;
  final double jumlah;
  final DateTime tanggal;
  final DateTime createdAt;

  /// Membuat instance [Expense] dari dokumen Cloud Firestore secara null-safe.
  factory Expense.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};

    final rawJumlah = data['jumlah'];
    final parsedJumlah = rawJumlah is num ? rawJumlah.toDouble() : 0.0;

    final rawTanggal = data['tanggal'];
    final parsedTanggal =
        rawTanggal is Timestamp ? rawTanggal.toDate() : DateTime.now();

    // serverTimestamp() bisa bernilai null sesaat pada cache lokal pertama.
    final rawCreatedAt = data['created_at'];
    final parsedCreatedAt =
        rawCreatedAt is Timestamp ? rawCreatedAt.toDate() : DateTime.now();

    return Expense(
      id: doc.id,
      userId: (data['user_id'] as String?) ?? '',
      namaTransaksi: (data['nama_transaksi'] as String?) ?? '',
      kategori: ExpenseCategory.fromLabel(data['kategori'] as String?),
      jumlah: parsedJumlah,
      tanggal: parsedTanggal,
      createdAt: parsedCreatedAt,
    );
  }

  /// Mengonversi data pengeluaran ke Map untuk penyimpanan Cloud Firestore.
  Map<String, dynamic> toFirestore({required bool isCreate}) {
    final payload = <String, dynamic>{
      'nama_transaksi': namaTransaksi.trim(),
      'kategori': kategori.label,
      'jumlah': jumlah,
      'tanggal': Timestamp.fromDate(tanggal),
    };
    if (isCreate) {
      payload['user_id'] = userId;
      payload['created_at'] = FieldValue.serverTimestamp();
    }
    return payload;
  }
}
