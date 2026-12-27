import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../models/expense_model.dart';
import '../models/income_model.dart';
import '../models/report_model.dart';
import '../services/expense_service.dart';
import '../services/income_service.dart';
import '../services/report_export_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

/// Halaman Laporan Bulanan untuk melihat ringkasan keuangan, grafik, dan ekspor PDF/Excel.
class ReportPage extends StatefulWidget {
  const ReportPage({
    super.key,
    required this.incomeService,
    required this.expenseService,
    required this.userDisplayName,
    required this.onShowSuccess,
    required this.onShowError,
  });

  final IncomeService incomeService;
  final ExpenseService expenseService;
  final String userDisplayName;
  final ValueChanged<String> onShowSuccess;
  final ValueChanged<String> onShowError;

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final ReportExportService _exportService = ReportExportService();

  late int _selectedYear;
  late int _selectedMonth;
  bool _isExportingPdf = false;
  bool _isExportingExcel = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedYear = now.year;
    _selectedMonth = now.month;
  }

  void _previousMonth() {
    setState(() {
      if (_selectedMonth == 1) {
        if (_selectedYear > 2000) {
          _selectedYear -= 1;
          _selectedMonth = 12;
        }
      } else {
        _selectedMonth -= 1;
      }
    });
  }

  void _nextMonth() {
    final now = DateTime.now();
    final isAtCurrentOrLater = _selectedYear > now.year ||
        (_selectedYear == now.year && _selectedMonth >= now.month);
    if (isAtCurrentOrLater) return;

    setState(() {
      if (_selectedMonth == 12) {
        _selectedYear += 1;
        _selectedMonth = 1;
      } else {
        _selectedMonth += 1;
      }
    });
  }

  Future<void> _openPeriodPicker() async {
    final now = DateTime.now();
    var tempYear = _selectedYear;
    var tempMonth = _selectedMonth;

    final selected = await showDialog<(int, int)>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text(
                'Pilih Periode Laporan',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                ),
              ),
              content: SizedBox(
                width: 320,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: tempYear > 2000
                              ? () => setDialogState(() => tempYear -= 1)
                              : null,
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Text(
                          '$tempYear',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        IconButton(
                          onPressed: tempYear < now.year
                              ? () => setDialogState(() {
                                    tempYear += 1;
                                    if (tempYear == now.year &&
                                        tempMonth > now.month) {
                                      tempMonth = now.month;
                                    }
                                  })
                              : null,
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 2.3,
                      ),
                      itemCount: 12,
                      itemBuilder: (context, index) {
                        final month = index + 1;
                        final isDisabled =
                            tempYear == now.year && month > now.month;
                        final isSelected = tempMonth == month;

                        return InkWell(
                          onTap: isDisabled
                              ? null
                              : () => setDialogState(() => tempMonth = month),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppColors.emerald
                                  : isDisabled
                                      ? AppColors.inputFill
                                      : AppColors.backgroundMint,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: isSelected
                                    ? AppColors.emerald
                                    : AppColors.borderSubtle,
                              ),
                            ),
                            child: Text(
                              AppFormatters.monthName(month).substring(0, 3),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isSelected
                                    ? Colors.white
                                    : isDisabled
                                        ? AppColors.textSecondary
                                            .withValues(alpha: 0.45)
                                        : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(96, 42),
                  ),
                  onPressed: () =>
                      Navigator.of(dialogContext).pop((tempYear, tempMonth)),
                  child: const Text('Terapkan'),
                ),
              ],
            );
          },
        );
      },
    );

    if (selected != null && mounted) {
      setState(() {
        _selectedYear = selected.$1;
        _selectedMonth = selected.$2;
      });
    }
  }

  Future<void> _handleExportPdf(MonthlyReportData report) async {
    if (_isExportingPdf || _isExportingExcel || report.isEmpty) return;

    setState(() => _isExportingPdf = true);
    try {
      await _exportService.exportPdf(report);
      if (mounted) {
        widget.onShowSuccess('Laporan PDF siap disimpan atau dibagikan.');
      }
    } on ReportExportFailure catch (e) {
      if (mounted) {
        widget.onShowError(e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingPdf = false);
      }
    }
  }

  Future<void> _handleExportExcel(MonthlyReportData report) async {
    if (_isExportingPdf || _isExportingExcel || report.isEmpty) return;

    setState(() => _isExportingExcel = true);
    try {
      await _exportService.exportExcel(report);
      if (mounted) {
        widget.onShowSuccess('Laporan Excel siap disimpan atau dibagikan.');
      }
    } on ReportExportFailure catch (e) {
      if (mounted) {
        widget.onShowError(e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isExportingExcel = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final canGoNext = _selectedYear < now.year ||
        (_selectedYear == now.year && _selectedMonth < now.month);
    final canGoPrev = _selectedYear > 2000 || _selectedMonth > 1;

    return StreamBuilder<List<Income>>(
      stream: widget.incomeService.watchIncomes(),
      builder: (context, incomeSnapshot) {
        return StreamBuilder<List<Expense>>(
          stream: widget.expenseService.watchExpenses(),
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
                              'Gagal Memuat Laporan',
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

            final report = MonthlyReportData.fromLists(
              year: _selectedYear,
              month: _selectedMonth,
              userName: widget.userDisplayName,
              incomes: incomeSnapshot.data ?? const <Income>[],
              expenses: expenseSnapshot.data ?? const <Expense>[],
            );
            final periodLabel =
                AppFormatters.formatMonthYear(_selectedYear, _selectedMonth);
            final isExportBusy = _isExportingPdf || _isExportingExcel;

            return Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 680),
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
                  children: [
                    _PeriodSelectorCard(
                      periodLabel: periodLabel,
                      canGoPrev: canGoPrev,
                      canGoNext: canGoNext,
                      onPrev: _previousMonth,
                      onNext: _nextMonth,
                      onTapPeriod: _openPeriodPicker,
                    ),
                    const SizedBox(height: 16),
                    _NetBalanceCard(report: report),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _SummaryMiniCard(
                            label: 'Total Pemasukan',
                            amountText: AppFormatters.formatRupiah(
                              report.totalIncome,
                            ),
                            icon: Icons.trending_up_rounded,
                            accentColor: AppColors.emerald,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _SummaryMiniCard(
                            label: 'Total Pengeluaran',
                            amountText: AppFormatters.formatRupiah(
                              report.totalExpense,
                            ),
                            icon: Icons.trending_down_rounded,
                            accentColor: AppColors.errorText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _MonthlySummaryChartCard(
                      report: report,
                      periodLabel: periodLabel,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            onPressed: (report.isEmpty || isExportBusy)
                                ? null
                                : () => _handleExportPdf(report),
                            icon: _isExportingPdf
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        Colors.white,
                                      ),
                                    ),
                                  )
                                : const Icon(Icons.picture_as_pdf_outlined),
                            label: const Text('Unduh PDF'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surfaceWhite,
                              foregroundColor: AppColors.emeraldDark,
                              side: const BorderSide(
                                color: AppColors.emerald,
                                width: 1.4,
                              ),
                              minimumSize: const Size(double.infinity, 52),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              textStyle: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onPressed: (report.isEmpty || isExportBusy)
                                ? null
                                : () => _handleExportExcel(report),
                            icon: _isExportingExcel
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.table_chart_outlined),
                            label: const Text('Unduh Excel'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Rincian Transaksi',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${report.transactions.length} transaksi',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (report.isEmpty)
                      _EmptyReportState(periodLabel: periodLabel)
                    else
                      ...report.transactions.map(
                        (tx) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _ReportTransactionCard(transaction: tx),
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

class _PeriodSelectorCard extends StatelessWidget {
  const _PeriodSelectorCard({
    required this.periodLabel,
    required this.canGoPrev,
    required this.canGoNext,
    required this.onPrev,
    required this.onNext,
    required this.onTapPeriod,
  });

  final String periodLabel;
  final bool canGoPrev;
  final bool canGoNext;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  final VoidCallback onTapPeriod;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            IconButton(
              onPressed: canGoPrev ? onPrev : null,
              icon: const Icon(Icons.chevron_left_rounded),
              tooltip: 'Bulan sebelumnya',
            ),
            Expanded(
              child: InkWell(
                onTap: onTapPeriod,
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.calendar_month_outlined,
                        size: 18,
                        color: AppColors.emeraldDark,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        periodLabel,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_drop_down_rounded,
                        color: AppColors.textSecondary,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IconButton(
              onPressed: canGoNext ? onNext : null,
              icon: const Icon(Icons.chevron_right_rounded),
              tooltip: 'Bulan berikutnya',
            ),
          ],
        ),
      ),
    );
  }
}

class _NetBalanceCard extends StatelessWidget {
  const _NetBalanceCard({required this.report});

  final MonthlyReportData report;

  @override
  Widget build(BuildContext context) {
    final balance = report.netBalance;
    final statusLabel = balance > 0
        ? 'Surplus'
        : balance < 0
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
              const Text(
                'Saldo Bersih',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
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
          const SizedBox(height: 12),
          Text(
            AppFormatters.formatSignedRupiah(balance),
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Total Pemasukan - Total Pengeluaran',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  const _SummaryMiniCard({
    required this.label,
    required this.amountText,
    required this.icon,
    required this.accentColor,
  });

  final String label;
  final String amountText;
  final IconData icon;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: accentColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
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
          ],
        ),
      ),
    );
  }
}

class _MonthlySummaryChartCard extends StatelessWidget {
  const _MonthlySummaryChartCard({
    required this.report,
    required this.periodLabel,
  });

  final MonthlyReportData report;
  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    final maxValue = math.max(report.totalIncome, report.totalExpense);
    final maxY = maxValue <= 0 ? 100000.0 : maxValue * 1.25;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Grafik Ringkasan Bulanan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Perbandingan Pemasukan & Pengeluaran ($periodLabel)',
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            if (report.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 28),
                decoration: BoxDecoration(
                  color: AppColors.backgroundMint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Text(
                  'Belum ada data grafik pada periode ini.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13.5,
                  ),
                ),
              )
            else
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    maxY: maxY,
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (_) => const FlLine(
                        color: AppColors.borderSubtle,
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    barTouchData: BarTouchData(
                      enabled: true,
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipColor: (_) => AppColors.textPrimary,
                        getTooltipItem: (group, groupIndex, rod, rodIndex) {
                          final label =
                              group.x == 0 ? 'Pemasukan' : 'Pengeluaran';
                          return BarTooltipItem(
                            '$label\n${AppFormatters.formatRupiah(rod.toY)}',
                            const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          );
                        },
                      ),
                    ),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 52,
                          getTitlesWidget: (value, meta) {
                            if (value == meta.max) {
                              return const SizedBox.shrink();
                            }
                            return Text(
                              AppFormatters.formatCompactRupiah(value),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, _) {
                            final label =
                                value.toInt() == 0 ? 'Pemasukan' : 'Pengeluaran';
                            return Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                label,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    barGroups: [
                      BarChartGroupData(
                        x: 0,
                        barRods: [
                          BarChartRodData(
                            toY: report.totalIncome,
                            color: AppColors.emerald,
                            width: 38,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                        ],
                      ),
                      BarChartGroupData(
                        x: 1,
                        barRods: [
                          BarChartRodData(
                            toY: report.totalExpense,
                            color: AppColors.errorText,
                            width: 38,
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(8),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReportTransactionCard extends StatelessWidget {
  const _ReportTransactionCard({required this.transaction});

  final ReportTransaction transaction;

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == ReportTransactionType.income;
    final amountPrefix = isIncome ? '+' : '-';
    final amountColor = isIncome ? AppColors.emerald : AppColors.errorText;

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
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.limeAccent,
                borderRadius: BorderRadius.circular(12),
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
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isIncome
                              ? AppColors.backgroundMint
                              : AppColors.errorBg,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          transaction.type.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: isIncome
                                ? AppColors.emeraldDark
                                : AppColors.errorText,
                          ),
                        ),
                      ),
                      Text(
                        transaction.category,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      Text(
                        '• ${AppFormatters.formatDate(transaction.date)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '$amountPrefix ${AppFormatters.formatRupiah(transaction.amount)}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: amountColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyReportState extends StatelessWidget {
  const _EmptyReportState({required this.periodLabel});

  final String periodLabel;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        child: Column(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.limeAccent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.limeBorder),
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                color: AppColors.textPrimary,
                size: 26,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Belum ada transaksi pada $periodLabel',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Tambahkan pemasukan atau pengeluaran untuk melihat ringkasan, grafik, dan mengunduh laporan.',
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
    );
  }
}
