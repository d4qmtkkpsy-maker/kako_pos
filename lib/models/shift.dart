import 'package:cloud_firestore/cloud_firestore.dart';

enum JenisShift {
  pagi('Shift Pagi', '07:00', '15:00'),
  sore('Shift Sore', '15:00', '23:00');

  const JenisShift(this.label, this.jamMulai, this.jamSelesai);
  final String label;
  final String jamMulai;
  final String jamSelesai;
}

enum ShiftStatus {
  aktif,
  tutup,
}

class Shift {
  final String id;
  final String userId;
  final String jenisShift;
  final DateTime waktuBuka;
  final DateTime? waktuTutup;
  final double modalAwal;
  final double pengeluaranHarian;
  final double pendapatanTunai;
  final double pendapatanQris;
  final bool isActive;
  final String namaKasir;

  Shift({
    required this.id,
    required this.userId,
    required this.jenisShift,
    required this.waktuBuka,
    this.waktuTutup,
    required this.modalAwal,
    this.pengeluaranHarian = 0,
    this.pendapatanTunai = 0,
    this.pendapatanQris = 0,
    this.isActive = true,
    required this.namaKasir,
  });

  factory Shift.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Shift(
      id: doc.id,
      userId: data['user_id'] ?? '',
      jenisShift: data['jenis_shift'] ?? 'Shift Pagi',
      waktuBuka: (data['waktu_buka'] as Timestamp).toDate(),
      waktuTutup: (data['waktu_tutup'] as Timestamp?)?.toDate(),
      modalAwal: (data['modal_awal'] ?? 0).toDouble(),
      pengeluaranHarian: (data['pengeluaran_harian'] ?? 0).toDouble(),
      pendapatanTunai: (data['pendapatan_tunai'] ?? 0).toDouble(),
      pendapatanQris: (data['pendapatan_qris'] ?? 0).toDouble(),
      isActive: data['is_active'] ?? false,
      namaKasir: data['nama_kasir'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
    'user_id': userId,
    'jenis_shift': jenisShift,
    'waktu_buka': Timestamp.fromDate(waktuBuka),
    'waktu_tutup': waktuTutup != null ? Timestamp.fromDate(waktuTutup!) : null,
    'modal_awal': modalAwal,
    'pengeluaran_harian': pengeluaranHarian,
    'pendapatan_tunai': pendapatanTunai,
    'pendapatan_qris': pendapatanQris,
    'is_active': isActive,
    'nama_kasir': namaKasir,
  };

  // Rumus: Modal Awal + Pendapatan Tunai - Pengeluaran Harian
  double get pendapatanBersih =>
      modalAwal + pendapatanTunai - pengeluaranHarian;

  double get totalPendapatan => pendapatanTunai + pendapatanQris;

  Shift copyWith({
    String? id,
    String? userId,
    String? jenisShift,
    DateTime? waktuBuka,
    DateTime? waktuTutup,
    double? modalAwal,
    double? pengeluaranHarian,
    double? pendapatanTunai,
    double? pendapatanQris,
    bool? isActive,
    String? namaKasir,
  }) => Shift(
    id: id ?? this.id,
    userId: userId ?? this.userId,
    jenisShift: jenisShift ?? this.jenisShift,
    waktuBuka: waktuBuka ?? this.waktuBuka,
    waktuTutup: waktuTutup ?? this.waktuTutup,
    modalAwal: modalAwal ?? this.modalAwal,
    pengeluaranHarian: pengeluaranHarian ?? this.pengeluaranHarian,
    pendapatanTunai: pendapatanTunai ?? this.pendapatanTunai,
    pendapatanQris: pendapatanQris ?? this.pendapatanQris,
    isActive: isActive ?? this.isActive,
    namaKasir: namaKasir ?? this.namaKasir,
  );
}
