import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:blue_thermal_printer/blue_thermal_printer.dart';
import '../models/transaction.dart';
import '../utils/formatters.dart';

class PrinterService {
  BlueThermalPrinter bluetooth = BlueThermalPrinter.instance;

  // Cek koneksi printer
  Future<bool> isPrinterConnected() async {
    if (kIsWeb) return false; // Bluetooth tidak tersedia di web
    return await bluetooth.isConnected ?? false;
  }

  // Scan perangkat Bluetooth
  Future<List<BluetoothDevice>> scanDevices() async {
    if (kIsWeb) return [];
    return await bluetooth.getBondedDevices();
  }

  // Connect ke printer
  Future<void> connectPrinter(BluetoothDevice device) async {
    if (kIsWeb) throw Exception('Bluetooth tidak tersedia di versi web.');
    await bluetooth.connect(device);
  }

  // Disconnect printer
  Future<void> disconnectPrinter() async {
    if (kIsWeb) return;
    await bluetooth.disconnect();
  }

  // Format dan cetak struk
  Future<void> printReceipt(Transaction transaction) async {
    // Di web, Bluetooth tidak tersedia — lewati cetak tanpa error
    if (kIsWeb) {
      // Pada deployment web, cetak bisa dilakukan via network printer
      // atau dengan membuka dialog print browser
      return;
    }

    final isConnected = await isPrinterConnected();
    if (!isConnected) {
      throw Exception(
        'Printer tidak terhubung. Cek pengaturan koneksi printer Anda.',
      );
    }

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = [];

    // Header struk
    bytes += generator.setGlobalCodeTable('CP1252');
    bytes += generator.text(
      'KaKo Thai Tea',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );
    bytes += generator.text(
      'POS System',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.text(
      'Jl. Contoh No. 1, Samarinda',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.hr();

    // Informasi struk
    bytes += generator.row([
      PosColumn(
        text: 'No. Struk',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: ': ${transaction.nomorStruk}',
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    bytes += generator.row([
      PosColumn(
        text: 'Tanggal',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: ': ${DateFormatter.formatFull(transaction.waktuTransaksi)}',
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    bytes += generator.row([
      PosColumn(
        text: 'Metode',
        width: 6,
        styles: const PosStyles(bold: true),
      ),
      PosColumn(
        text: ': ${transaction.metodeBayar}',
        width: 6,
        styles: const PosStyles(align: PosAlign.right),
      ),
    ]);

    bytes += generator.hr();

    // Detail item
    for (final item in transaction.items) {
      bytes += generator.text(
        item.namaMenu,
        styles: const PosStyles(bold: true),
      );
      bytes += generator.row([
        PosColumn(
          text: '  ${item.kuantitas} x ${CurrencyFormatter.format(item.hargaSatuan)}',
          width: 8,
        ),
        PosColumn(
          text: CurrencyFormatter.format(item.subtotal),
          width: 4,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr();

    // Total
    bytes += generator.row([
      PosColumn(
        text: 'TOTAL',
        width: 6,
        styles: const PosStyles(
          bold: true,
          height: PosTextSize.size2,
          width: PosTextSize.size1,
        ),
      ),
      PosColumn(
        text: CurrencyFormatter.format(transaction.totalPembayaran),
        width: 6,
        styles: const PosStyles(
          bold: true,
          align: PosAlign.right,
          height: PosTextSize.size2,
          width: PosTextSize.size1,
        ),
      ),
    ]);

    if (transaction.isTunai) {
      bytes += generator.row([
        PosColumn(text: 'Bayar', width: 6),
        PosColumn(
          text: CurrencyFormatter.format(transaction.jumlahBayar),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
      bytes += generator.row([
        PosColumn(text: 'Kembalian', width: 6),
        PosColumn(
          text: CurrencyFormatter.format(transaction.kembalian),
          width: 6,
          styles: const PosStyles(align: PosAlign.right),
        ),
      ]);
    }

    bytes += generator.hr(ch: '=');

    // Footer
    bytes += generator.text(
      'Terima kasih telah berkunjung!',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.text(
      'Selamat menikmati minuman Anda :)',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.feed(3);
    bytes += generator.cut();

    await bluetooth.writeBytes(Uint8List.fromList(bytes));
  }

  // Test print
  Future<void> testPrint() async {
    if (kIsWeb) {
      throw Exception('Test cetak tidak tersedia di versi web. Gunakan aplikasi Android/Desktop.');
    }
    final isConnected = await isPrinterConnected();
    if (!isConnected) throw Exception('Printer tidak terhubung');

    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    List<int> bytes = [];

    bytes += generator.text(
      'TEST CETAK',
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
      ),
    );
    bytes += generator.text(
      'KaKo Thai Tea POS',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.hr();
    bytes += generator.text(
      'Printer terhubung dengan baik!',
      styles: const PosStyles(align: PosAlign.center),
    );
    bytes += generator.feed(3);
    bytes += generator.cut();

    await bluetooth.writeBytes(Uint8List.fromList(bytes));
  }
}
