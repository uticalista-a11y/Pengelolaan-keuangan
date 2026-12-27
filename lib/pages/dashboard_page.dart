import 'package:flutter/material.dart';

import '../models/expense_model.dart';
import '../models/income_model.dart';
import '../models/report_model.dart';
import '../services/expense_service.dart';
import '../services/income_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Halaman utama (Beranda) yang menampilkan ringkasan saldo, pemasukan, dan pengeluaran.
class DashboardPage extends StatelessWidget {
  const DashboardPage({
    super.key,
    required this.incomeService,
    required this.expenseService,
    required this.userDisplayName,
    required this.onNavigateToTab,
  });

  final IncomeService incomeService;
  final ExpenseService expenseService;
  final String userDisplayName;
  final ValueChanged<int> onNavigateToTab;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<Income>>(
      stream: incomeService.watchIncomes(),
      builder: (context, incomeSnapshot) {
        return StreamBuilder<List<Expense>>(
          stream: expenseService.watchExpenses(),
          builder: (context, expenseSnapshot) {
            final isWaiting =
                (incomeSnapshot.connectionState == ConnectionState.waiting &&
                        !incomeSnapshot.hasData) ||
                    (expenseSnapshot.connectionState ==
                            ConnectionState.waiting &&
                        !expenseSnapshot.hasData);

            if (isWaiting) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.emerald),
              );
            }

            if (incomeSnapshot.hasError || expenseSnapshot.hasError) {
              final errorText = (incomeSnapshot.error ?? expenseSnapshot.error)
                  .toString();
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.cloud_off_rounded,
                              size: 40,
                              color: AppColors.errorText,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Gagal Memuat Ringkasan',
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              errorText,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }

            final incomes = incomeSnapshot.data ?? const <Income>[];
            final expenses = expenseSnapshot.data ?? const <Expense>[];

            final totalIncome = incomes.fold<double>(
              0.0,
              (sum, item) => sum + item.jumlah,
            );
            final totalExpense = expenses.fold<double>(
              0.0,
              (sum, item) => sum + item.jumlah,
            );
            final netBalance = totalIncome - totalExpense;

            final recentTransactions = <ReportTransaction>[
              ...incomes.map(ReportTransaction.fromIncome),
              ...expenses.map(ReportTransaction.fromExpense),
            ]..sort((a, b) {
                final dateComparison = b.date.compareTo(a.date);
                if (dateComparison != 0) return dateComparison;
                return b.createdAt.compareTo(a.createdAt);
              });

            final topRecent = recentTransactions.take(5).toList();

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  children: [
                    _BalanceHeroCard(
                      userDisplayName: userDisplayName,
                      netBalance: netBalance,
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _QuickSummaryCard(
                            label: 'Pemasukan',
                            amountText: AppFormatters.formatRupiah(totalIncome),
                            countText: '${incomes.length} transaksi',
                            icon: Icons.trending_up_rounded,
                            accentColor: AppColors.emerald,
                            onTap: () => onNavigateToTab(1),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _QuickSummaryCard(
                            label: 'Pengeluaran',
                            amountText:
                                AppFormatters.formatRupiah(totalExpense),
                            countText: '${expenses.length} transaksi',
                            icon: Icons.trending_down_rounded,
                            accentColor: AppColors.errorText,
                            onTap: () => onNavigateToTab(2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Aktivitas Terbaru',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        TextButton(
                          onPressed: () => onNavigateToTab(3),
                          child: const Text('Lihat Laporan'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (topRecent.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 32,
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: AppColors.limeAccent,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: AppColors.limeBorder,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.account_balance_wallet_outlined,
                                  color: AppColors.textPrimary,
                                  size: 26,
                                ),
                              ),
                              const SizedBox(height: 14),
                              const Text(
                                'Belum ada transaksi tercatat',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 6),
                              const Text(
                                'Pilih menu Pemasukan atau Pengeluaran di bawah untuk mulai mencatat keuangan Anda.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    else
                      ...topRecent.map(
                        (tx) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _RecentTransactionTile(transaction: tx),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class _BalanceHeroCard extends StatelessWidget {
  const _BalanceHeroCard({
    required this.userDisplayName,
    required this.netBalance,
  });

  final String userDisplayName;
  final double netBalance;

  @override
  Widget build(BuildContext context) {
    final statusLabel = netBalance > 0
        ? 'Surplus'
        : netBalance < 0
            ? 'Defisit'
            : 'Seimbang';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.emerald, AppColors.emeraldDark],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.emerald.withValues(alpha: 0.22),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Halo, $userDisplayName',
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.white.withValues(alpha: 0.9),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'Saldo Saat Ini',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.limeAccent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            AppFormatters.formatSignedRupiah(netBalance),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickSummaryCard extends StatelessWidget {
  const _QuickSummaryCard({
    required this.label,
    required this.amountText,
    required this.countText,
    required this.icon,
    required this.accentColor,
    required this.onTap,
  });

  final String label;
  final String amountText;
  final String countText;
  final IconData icon;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.limeAccent,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(icon, size: 16, color: AppColors.textPrimary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                amountText,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                countText,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecentTransactionTile extends StatelessWidget {
  const _RecentTransactionTile({required this.transaction});

  final ReportTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == ReportTransactionType.income;
    final prefix = isIncome ? '+' : '-';
    final color = isIncome ? AppColors.emerald : AppColors.errorText;

    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.limeAccent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.limeBorder),
              ),
              child: Icon(
                transaction.icon,
                color: AppColors.textPrimary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    transaction.title,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${transaction.category} • ${AppFormatters.formatDate(transaction.date)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$prefix ${AppFormatters.formatRupiah(transaction.amount)}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
