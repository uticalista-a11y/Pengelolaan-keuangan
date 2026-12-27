import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Kategori pemasukan yang didukung pada aplikasi Money Track.
enum IncomeCategory {
  gaji('Gaji', Icons.work_outline_rounded),
  bisnis('Bisnis', Icons.storefront_outlined),
  hadiah('Hadiah', Icons.card_giftcard_rounded),
  lainnya('Lainnya', Icons.category_outlined);

  const IncomeCategory(this.label, this.icon);

  final String label;
  final IconData icon;

  /// Mengembalikan kategori dari string Firestore, dengan fallback ke Lainnya.
  static IncomeCategory fromLabel(String? value) {
    for (final category in IncomeCategory.values) {
      if (category.label == value) {
        return category;
      }
    }
    return IncomeCategory.lainnya;
  }
}

/// Model data transaksi pemasukan pada Cloud Firestore.
class Income {
  const Income({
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
  final IncomeCategory kategori;
  final double jumlah;
  final DateTime tanggal;
  final DateTime createdAt;

  /// Membuat instance [Income] dari dokumen Cloud Firestore secara null-safe.
  factory Income.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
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

    return Income(
      id: doc.id,
      userId: (data['user_id'] as String?) ?? '',
      namaTransaksi: (data['nama_transaksi'] as String?) ?? '',
      kategori: IncomeCategory.fromLabel(data['kategori'] as String?),
      jumlah: parsedJumlah,
      tanggal: parsedTanggal,
      createdAt: parsedCreatedAt,
    );
  }

  /// Mengonversi data pemasukan ke Map untuk penyimpanan Cloud Firestore.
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
