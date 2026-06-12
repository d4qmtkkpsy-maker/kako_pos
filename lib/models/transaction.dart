import 'package:cloud_firestore/cloud_firestore.dart';

enum MetodeBayar {
  tunai('Tunai'),
  qris('QRIS');

  const MetodeBayar(this.label);
  final String label;
}

enum StatusTransaksi {
  selesai('Selesai'),
  dihapus('Dihapus'),
  diedit('Diedit');

  const StatusTransaksi(this.label);
  final String label;
}

class TransactionDetail {
  final String id;
  final String transactionId;
  final String menuId;
  final String namaMenu;
  final int kuantitas;
  final double hargaSatuan;
  final double subtotal;

  TransactionDetail({
    required this.id,
    required this.transactionId,
    required this.menuId,
    required this.namaMenu,
    required this.kuantitas,
    required this.hargaSatuan,
    required this.subtotal,
  });

  factory TransactionDetail.fromMap(Map<String, dynamic> data) =>
      TransactionDetail(
        id: data['id'] ?? '',
        transactionId: data['transaction_id'] ?? '',
        menuId: data['menu_id'] ?? '',
        namaMenu: data['nama_menu'] ?? '',
        kuantitas: data['kuantitas'] ?? 0,
        hargaSatuan: (data['harga_satuan'] ?? 0).toDouble(),
        subtotal: (data['subtotal'] ?? 0).toDouble(),
      );

  Map<String, dynamic> toMap() => {
    'id': id,
    'transaction_id': transactionId,
    'menu_id': menuId,
    'nama_menu': namaMenu,
    'kuantitas': kuantitas,
    'harga_satuan': hargaSatuan,
    'subtotal': subtotal,
  };
}

class Transaction {
  final String id;
  final String shiftId;
  final String? userId;
  final double totalPembayaran;
  final double jumlahBayar;
  final double kembalian;
  final String metodeBayar;
  final String? buktiQrisUrl;
  final DateTime waktuTransaksi;
  final String status;
  final List<TransactionDetail> items;
  final String nomorStruk;

  Transaction({
    required this.id,
    required this.shiftId,
    this.userId,
    required this.totalPembayaran,
    required this.jumlahBayar,
    required this.kembalian,
    required this.metodeBayar,
    this.buktiQrisUrl,
    required this.waktuTransaksi,
    required this.status,
    required this.items,
    required this.nomorStruk,
  });

  factory Transaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final rawItems = data['items'] as List<dynamic>? ?? [];
    return Transaction(
      id: doc.id,
      shiftId: data['shift_id'] ?? '',
      userId: data['user_id'],
      totalPembayaran: (data['total_pembayaran'] ?? 0).toDouble(),
      jumlahBayar: (data['jumlah_bayar'] ?? 0).toDouble(),
      kembalian: (data['kembalian'] ?? 0).toDouble(),
      metodeBayar: data['metode_bayar'] ?? 'Tunai',
      buktiQrisUrl: data['bukti_qris_url'],
      waktuTransaksi: (data['waktu_transaksi'] as Timestamp).toDate(),
      status: data['status'] ?? 'Selesai',
      items: rawItems
          .map((e) => TransactionDetail.fromMap(e as Map<String, dynamic>))
          .toList(),
      nomorStruk: data['nomor_struk'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() => {
    'shift_id': shiftId,
    'user_id': userId,
    'total_pembayaran': totalPembayaran,
    'jumlah_bayar': jumlahBayar,
    'kembalian': kembalian,
    'metode_bayar': metodeBayar,
    'bukti_qris_url': buktiQrisUrl,
    'waktu_transaksi': Timestamp.fromDate(waktuTransaksi),
    'status': status,
    'items': items.map((e) => e.toMap()).toList(),
    'nomor_struk': nomorStruk,
  };

  bool get isTunai => metodeBayar == MetodeBayar.tunai.label;
  bool get isQris => metodeBayar == MetodeBayar.qris.label;
  bool get isSelesai => status == StatusTransaksi.selesai.label;
  bool get isDihapus => status == StatusTransaksi.dihapus.label;
  int get jumlahItem => items.fold(0, (sum, item) => sum + item.kuantitas);
}

// Cart model untuk state kasir
class CartItem {
  final String menuId;
  final String namaMenu;
  final double hargaSatuan;
  int kuantitas;

  CartItem({
    required this.menuId,
    required this.namaMenu,
    required this.hargaSatuan,
    this.kuantitas = 1,
  });

  double get subtotal => hargaSatuan * kuantitas;

  CartItem copyWith({int? kuantitas}) => CartItem(
    menuId: menuId,
    namaMenu: namaMenu,
    hargaSatuan: hargaSatuan,
    kuantitas: kuantitas ?? this.kuantitas,
  );
}
