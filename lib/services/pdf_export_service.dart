import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/transaction.dart';

/// PdfExportService — Menghasilkan laporan harian transaksi dalam format PDF.
///
/// Cara pakai:
/// ```dart
/// final transactions = [...]; // List<Transaction>
/// await PdfExportService.exportDailyReport(
///   date: _selectedDate,
///   transactions: transactions,
///   businessName: 'KaKo Thai Tea',
///   businessAddress: 'Jl. Contoh No. 1, Samarinda',
/// );
/// ```
class PdfExportService {
  // ── Warna brand (Emerald & Roast Dark) ────────────────────────────────
  static const _emerald = PdfColor.fromInt(0xFF064E3B);

  static const _textDark = PdfColor.fromInt(0xFF1a1a1a);
  static const _textMuted = PdfColor.fromInt(0xFF6b7280);
  static const _bgLight = PdfColor.fromInt(0xFFf9fafb);
  static const _borderColor = PdfColor.fromInt(0xFFe5e7eb);
  static const _tunaiColor = PdfColor.fromInt(0xFF059669);
  static const _qrisColor = PdfColor.fromInt(0xFF0891b2);
  static const _errorColor = PdfColor.fromInt(0xFFdc2626);

  // ── Formatter ─────────────────────────────────────────────────────────
  static final _idr = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );
  static String _fmt(double v) => _idr.format(v);
  static final _dtFmt = DateFormat('EEEE, d MMMM yyyy', 'id_ID');
  static final _timeFmt = DateFormat('HH:mm', 'id_ID');
  static final _genFmt = DateFormat('d MMM yyyy, HH:mm:ss', 'id_ID');

  /// Ekspor laporan harian ke PDF dan tampilkan dialog share / print.
  ///
  /// [date]          : Tanggal laporan.
  /// [transactions]  : Semua transaksi pada tanggal tersebut (belum difilter).
  /// [businessName]  : Nama usaha, default 'KaKo Thai Tea'.
  /// [businessAddress]: Alamat usaha.
  static Future<void> exportDailyReport({
    required DateTime date,
    required List<Transaction> transactions,
    String businessName = 'KaKo Thai Tea',
    String businessAddress = 'Jl. Contoh No. 1, Samarinda',
  }) async {
    final pdf = pw.Document(
      title: 'Laporan $businessName — ${DateFormat('dd-MM-yyyy').format(date)}',
      author: businessName,
    );

    // Filter: hanya transaksi aktif (bukan dihapus)
    final active = transactions.where((t) => !t.isDihapus).toList();
    active.sort((a, b) => a.waktuTransaksi.compareTo(b.waktuTransaksi));

    // Kalkulasi ringkasan
    final totalAll = active.fold(0.0, (s, t) => s + t.totalPembayaran);
    final tunaiTxs = active.where((t) => t.isTunai).toList();
    final qrisTxs = active.where((t) => t.isQris).toList();
    final totalTunai = tunaiTxs.fold(0.0, (s, t) => s + t.totalPembayaran);
    final totalQris = qrisTxs.fold(0.0, (s, t) => s + t.totalPembayaran);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 36, vertical: 32),
        header: (ctx) => _buildHeader(ctx, businessName, businessAddress, date),
        footer: (ctx) => _buildFooter(ctx),
        build: (ctx) => [
          pw.SizedBox(height: 12),
          _buildSummaryCards(
            totalAll: totalAll,
            totalTunai: totalTunai,
            totalQris: totalQris,
            jumlahTunai: tunaiTxs.length,
            jumlahQris: qrisTxs.length,
            total: active.length,
          ),
          pw.SizedBox(height: 20),
          _buildSectionTitle('Daftar Transaksi'),
          pw.SizedBox(height: 8),
          if (active.isEmpty)
            _buildEmptyState()
          else
            _buildTransactionTable(active),
          pw.SizedBox(height: 20),
          if (active.isNotEmpty) ...[
            _buildSectionTitle('Rincian Item per Transaksi'),
            pw.SizedBox(height: 8),
            ...active.map((tx) => _buildTransactionDetail(tx)),
          ],
        ],
      ),
    );

    final fileName =
        'laporan_${businessName.replaceAll(' ', '_')}_${DateFormat('yyyyMMdd').format(date)}.pdf';

    if (kIsWeb) {
      // Web: preview di tab baru
      await Printing.layoutPdf(
        onLayout: (fmt) async => pdf.save(),
        name: fileName,
        format: PdfPageFormat.a4,
      );
    } else {
      // Mobile/Desktop: share sheet
      await Printing.sharePdf(
        bytes: await pdf.save(),
        filename: fileName,
      );
    }
  }

  // ── Header ────────────────────────────────────────────────────────────
  static pw.Widget _buildHeader(
    pw.Context ctx,
    String businessName,
    String address,
    DateTime date,
  ) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Logo placeholder (kotak warna)
            pw.Container(
              width: 40,
              height: 40,
              decoration: pw.BoxDecoration(
                color: _emerald,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
              ),
              alignment: pw.Alignment.center,
              child: pw.Text(
                '🧋',
                style: const pw.TextStyle(fontSize: 20),
              ),
            ),
            pw.SizedBox(width: 12),
            pw.Expanded(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    businessName,
                    style: pw.TextStyle(
                      fontSize: 16,
                      fontWeight: pw.FontWeight.bold,
                      color: _textDark,
                    ),
                  ),
                  pw.Text(
                    address,
                    style: pw.TextStyle(fontSize: 9, color: _textMuted),
                  ),
                ],
              ),
            ),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(
                  'LAPORAN HARIAN',
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                    color: _emerald,
                    letterSpacing: 1.2,
                  ),
                ),
                pw.SizedBox(height: 2),
                pw.Text(
                  _dtFmt.format(date),
                  style: pw.TextStyle(fontSize: 9, color: _textMuted),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 8),
        pw.Divider(color: _emerald, thickness: 1.5),
      ],
    );
  }

  // ── Footer ────────────────────────────────────────────────────────────
  static pw.Widget _buildFooter(pw.Context ctx) {
    return pw.Column(
      children: [
        pw.Divider(color: _borderColor, thickness: 0.5),
        pw.SizedBox(height: 4),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(
              'KaKo Thai Tea POS — Dokumen ini digenerate otomatis',
              style: pw.TextStyle(fontSize: 8, color: _textMuted),
            ),
            pw.Row(
              children: [
                pw.Text(
                  'Halaman ${ctx.pageNumber} / ${ctx.pagesCount}',
                  style: pw.TextStyle(fontSize: 8, color: _textMuted),
                ),
              ],
            ),
          ],
        ),
        pw.SizedBox(height: 2),
        pw.Text(
          'Digenerate: ${_genFmt.format(DateTime.now())}',
          style: pw.TextStyle(fontSize: 8, color: _textMuted),
        ),
      ],
    );
  }

  // ── Summary Cards ─────────────────────────────────────────────────────
  static pw.Widget _buildSummaryCards({
    required double totalAll,
    required double totalTunai,
    required double totalQris,
    required int jumlahTunai,
    required int jumlahQris,
    required int total,
  }) {
    return pw.Row(
      children: [
        _summaryCard(
          label: 'Total Penjualan',
          value: _fmt(totalAll),
          sub: '$total transaksi',
          color: _emerald,
          flex: 2,
        ),
        pw.SizedBox(width: 8),
        _summaryCard(
          label: 'Tunai',
          value: _fmt(totalTunai),
          sub: '$jumlahTunai transaksi',
          color: _tunaiColor,
        ),
        pw.SizedBox(width: 8),
        _summaryCard(
          label: 'QRIS',
          value: _fmt(totalQris),
          sub: '$jumlahQris transaksi',
          color: _qrisColor,
        ),
      ],
    );
  }

  static pw.Widget _summaryCard({
    required String label,
    required String value,
    required String sub,
    required PdfColor color,
    int flex = 1,
  }) {
    return pw.Expanded(
      flex: flex,
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: _bgLight,
          border: pw.Border.all(color: _borderColor),
          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              children: [
                pw.Container(
                  width: 4,
                  height: 24,
                  decoration: pw.BoxDecoration(
                    color: color,
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(2)),
                  ),
                ),
                pw.SizedBox(width: 6),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      label,
                      style: pw.TextStyle(fontSize: 8, color: _textMuted),
                    ),
                    pw.Text(
                      value,
                      style: pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 4),
            pw.Text(
              sub,
              style: pw.TextStyle(fontSize: 8, color: _textMuted),
            ),
          ],
        ),
      ),
    );
  }

  // ── Section Title ─────────────────────────────────────────────────────
  static pw.Widget _buildSectionTitle(String title) {
    return pw.Row(
      children: [
        pw.Container(
          width: 3,
          height: 14,
          color: _emerald,
          margin: const pw.EdgeInsets.only(right: 6),
        ),
        pw.Text(
          title,
          style: pw.TextStyle(
            fontSize: 11,
            fontWeight: pw.FontWeight.bold,
            color: _textDark,
          ),
        ),
      ],
    );
  }

  // ── Transaction Table ─────────────────────────────────────────────────
  static pw.Widget _buildTransactionTable(List<Transaction> txs) {
    const cellStyle = pw.TextStyle(fontSize: 8);
    final headerBold = pw.TextStyle(
      fontSize: 8,
      fontWeight: pw.FontWeight.bold,
    );

    pw.Widget headerCell(String text, {pw.TextAlign align = pw.TextAlign.left}) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 5),
          child: pw.Text(text, style: headerBold, textAlign: align),
        );

    pw.Widget cell(
      String text, {
      pw.TextAlign align = pw.TextAlign.left,
      PdfColor? color,
    }) =>
        pw.Padding(
          padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: pw.Text(
            text,
            style: (color != null
                ? pw.TextStyle(fontSize: 8, color: color, fontWeight: pw.FontWeight.bold)
                : cellStyle),
            textAlign: align,
          ),
        );

    return pw.Table(
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(width: 0.5, color: _borderColor),
        bottom: pw.BorderSide(width: 0.5, color: _borderColor),
        top: pw.BorderSide(width: 0.5, color: _borderColor),
        left: pw.BorderSide(width: 0.5, color: _borderColor),
        right: pw.BorderSide(width: 0.5, color: _borderColor),
      ),
      columnWidths: {
        0: const pw.FlexColumnWidth(0.6), // No
        1: const pw.FlexColumnWidth(1.5), // No Struk
        2: const pw.FlexColumnWidth(0.9), // Jam
        3: const pw.FlexColumnWidth(0.8), // Metode
        4: const pw.FlexColumnWidth(0.6), // Item
        5: const pw.FlexColumnWidth(1.2), // Total
        6: const pw.FlexColumnWidth(0.7), // Status
      },
      children: [
        // Header row
        pw.TableRow(
          decoration: const pw.BoxDecoration(color: _emerald),
          children: [
            headerCell('No'),
            headerCell('No. Struk'),
            headerCell('Jam'),
            headerCell('Metode'),
            headerCell('Item', align: pw.TextAlign.center),
            headerCell('Total', align: pw.TextAlign.right),
            headerCell('Status'),
          ].map((w) => pw.DefaultTextStyle(
            style: pw.TextStyle(
              color: PdfColors.white,
              fontSize: 8,
              fontWeight: pw.FontWeight.bold,
            ),
            child: w,
          )).toList(),
        ),
        // Data rows
        ...txs.asMap().entries.map((entry) {
          final i = entry.key;
          final tx = entry.value;
          final isEven = i.isEven;
          final metodColor = tx.isTunai ? _tunaiColor : _qrisColor;
          final statusText = tx.status == 'Diedit' ? 'DIEDIT' : 'SELESAI';
          final statusColor =
              tx.status == 'Diedit' ? _errorColor : _tunaiColor;

          return pw.TableRow(
            decoration: pw.BoxDecoration(
              color: isEven ? PdfColors.white : _bgLight,
            ),
            children: [
              cell('${i + 1}'),
              cell(tx.nomorStruk),
              cell(_timeFmt.format(tx.waktuTransaksi)),
              cell(tx.metodeBayar, color: metodColor),
              cell('${tx.jumlahItem}', align: pw.TextAlign.center),
              cell(_fmt(tx.totalPembayaran),
                  align: pw.TextAlign.right, color: _textDark),
              cell(statusText, color: statusColor),
            ],
          );
        }),
      ],
    );
  }

  // ── Transaction Detail ────────────────────────────────────────────────
  static pw.Widget _buildTransactionDetail(Transaction tx) {
    final metodColor = tx.isTunai ? _tunaiColor : _qrisColor;

    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _borderColor),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          // Detail header
          pw.Container(
            padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: pw.BoxDecoration(
              color: _bgLight,
              borderRadius: const pw.BorderRadius.only(
                topLeft: pw.Radius.circular(4),
                topRight: pw.Radius.circular(4),
              ),
            ),
            child: pw.Row(
              children: [
                pw.Text(
                  tx.nomorStruk,
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                    color: _textDark,
                  ),
                ),
                pw.SizedBox(width: 8),
                pw.Text(
                  _timeFmt.format(tx.waktuTransaksi),
                  style: pw.TextStyle(fontSize: 9, color: _textMuted),
                ),
                pw.Spacer(),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 6, vertical: 2),
                  decoration: pw.BoxDecoration(
                    color: tx.isTunai
                        ? const PdfColor.fromInt(0xFFd1fae5)
                        : const PdfColor.fromInt(0xFFcffafe),
                    borderRadius:
                        const pw.BorderRadius.all(pw.Radius.circular(4)),
                  ),
                  child: pw.Text(
                    tx.metodeBayar,
                    style: pw.TextStyle(
                      fontSize: 8,
                      color: metodColor,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Items
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(
                horizontal: 10, vertical: 6),
            child: pw.Column(
              children: [
                ...tx.items.map((item) => pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 1),
                      child: pw.Row(
                        children: [
                          pw.Text(
                            '${item.kuantitas}×',
                            style: pw.TextStyle(
                                fontSize: 8, color: _textMuted),
                          ),
                          pw.SizedBox(width: 6),
                          pw.Expanded(
                            child: pw.Text(
                              item.namaMenu,
                              style:
                                  pw.TextStyle(fontSize: 8, color: _textDark),
                            ),
                          ),
                          pw.Text(
                            _fmt(item.subtotal),
                            style: pw.TextStyle(
                                fontSize: 8, color: _textDark),
                          ),
                        ],
                      ),
                    )),
                pw.SizedBox(height: 4),
                pw.Divider(color: _borderColor, thickness: 0.5),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Total: ',
                      style: pw.TextStyle(fontSize: 8, color: _textMuted),
                    ),
                    pw.Text(
                      _fmt(tx.totalPembayaran),
                      style: pw.TextStyle(
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                        color: _emerald,
                      ),
                    ),
                    if (tx.isTunai && tx.kembalian > 0) ...[
                      pw.SizedBox(width: 12),
                      pw.Text(
                        'Bayar: ${_fmt(tx.jumlahBayar)} | Kembali: ${_fmt(tx.kembalian)}',
                        style: pw.TextStyle(fontSize: 7, color: _textMuted),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Empty State ───────────────────────────────────────────────────────
  static pw.Widget _buildEmptyState() {
    return pw.Container(
      padding: const pw.EdgeInsets.all(24),
      alignment: pw.Alignment.center,
      decoration: pw.BoxDecoration(
        color: _bgLight,
        border: pw.Border.all(color: _borderColor),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Text(
        'Tidak ada transaksi pada tanggal ini.',
        style: pw.TextStyle(fontSize: 10, color: _textMuted),
      ),
    );
  }
}
