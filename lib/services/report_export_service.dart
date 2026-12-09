import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/transaction.dart';
import '../state/expense_store.dart';
import '../theme/app_theme.dart';
import 'backup_writer_stub.dart' if (dart.library.io) 'backup_writer_io.dart';

class _CatRow {
  _CatRow(this.label);
  final String label;
  int entries = 0;
  int paise = 0;
}

/// Builds the monthly report as CSV (for Sheets) or a paper-styled PDF
/// statement (for sharing). Amounts are written as plain INR figures so the
/// PDF never depends on a font that carries the rupee glyph.
class ReportExportService {
  ReportExportService(this.store);
  final ExpenseStore store;

  String get _monthLabel => DateFormat('MMMM yyyy').format(store.month);
  String get _monthFile => DateFormat('yyyy-MM').format(store.month);

  List<_CatRow> _buckets(TxType type) {
    final map = <String, _CatRow>{};
    for (final t in store.monthTransactions) {
      if (t.isTransfer || t.type != type) continue;
      final b = map.putIfAbsent(t.groupLabel, () => _CatRow(t.groupLabel));
      b.entries++;
      b.paise += t.amountPaise;
    }
    final rows = map.values.toList()
      ..sort((a, b) => b.paise.compareTo(a.paise));
    return rows;
  }

  String _inr(int paise) => (paise / 100).toStringAsFixed(2);

  String _csv(String v) {
    final needs = v.contains(',') || v.contains('"') || v.contains('\n');
    final esc = v.replaceAll('"', '""');
    return needs ? '"$esc"' : esc;
  }

  // ------------------------------------------------------------------ CSV
  Future<bool> exportCsv() async {
    try {
      final spent = _buckets(TxType.expense);
      final received = _buckets(TxType.income);
      final totalSpent = store.expensePaise;
      final b = StringBuffer();
      b.writeln('Spendora — monthly report');
      b.writeln('Month,${_csv(_monthLabel)}');
      b.writeln('Scope,${_csv(store.scopeName)}');
      b.writeln(
        'Generated,${_csv(DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now()))}',
      );
      b.writeln();
      b.writeln('SUMMARY');
      b.writeln('Received (INR),${_inr(store.incomePaise)}');
      b.writeln('Spent (INR),${_inr(totalSpent)}');
      b.writeln('Net (INR),${_inr(store.incomePaise - totalSpent)}');
      b.writeln();
      b.writeln('SPENDING BY CATEGORY');
      b.writeln('Category,Entries,Amount (INR),Share %');
      for (final r in spent) {
        final share = totalSpent == 0 ? 0.0 : (r.paise / totalSpent) * 100;
        b.writeln(
          [
            _csv(r.label),
            r.entries,
            _inr(r.paise),
            share.toStringAsFixed(1),
          ].join(','),
        );
      }
      b.writeln();
      b.writeln('INCOME BY CATEGORY');
      b.writeln('Category,Entries,Amount (INR)');
      for (final r in received) {
        b.writeln([_csv(r.label), r.entries, _inr(r.paise)].join(','));
      }

      final bytes = Uint8List.fromList(utf8.encode(b.toString()));
      final path = await FilePicker.platform.saveFile(
        dialogTitle: 'Save monthly report',
        fileName: 'spendora-report-$_monthFile.csv',
        type: FileType.custom,
        allowedExtensions: ['csv'],
        bytes: bytes,
      );
      if (path == null) return false;
      const desktop = {
        TargetPlatform.windows,
        TargetPlatform.macOS,
        TargetPlatform.linux,
      };
      if (!kIsWeb && desktop.contains(defaultTargetPlatform)) {
        await writeBytesToPath(path, bytes);
      }
      return true;
    } catch (e) {
      debugPrint('Report CSV failed: $e');
      return false;
    }
  }

