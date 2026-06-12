import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/shift.dart';
import '../utils/formatters.dart';

class ShiftService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference get _shiftsRef => _db.collection('shifts');

  // Cek apakah ada shift aktif saat ini
  Future<Shift?> getActiveShift() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) return null;

      final query = await _shiftsRef
          .where('user_id', isEqualTo: userId)
          .where('is_active', isEqualTo: true)
          .orderBy('waktu_buka', descending: true)
          .limit(1)
          .get();

      if (query.docs.isEmpty) return null;
      return Shift.fromFirestore(query.docs.first);
    } catch (e) {
      throw Exception('Gagal mengambil data shift aktif: $e');
    }
  }

  // Stream shift aktif untuk realtime update
  Stream<Shift?> streamActiveShift() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value(null);

    return _shiftsRef
        .where('user_id', isEqualTo: userId)
        .where('is_active', isEqualTo: true)
        .orderBy('waktu_buka', descending: true)
        .limit(1)
        .snapshots()
        .map((snap) {
      if (snap.docs.isEmpty) return null;
      return Shift.fromFirestore(snap.docs.first);
    });
  }

  // Buka shift baru
  Future<Shift> openShift({
    required JenisShift jenisShift,
    required double modalAwal,
  }) async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) throw Exception('Pengguna belum login');

    // Pastikan tidak ada shift aktif sebelumnya
    final existing = await getActiveShift();
    if (existing != null) {
      throw Exception('Shift sudah aktif. Tutup shift sebelumnya terlebih dahulu.');
    }

    final namaKasir = _auth.currentUser?.displayName ?? 'Kasir';
    final now = DateTime.now();

    final docRef = await _shiftsRef.add({
      'user_id': userId,
      'jenis_shift': jenisShift.label,
      'waktu_buka': Timestamp.fromDate(now),
      'waktu_tutup': null,
      'modal_awal': modalAwal,
      'pengeluaran_harian': 0,
      'pendapatan_tunai': 0,
      'pendapatan_qris': 0,
      'is_active': true,
      'nama_kasir': namaKasir,
    });

    final doc = await docRef.get();
    return Shift.fromFirestore(doc);
  }

  // Tutup shift
  Future<Shift> closeShift(String shiftId) async {
    final now = DateTime.now();
    await _shiftsRef.doc(shiftId).update({
      'waktu_tutup': Timestamp.fromDate(now),
      'is_active': false,
    });
    final doc = await _shiftsRef.doc(shiftId).get();
    return Shift.fromFirestore(doc);
  }

  // Update pendapatan setelah transaksi
  Future<void> updateShiftRevenue({
    required String shiftId,
    required double amount,
    required bool isTunai,
  }) async {
    final field = isTunai ? 'pendapatan_tunai' : 'pendapatan_qris';
    await _shiftsRef.doc(shiftId).update({
      field: FieldValue.increment(amount),
    });
  }

  // Update pengeluaran shift
  Future<void> addExpense({
    required String shiftId,
    required double amount,
    String keterangan = '',
  }) async {
    await _shiftsRef.doc(shiftId).update({
      'pengeluaran_harian': FieldValue.increment(amount),
    });
    await _shiftsRef.doc(shiftId).collection('expenses').add({
      'amount': amount,
      'keterangan': keterangan,
      'waktu': Timestamp.fromDate(DateTime.now()),
    });
  }

  // Stream riwayat shift
  Stream<List<Shift>> streamShiftHistory({int limit = 10}) {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return Stream.value([]);

    return _shiftsRef
        .where('user_id', isEqualTo: userId)
        .orderBy('waktu_buka', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map((d) => Shift.fromFirestore(d)).toList());
  }

  // Ambil statistik hari ini
  Future<Map<String, dynamic>> getTodayStats() async {
    final userId = _auth.currentUser?.uid;
    if (userId == null) return {};

    final today = DateTime.now();
    final startOfDay = DateTime(today.year, today.month, today.day);
    final endOfDay = startOfDay.add(const Duration(days: 1));

    final query = await _db
        .collection('transactions')
        .where('waktu_transaksi',
            isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('waktu_transaksi',
            isLessThan: Timestamp.fromDate(endOfDay))
        .where('status', isEqualTo: 'Selesai')
        .get();

    double totalPenjualan = 0;
    double totalTunai = 0;
    double totalQris = 0;
    int jumlahTransaksi = 0;
    int jumlahTunai = 0;
    int jumlahQris = 0;

    for (final doc in query.docs) {
      final data = doc.data();
      final amount = (data['total_pembayaran'] ?? 0).toDouble();
      final metode = data['metode_bayar'] ?? 'Tunai';

      totalPenjualan += amount;
      jumlahTransaksi++;

      if (metode == 'Tunai') {
        totalTunai += amount;
        jumlahTunai++;
      } else {
        totalQris += amount;
        jumlahQris++;
      }
    }

    return {
      'total_penjualan': totalPenjualan,
      'total_tunai': totalTunai,
      'total_qris': totalQris,
      'jumlah_transaksi': jumlahTransaksi,
      'jumlah_tunai': jumlahTunai,
      'jumlah_qris': jumlahQris,
    };
  }

  // Ambil total penjualan 7 hari terakhir (untuk grafik mingguan)
  Future<List<Map<String, dynamic>>> getWeeklySales() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final start = today.subtract(const Duration(days: 6));

    final query = await _db
        .collection('transactions')
        .where('waktu_transaksi', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
        .where('waktu_transaksi', isLessThan: Timestamp.fromDate(today.add(const Duration(days: 1))))
        .where('status', isEqualTo: 'Selesai')
        .get();

    final Map<String, double> dailyTotals = {};
    for (int i = 0; i < 7; i++) {
      final day = start.add(Duration(days: i));
      final key = '${day.year}-${day.month}-${day.day}';
      dailyTotals[key] = 0;
    }

    for (final doc in query.docs) {
      final data = doc.data();
      final waktu = (data['waktu_transaksi'] as Timestamp).toDate();
      final key = '${waktu.year}-${waktu.month}-${waktu.day}';
      final amount = (data['total_pembayaran'] ?? 0).toDouble();
      dailyTotals[key] = (dailyTotals[key] ?? 0) + amount;
    }

    return List.generate(7, (i) {
      final day = start.add(Duration(days: i));
      final key = '${day.year}-${day.month}-${day.day}';
      return {
        'date': day,
        'total': dailyTotals[key] ?? 0.0,
      };
    });
  }

  // Stream daftar pengeluaran untuk sebuah shift
  Stream<List<Map<String, dynamic>>> streamExpenses(String shiftId) {
    return _shiftsRef
        .doc(shiftId)
        .collection('expenses')
        .orderBy('waktu', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) {
              final data = d.data();
              return {
                'id': d.id,
                'amount': (data['amount'] ?? 0).toDouble(),
                'keterangan': data['keterangan'] ?? '',
                'waktu': (data['waktu'] as Timestamp).toDate(),
              };
            }).toList());
  }
}
