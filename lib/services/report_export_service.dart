import 'dart:io';

import 'package:excel/excel.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../models/report_model.dart';
import '../utils/formatters.dart';

/// Exception khusus saat proses ekspor laporan gagal.
class ReportExportFailure implements Exception {
  const ReportExportFailure(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Layanan pembuatan dan pengunduhan/pembagian laporan bulanan dalam format PDF dan Excel.
class ReportExportService {
  /// Membuat dan membagikan/mengunduh laporan bulanan dalam format PDF.
  Future<void> exportPdf(MonthlyReportData report) async {
    try {
      final periodLabel =
          AppFormatters.formatMonthYear(report.year, report.month);
      final fileName =
          'MoneyTrack_Laporan_${AppFormatters.monthName(report.month)}_${report.year}.pdf';

      final doc = pw.Document();
      const emeraldColor = PdfColor.fromInt(0xFF059669);
      const darkGreenColor = PdfColor.fromInt(0xFF064E3B);
      const mintBgColor = PdfColor.fromInt(0xFFF3FAF6);
      const borderColor = PdfColor.fromInt(0xFFD1E7DD);

      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(28),
          build: (context) => [
            pw.Container(
              padding: const pw.EdgeInsets.all(16),
              decoration: pw.BoxDecoration(
                color: mintBgColor,
                borderRadius: pw.BorderRadius.circular(8),
                border: pw.Border.all(color: borderColor),
              ),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    'Money Track - Laporan Keuangan Bulanan',
                    style: pw.TextStyle(
                      fontSize: 18,
                      fontWeight: pw.FontWeight.bold,
                      color: darkGreenColor,
                    ),
                  ),
                  pw.SizedBox(height: 6),
                  pw.Text(
                    'Pengguna: ${report.userName}',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                  pw.Text(
                    'Periode Laporan: $periodLabel',
                    style: const pw.TextStyle(fontSize: 11),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headers: const ['Ringkasan', 'Nominal'],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 11,
              ),
              headerDecoration: const pw.BoxDecoration(color: emeraldColor),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              border: pw.TableBorder.all(color: borderColor),
              data: [
                [
                  'Total Pemasukan',
                  AppFormatters.formatRupiah(report.totalIncome),
                ],
                [
                  'Total Pengeluaran',
                  AppFormatters.formatRupiah(report.totalExpense),
                ],
                [
                  'Saldo Bersih',
                  AppFormatters.formatSignedRupiah(report.netBalance),
                ],
              ],
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Rincian Transaksi ($periodLabel)',
              style: pw.TextStyle(
                fontSize: 13,
                fontWeight: pw.FontWeight.bold,
                color: darkGreenColor,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.TableHelper.fromTextArray(
              headers: const [
                'Tanggal',
                'Jenis',
                'Kategori',
                'Keterangan',
                'Jumlah',
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
                fontSize: 10,
              ),
              headerDecoration: const pw.BoxDecoration(color: darkGreenColor),
              cellStyle: const pw.TextStyle(fontSize: 9.5),
              cellPadding: const pw.EdgeInsets.symmetric(
                horizontal: 8,
                vertical: 6,
              ),
              border: pw.TableBorder.all(color: borderColor),
              columnWidths: {
                0: const pw.FlexColumnWidth(1.4),
                1: const pw.FlexColumnWidth(1.3),
                2: const pw.FlexColumnWidth(1.4),
                3: const pw.FlexColumnWidth(2.4),
                4: const pw.FlexColumnWidth(1.6),
              },
              data: report.transactions
                  .map(
                    (tx) => [
                      AppFormatters.formatDate(tx.date),
                      tx.type.label,
                      tx.category,
                      tx.title,
                      AppFormatters.formatRupiah(tx.amount),
                    ],
                  )
                  .toList(),
            ),
          ],
        ),
      );

      final bytes = await doc.save();
      await Printing.sharePdf(bytes: bytes, filename: fileName);
    } catch (_) {
      throw const ReportExportFailure(
        'Gagal membuat laporan PDF. Silakan coba lagi.',
      );
    }
  }

  /// Membuat dan membagikan/menyimpan laporan bulanan dalam format Excel (.xlsx).
  Future<void> exportExcel(MonthlyReportData report) async {
    try {
      final periodLabel =
          AppFormatters.formatMonthYear(report.year, report.month);
      final fileName =
          'MoneyTrack_Laporan_${AppFormatters.monthName(report.month)}_${report.year}.xlsx';

      final excel = Excel.createExcel();
      const sheetName = 'Laporan Bulanan';
      final defaultSheet = excel.getDefaultSheet();
      if (defaultSheet != null && defaultSheet != sheetName) {
        excel.rename(defaultSheet, sheetName);
      }

      final sheet = excel[sheetName];
      final boldStyle = CellStyle(bold: true);

      void setTextCell(int col, int row, String value, {bool bold = false}) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
        );
        cell.value = TextCellValue(value);
        if (bold) cell.cellStyle = boldStyle;
      }

      void setDoubleCell(int col, int row, double value, {bool bold = false}) {
        final cell = sheet.cell(
          CellIndex.indexByColumnRow(columnIndex: col, rowIndex: row),
        );
        cell.value = DoubleCellValue(value);
        if (bold) cell.cellStyle = boldStyle;
      }

      // Header informasi laporan
      setTextCell(0, 0, 'Money Track - Laporan Keuangan Bulanan', bold: true);
      setTextCell(0, 1, 'Pengguna', bold: true);
      setTextCell(1, 1, report.userName);
      setTextCell(0, 2, 'Periode Laporan', bold: true);
      setTextCell(1, 2, periodLabel);

      // Ringkasan keuangan
      setTextCell(0, 4, 'Total Pemasukan', bold: true);
      setDoubleCell(1, 4, report.totalIncome);
      setTextCell(0, 5, 'Total Pengeluaran', bold: true);
      setDoubleCell(1, 5, report.totalExpense);
      setTextCell(0, 6, 'Saldo Bersih', bold: true);
      setDoubleCell(1, 6, report.netBalance, bold: true);

      // Header tabel rincian transaksi
      const tableHeaderRow = 8;
      const headers = [
        'Tanggal',
        'Jenis',
        'Kategori',
        'Keterangan',
        'Jumlah (Rp)',
      ];
      for (var c = 0; c < headers.length; c++) {
        setTextCell(c, tableHeaderRow, headers[c], bold: true);
      }

      // Baris rincian transaksi
      for (var i = 0; i < report.transactions.length; i++) {
        final tx = report.transactions[i];
        final r = tableHeaderRow + 1 + i;
        setTextCell(0, r, AppFormatters.formatDate(tx.date));
        setTextCell(1, r, tx.type.label);
        setTextCell(2, r, tx.category);
        setTextCell(3, r, tx.title);
        setDoubleCell(4, r, tx.amount);
      }

      // Atur lebar kolom agar terbaca rapi
      sheet.setColumnWidth(0, 18);
      sheet.setColumnWidth(1, 16);
      sheet.setColumnWidth(2, 18);
      sheet.setColumnWidth(3, 32);
      sheet.setColumnWidth(4, 18);

      final encoded = excel.encode();
      if (encoded == null) {
        throw const ReportExportFailure('Gagal menyusun berkas Excel.');
      }

      if (kIsWeb) {
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                Uint8List.fromList(encoded),
                name: fileName,
                mimeType:
                    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
              ),
            ],
            text: 'Laporan Keuangan Money Track - $periodLabel',
          ),
        );
        return;
      }

      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/$fileName');
      await file.writeAsBytes(encoded, flush: true);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: 'Laporan Keuangan Money Track - $periodLabel',
        ),
      );
    } catch (e) {
      if (e is ReportExportFailure) rethrow;
      throw const ReportExportFailure(
        'Gagal membuat laporan Excel. Silakan coba lagi.',
      );
    }
  }
}
