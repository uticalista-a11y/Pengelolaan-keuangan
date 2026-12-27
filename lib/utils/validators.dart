/// Kumpulan fungsi validasi form untuk halaman Login dan Sign Up.
class Validators {
  Validators._();

  static final RegExp _emailRegex = RegExp(
    r'^[\w\-.+]+@([\w\-]+\.)+[\w\-]{2,}$',
  );

  /// Validasi nama lengkap pada halaman Sign Up.
  static String? validateName(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama wajib diisi';
    }
    if (trimmed.length < 2) {
      return 'Nama minimal 2 karakter';
    }
    if (trimmed.length > 50) {
      return 'Nama maksimal 50 karakter';
    }
    return null;
  }

  /// Validasi alamat email pada halaman Login dan Sign Up.
  static String? validateEmail(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Email wajib diisi';
    }
    if (!_emailRegex.hasMatch(trimmed)) {
      return 'Format email tidak valid';
    }
    return null;
  }

  /// Validasi password pada halaman Login dan Sign Up.
  static String? validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password wajib diisi';
    }
    if (value.length < 6) {
      return 'Password minimal 6 karakter';
    }
    return null;
  }

  /// Validasi nama atau sumber pemasukan.
  static String? validateIncomeName(String? value) =>
      validateTransactionName(value, label: 'pemasukan');

  /// Validasi nama atau keterangan pengeluaran.
  static String? validateExpenseName(String? value) =>
      validateTransactionName(value, label: 'pengeluaran');

  /// Validasi jumlah uang pemasukan (harus angka positif).
  static String? validateIncomeAmount(String? value) =>
      validatePositiveAmount(value, label: 'pemasukan');

  /// Validasi jumlah uang pengeluaran (harus angka positif).
  static String? validateExpenseAmount(String? value) =>
      validatePositiveAmount(value, label: 'pengeluaran');

  /// Helper validasi nama transaksi untuk pemasukan dan pengeluaran.
  static String? validateTransactionName(
    String? value, {
    required String label,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nama $label wajib diisi';
    }
    if (trimmed.length < 2) {
      return 'Nama $label minimal 2 karakter';
    }
    if (trimmed.length > 80) {
      return 'Nama $label maksimal 80 karakter';
    }
    return null;
  }

  /// Helper validasi jumlah uang positif untuk pemasukan dan pengeluaran.
  static String? validatePositiveAmount(
    String? value, {
    required String label,
  }) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Jumlah $label wajib diisi';
    }
    final parsed = double.tryParse(trimmed);
    if (parsed == null || !parsed.isFinite || parsed <= 0) {
      return 'Jumlah harus berupa angka positif';
    }
    return null;
  }
}
