import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/income_model.dart';
import '../services/income_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/auth_widgets.dart';

/// Halaman form untuk menambah atau mengedit transaksi pemasukan.
class IncomeFormPage extends StatefulWidget {
  const IncomeFormPage({
    super.key,
    required this.incomeService,
    required this.onShowSuccess,
    this.existingIncome,
  });

  final IncomeService incomeService;
  final ValueChanged<String> onShowSuccess;
  final Income? existingIncome;

  bool get isEditMode => existingIncome != null;

  @override
  State<IncomeFormPage> createState() => _IncomeFormPageState();
}

class _IncomeFormPageState extends State<IncomeFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _amountController;
  late final TextEditingController _dateController;

  late IncomeCategory _selectedCategory;
  late DateTime _selectedDate;

  bool _isLoading = false;
  bool _hasSubmitted = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingIncome;
    _nameController = TextEditingController(
      text: existing?.namaTransaksi ?? '',
    );
    _amountController = TextEditingController(
      text: existing != null ? existing.jumlah.toStringAsFixed(0) : '',
    );
    _selectedCategory = existing?.kategori ?? IncomeCategory.gaji;
    _selectedDate = existing?.tanggal ?? DateTime.now();
    _dateController = TextEditingController(
      text: AppFormatters.formatDate(_selectedDate),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _amountController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    if (_isLoading) return;

    final now = DateTime.now();
    final initial = _selectedDate.isAfter(now) ? now : _selectedDate;

    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.emerald,
                  onPrimary: Colors.white,
                  surface: AppColors.surfaceWhite,
                  onSurface: AppColors.textPrimary,
                ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null && mounted) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = AppFormatters.formatDate(picked);
      });
    }
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();

    setState(() {
      _hasSubmitted = true;
      _errorMessage = null;
    });

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final parsedAmount = double.parse(_amountController.text.trim());
    setState(() => _isLoading = true);

    try {
      if (widget.isEditMode) {
        await widget.incomeService.updateIncome(
          existing: widget.existingIncome!,
          namaTransaksi: _nameController.text,
          kategori: _selectedCategory,
          jumlah: parsedAmount,
          tanggal: _selectedDate,
        );
        if (mounted) {
          widget.onShowSuccess('Pemasukan berhasil diperbarui.');
          Navigator.of(context).pop();
        }
      } else {
        await widget.incomeService.addIncome(
          namaTransaksi: _nameController.text,
          kategori: _selectedCategory,
          jumlah: parsedAmount,
          tanggal: _selectedDate,
        );
        if (mounted) {
          widget.onShowSuccess('Pemasukan berhasil ditambahkan.');
          Navigator.of(context).pop();
        }
      }
    } on IncomeFailure catch (e) {
      if (mounted) {
        setState(() => _errorMessage = e.message);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.isEditMode ? 'Edit Pemasukan' : 'Tambah Pemasukan',
            style: const TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      autovalidateMode: _hasSubmitted
                          ? AutovalidateMode.onUserInteraction
                          : AutovalidateMode.disabled,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            controller: _nameController,
                            enabled: !_isLoading,
                            textCapitalization: TextCapitalization.sentences,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Nama / Sumber Pemasukan',
                              hintText: 'Contoh: Gaji Bulanan',
                              prefixIcon: Icon(Icons.edit_note_rounded),
                            ),
                            validator: Validators.validateIncomeName,
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<IncomeCategory>(
                            initialValue: _selectedCategory,
                            decoration: const InputDecoration(
                              labelText: 'Kategori Pemasukan',
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                            items: IncomeCategory.values.map((category) {
                              return DropdownMenuItem<IncomeCategory>(
                                value: category,
                                child: Row(
                                  children: [
                                    Icon(
                                      category.icon,
                                      size: 18,
                                      color: AppColors.emeraldDark,
                                    ),
                                    const SizedBox(width: 10),
                                    Text(category.label),
                                  ],
                                ),
                              );
                            }).toList(),
                            onChanged: _isLoading
                                ? null
                                : (value) {
                                    if (value != null) {
                                      setState(() => _selectedCategory = value);
                                    }
                                  },
                            validator: (value) => value == null
                                ? 'Kategori pemasukan wajib dipilih'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _amountController,
                            enabled: !_isLoading,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.done,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Jumlah Uang',
                              hintText: 'Contoh: 2500000',
                              prefixText: 'Rp ',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                            validator: Validators.validateIncomeAmount,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _dateController,
                            readOnly: true,
                            enabled: !_isLoading,
                            onTap: _pickDate,
                            decoration: const InputDecoration(
                              labelText: 'Tanggal Pemasukan',
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                              suffixIcon: Icon(Icons.arrow_drop_down_rounded),
                            ),
                            validator: (value) =>
                                (value == null || value.trim().isEmpty)
                                    ? 'Tanggal pemasukan wajib dipilih'
                                    : null,
                          ),
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 16),
                            AuthErrorBanner(message: _errorMessage!),
                          ],
                          const SizedBox(height: 24),
                          PrimaryLoadingButton(
                            label: widget.isEditMode
                                ? 'Perbarui Pemasukan'
                                : 'Simpan Pemasukan',
                            isLoading: _isLoading,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
