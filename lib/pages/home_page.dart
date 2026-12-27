import 'package:flutter/material.dart';

import '../services/auth_service.dart';
import '../services/expense_service.dart';
import '../services/income_service.dart';
import '../theme/app_theme.dart';
import 'dashboard_page.dart';
import 'expense_form_page.dart';
import 'expense_page.dart';
import 'income_form_page.dart';
import 'income_page.dart';
import 'report_page.dart';

/// Halaman utama Money Track setelah pengguna berhasil masuk.
class HomePage extends StatefulWidget {
  const HomePage({
    super.key,
    required this.authService,
    required this.onShowSuccess,
    required this.onShowError,
  });

  final AuthService authService;
  final ValueChanged<String> onShowSuccess;
  final ValueChanged<String> onShowError;

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final IncomeService _incomeService = IncomeService();
  final ExpenseService _expenseService = ExpenseService();

  int _selectedIndex = 0;
  bool _isLoggingOut = false;

  Future<void> _openAddTransactionForm() async {
    if (_selectedIndex != 1 && _selectedIndex != 2) return;

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _selectedIndex == 1
            ? IncomeFormPage(
                incomeService: _incomeService,
                onShowSuccess: widget.onShowSuccess,
              )
            : ExpenseFormPage(
                expenseService: _expenseService,
                onShowSuccess: widget.onShowSuccess,
              ),
      ),
    );
  }

  Future<void> _confirmAndSignOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Keluar dari Money Track?',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 18,
            ),
          ),
          content: const Text(
            'Anda perlu masuk kembali untuk mengakses catatan keuangan Anda.',
            style: TextStyle(
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(96, 42),
              ),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Keluar'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isLoggingOut = true);
    try {
      await widget.authService.signOut();
      widget.onShowSuccess('Anda telah keluar dari akun.');
    } on AuthFailure catch (e) {
      if (mounted) {
        widget.onShowError(e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.authService.currentUser;

    // Penjagaan defensif apabila halaman diakses tanpa sesi pengguna aktif.
    if (user == null) {
      return const Scaffold(
        body: Center(
          child: Text(
            'Sesi tidak ditemukan. Silakan masuk terlebih dahulu.',
            style: TextStyle(color: AppColors.textSecondary),
          ),
        ),
      );
    }

    final displayName = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : (user.email ?? 'Pengguna Money Track');

    final showAddFab = _selectedIndex == 1 || _selectedIndex == 2;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.limeAccent,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.limeBorder),
              ),
              child: const Icon(
                Icons.account_balance_wallet_rounded,
                color: AppColors.textPrimary,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              'Money Track',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 19,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton.icon(
              onPressed: _isLoggingOut ? null : _confirmAndSignOut,
              icon: _isLoggingOut
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.logout_rounded, size: 18),
              label: const Text('Keluar'),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            DashboardPage(
              incomeService: _incomeService,
              expenseService: _expenseService,
              userDisplayName: displayName,
              onNavigateToTab: (index) =>
                  setState(() => _selectedIndex = index),
            ),
            IncomePage(
              incomeService: _incomeService,
              userDisplayName: displayName,
              onShowSuccess: widget.onShowSuccess,
              onShowError: widget.onShowError,
            ),
            ExpensePage(
              expenseService: _expenseService,
              userDisplayName: displayName,
              onShowSuccess: widget.onShowSuccess,
              onShowError: widget.onShowError,
            ),
            ReportPage(
              incomeService: _incomeService,
              expenseService: _expenseService,
              userDisplayName: displayName,
              onShowSuccess: widget.onShowSuccess,
              onShowError: widget.onShowError,
            ),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.borderSubtle, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) =>
              setState(() => _selectedIndex = index),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            NavigationDestination(
              icon: Icon(Icons.trending_up_rounded),
              selectedIcon: Icon(Icons.trending_up_rounded),
              label: 'Pemasukan',
            ),
            NavigationDestination(
              icon: Icon(Icons.trending_down_rounded),
              selectedIcon: Icon(Icons.trending_down_rounded),
              label: 'Pengeluaran',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              selectedIcon: Icon(Icons.bar_chart_rounded),
              label: 'Laporan',
            ),
          ],
        ),
      ),
      floatingActionButton: showAddFab
          ? FloatingActionButton.extended(
              onPressed: _openAddTransactionForm,
              backgroundColor: AppColors.emerald,
              foregroundColor: Colors.white,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Tambah',
                style: TextStyle(fontWeight: FontWeight.w600),
              ),
            )
          : null,
    );
  }
}