  // ------------------------------------------------------------------ PDF
  Future<bool> sharePdf() async {
    try {
      final spent = _buckets(TxType.expense);
      final received = _buckets(TxType.income);
      final totalSpent = store.expensePaise;
      final ink = PdfColor.fromInt(AppInk.ink.toARGB32() & 0xFFFFFF);
      final accent = PdfColor.fromInt(AppInk.accent.toARGB32() & 0xFFFFFF);
      final soft = PdfColor.fromInt(AppInk.inkSoft.toARGB32() & 0xFFFFFF);
      final rule = PdfColor.fromInt(AppInk.rule.toARGB32() & 0xFFFFFF);

      pw.Widget sectionTitle(String t) => pw.Padding(
        padding: const pw.EdgeInsets.only(top: 18, bottom: 6),
        child: pw.Text(
          t.toUpperCase(),
          style: pw.TextStyle(
            color: soft,
            fontSize: 8,
            letterSpacing: 1.2,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      );

      pw.Widget summaryRow(String label, String value, PdfColor color) =>
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 3),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(label, style: pw.TextStyle(color: soft, fontSize: 10)),
                pw.Text(
                  value,
                  style: pw.TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ],
            ),
          );

      final doc = pw.Document();
      doc.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(40),
          header: (ctx) => pw.Container(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              _monthLabel,
              style: pw.TextStyle(color: soft, fontSize: 8),
            ),
          ),
          footer: (ctx) => pw.Container(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'Page ${ctx.pageNumber} of ${ctx.pagesCount}',
              style: pw.TextStyle(color: soft, fontSize: 8),
            ),
          ),
          build: (ctx) => [
            pw.Text(
              'Spendora',
              style: pw.TextStyle(
                color: accent,
                fontSize: 22,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'Monthly statement · ${store.scopeName}',
              style: pw.TextStyle(color: soft, fontSize: 10),
            ),
            pw.SizedBox(height: 10),
            pw.Container(height: 1, color: rule),
            sectionTitle('Summary'),
            summaryRow('Received', _inr(store.incomePaise), accent),
            summaryRow('Spent', _inr(totalSpent), ink),
            summaryRow(
              'Net',
              _inr(store.incomePaise - totalSpent),
              (store.incomePaise - totalSpent) < 0 ? ink : accent,
            ),
            sectionTitle('Spending by category'),
            if (spent.isEmpty)
              pw.Text(
                'No spending recorded this month.',
                style: pw.TextStyle(color: soft, fontSize: 10),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: ['Category', 'Entries', 'Amount (INR)', 'Share %'],
                headerStyle: pw.TextStyle(
                  color: soft,
                  fontSize: 8,
                  letterSpacing: 0.6,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: pw.TextStyle(color: ink, fontSize: 10),
                columnWidths: const {
                  0: pw.FlexColumnWidth(3),
                  1: pw.FlexColumnWidth(1),
                  2: pw.FlexColumnWidth(2),
                  3: pw.FlexColumnWidth(1),
                },
                rowDecoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: rule, width: 0.5),
                  ),
                ),
                data: [
                  for (final r in spent)
                    [
                      r.label,
                      '${r.entries}',
                      _inr(r.paise),
                      (totalSpent == 0 ? 0.0 : (r.paise / totalSpent) * 100)
                          .toStringAsFixed(1),
                    ],
                ],
              ),
            sectionTitle('Income by category'),
            if (received.isEmpty)
              pw.Text(
                'No income recorded this month.',
                style: pw.TextStyle(color: soft, fontSize: 10),
              )
            else
              pw.TableHelper.fromTextArray(
                headers: ['Category', 'Entries', 'Amount (INR)'],
                headerStyle: pw.TextStyle(
                  color: soft,
                  fontSize: 8,
                  letterSpacing: 0.6,
                  fontWeight: pw.FontWeight.bold,
                ),
                cellStyle: pw.TextStyle(color: ink, fontSize: 10),
                columnWidths: const {
                  0: pw.FlexColumnWidth(3),
                  1: pw.FlexColumnWidth(1),
                  2: pw.FlexColumnWidth(2),
                },
                rowDecoration: pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: rule, width: 0.5),
                  ),
                ),
                data: [
                  for (final r in received)
                    [r.label, '${r.entries}', _inr(r.paise)],
                ],
              ),
            pw.SizedBox(height: 24),
            pw.Container(height: 1, color: rule),
            pw.SizedBox(height: 6),
            pw.Text(
              'Generated ${DateFormat('d MMM yyyy, HH:mm').format(DateTime.now())}. '
              'Spendora is a personal budgeting tool, not a bank or financial advisor.',
              style: pw.TextStyle(color: soft, fontSize: 7.5),
            ),
          ],
        ),
      );
      final bytes = await doc.save();
      await Printing.sharePdf(
        bytes: bytes,
        filename: 'spendora-statement-$_monthFile.pdf',
      );
      return true;
    } catch (e) {
      debugPrint('Report PDF failed: $e');
      return false;
    }
  }
}
