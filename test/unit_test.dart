import 'package:flutter_test/flutter_test.dart';
import 'package:kako_pos/models/shift.dart';
import 'package:kako_pos/models/transaction.dart';
import 'package:kako_pos/models/menu_item.dart';
import 'package:kako_pos/utils/formatters.dart';

void main() {
  // ── Shift Model Tests ────────────────────────────────────────────
  group('Shift Model', () {
    test('pendapatanBersih = modal + tunai - pengeluaran', () {
      final shift = Shift(
        id: '1',
        userId: 'u1',
        jenisShift: 'Shift Pagi',
        waktuBuka: DateTime.now(),
        modalAwal: 500000,
        pengeluaranHarian: 50000,
        pendapatanTunai: 750000,
        pendapatanQris: 1200000,
        isActive: true,
        namaKasir: 'Sarah',
      );

      // Modal 500rb + Tunai 750rb - Pengeluaran 50rb = 1.200.000
      expect(shift.pendapatanBersih, equals(1200000));
    });

    test('totalPendapatan = tunai + qris', () {
      final shift = Shift(
        id: '1',
        userId: 'u1',
        jenisShift: 'Shift Pagi',
        waktuBuka: DateTime.now(),
        modalAwal: 500000,
        pendapatanTunai: 750000,
        pendapatanQris: 1200000,
        isActive: true,
        namaKasir: 'Sarah',
      );

      expect(shift.totalPendapatan, equals(1950000));
    });

    test('JenisShift.pagi has correct hours', () {
      expect(JenisShift.pagi.jamMulai, equals('07:00'));
      expect(JenisShift.pagi.jamSelesai, equals('15:00'));
    });

    test('JenisShift.sore has correct hours', () {
      expect(JenisShift.sore.jamMulai, equals('15:00'));
      expect(JenisShift.sore.jamSelesai, equals('23:00'));
    });
  });

  // ── Transaction / Cart Tests ─────────────────────────────────────
  group('CartItem', () {
    test('subtotal = harga x kuantitas', () {
      final item = CartItem(
        menuId: 'm1',
        namaMenu: 'Thai Tea',
        hargaSatuan: 28000,
        kuantitas: 3,
      );
      expect(item.subtotal, equals(84000));
    });

    test('copyWith updates kuantitas', () {
      final item = CartItem(
        menuId: 'm1',
        namaMenu: 'Thai Tea',
        hargaSatuan: 28000,
        kuantitas: 2,
      );
      final updated = item.copyWith(kuantitas: 5);
      expect(updated.kuantitas, equals(5));
      expect(updated.subtotal, equals(140000));
    });
  });

  group('Transaction', () {
    test('isTunai returns true for Tunai method', () {
      final tx = _makeTx(metode: 'Tunai');
      expect(tx.isTunai, isTrue);
      expect(tx.isQris, isFalse);
    });

    test('isQris returns true for QRIS method', () {
      final tx = _makeTx(metode: 'QRIS');
      expect(tx.isQris, isTrue);
      expect(tx.isTunai, isFalse);
    });

    test('jumlahItem sums all item quantities', () {
      final tx = _makeTx(metode: 'Tunai', itemQtys: [2, 3, 1]);
      expect(tx.jumlahItem, equals(6));
    });
  });

  // ── MenuItem Tests ───────────────────────────────────────────────
  group('MenuItem', () {
    test('isBestSeller returns true when label is Best Seller', () {
      final item = _makeMenu(label: 'Best Seller');
      expect(item.isBestSeller, isTrue);
      expect(item.isRekomendasi, isFalse);
    });

    test('hasLabel returns false when label is empty', () {
      final item = _makeMenu(label: '');
      expect(item.hasLabel, isFalse);
    });

    test('copyWith preserves unchanged fields', () {
      final item = _makeMenu(label: 'Best Seller');
      final updated = item.copyWith(harga: 30000);
      expect(updated.namaMenu, equals(item.namaMenu));
      expect(updated.harga, equals(30000));
      expect(updated.label, equals('Best Seller'));
    });
  });

  // ── Formatter Tests ──────────────────────────────────────────────
  group('CurrencyFormatter', () {
    test('formats integer correctly', () {
      expect(CurrencyFormatter.format(28000), contains('28.000'));
    });

    test('compact returns jt for millions', () {
      expect(CurrencyFormatter.compact(2450000), contains('jt'));
    });

    test('compact returns rb for thousands', () {
      expect(CurrencyFormatter.compact(850000), contains('rb'));
    });
  });
}

// ── Helpers ────────────────────────────────────────────────────────
Transaction _makeTx({
  required String metode,
  List<int> itemQtys = const [1],
}) {
  final items = itemQtys
      .map((qty) => TransactionDetail(
            id: 'td1',
            transactionId: 'tx1',
            menuId: 'm1',
            namaMenu: 'Item',
            kuantitas: qty,
            hargaSatuan: 25000,
            subtotal: (25000 * qty).toDouble(),
          ))
      .toList();

  return Transaction(
    id: 'tx1',
    shiftId: 's1',
    totalPembayaran: 50000,
    jumlahBayar: metode == 'Tunai' ? 60000 : 50000,
    kembalian: metode == 'Tunai' ? 10000 : 0,
    metodeBayar: metode,
    waktuTransaksi: DateTime.now(),
    status: 'Selesai',
    items: items,
    nomorStruk: 'KPO-001',
  );
}

MenuItem _makeMenu({required String label}) {
  return MenuItem(
    id: 'm1',
    namaMenu: 'Thai Tea',
    kategori: 'Authentic',
    harga: 28000,
    label: label,
    createdAt: DateTime.now(),
  );
}
