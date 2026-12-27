import 'package:flutter/material.dart';

import 'expense_model.dart';
import 'income_model.dart';

/// Jenis transaksi dalam laporan bulanan.
enum ReportTransactionType {
  income('Pemasukan'),
  expense('Pengeluaran');

  const ReportTransactionType(this.label);

  final String label;
}

/// Item transaksi terpadu (pemasukan atau pengeluaran) untuk laporan bulanan.
class ReportTransaction {
  const ReportTransaction({
    required this.id,
    required this.type,
    required this.title,
    required this.category,
    required this.icon,
    required this.amount,
    required this.date,
    required this.createdAt,
  });

  final String id;
  final ReportTransactionType type;
  final String title;
  final String category;
  final IconData icon;
  final double amount;
  final DateTime date;
  final DateTime createdAt;

  factory ReportTransaction.fromIncome(Income income) {
    return ReportTransaction(
      id: income.id,
      type: ReportTransactionType.income,
      title: income.namaTransaksi,
      category: income.kategori.label,
      icon: income.kategori.icon,
      amount: income.jumlah,
      date: income.tanggal,
      createdAt: income.createdAt,
    );
  }

  factory ReportTransaction.fromExpense(Expense expense) {
    return ReportTransaction(
      id: expense.id,
      type: ReportTransactionType.expense,
      title: expense.namaTransaksi,
      category: expense.kategori.label,
      icon: expense.kategori.icon,
      amount: expense.jumlah,
      date: expense.tanggal,
      createdAt: expense.createdAt,
    );
  }
}

/// Ringkasan data laporan keuangan untuk bulan dan tahun tertentu.
class MonthlyReportData {
  const MonthlyReportData({
    required this.year,
    required this.month,
    required this.userName,
    required this.totalIncome,
    required this.totalExpense,
    required this.transactions,
  });

  final int year;
  final int month;
  final String userName;
  final double totalIncome;
  final double totalExpense;
  final List<ReportTransaction> transactions;

  double get netBalance => totalIncome - totalExpense;
  bool get isEmpty => transactions.isEmpty;

  /// Menyusun laporan bulanan dari daftar pemasukan dan pengeluaran milik pengguna.
  factory MonthlyReportData.fromLists({
    required int year,
    required int month,
    required String userName,
    required List<Income> incomes,
    required List<Expense> expenses,
  }) {
    final filteredIncomes = incomes
        .where((i) => i.tanggal.year == year && i.tanggal.month == month)
        .toList();
    final filteredExpenses = expenses
        .where((e) => e.tanggal.year == year && e.tanggal.month == month)
        .toList();

    final totalIncome = filteredIncomes.fold<double>(
      0.0,
      (sum, item) => sum + item.jumlah,
    );
    final totalExpense = filteredExpenses.fold<double>(
      0.0,
      (sum, item) => sum + item.jumlah,
    );

    final transactions = <ReportTransaction>[
      ...filteredIncomes.map(ReportTransaction.fromIncome),
      ...filteredExpenses.map(ReportTransaction.fromExpense),
    ]..sort((a, b) {
        final dateComparison = b.date.compareTo(a.date);
        if (dateComparison != 0) return dateComparison;
        return b.createdAt.compareTo(a.createdAt);
      });

    return MonthlyReportData(
      year: year,
      month: month,
      userName: userName,
      totalIncome: totalIncome,
      totalExpense: totalExpense,
      transactions: transactions,
    );
  }
}
