import 'package:cloud_firestore/cloud_firestore.dart';

enum MenuKategori {
  authentic('Authentic'),
  moodboster('Moodboster'),
  kopiSusu('Kopi Susu'),
  rokusi('Rokusi'),
  semua('Semua');

  const MenuKategori(this.label);
  final String label;
}

enum MenuLabel {
  bestSeller('Best Seller'),
  rekomendasi('Rekomendasi'),
  baru('Baru'),
  none('');

  const MenuLabel(this.label);
  final String label;
}

class MenuItem {
  final String id;
  final String namaMenu;
  final String kategori;
  final double harga;
  final String label;
  final String? deskripsi;
  final String? imageUrl;
  final bool isAvailable;
  final int stok;
  final DateTime createdAt;

  MenuItem({
    required this.id,
    required this.namaMenu,
    required this.kategori,
    required this.harga,
    this.label = '',
    this.deskripsi,
    this.imageUrl,
    this.isAvailable = true,
    this.stok = 0,
    required this.createdAt,
  });

  factory MenuItem.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return MenuItem(
      id: doc.id,
      namaMenu: data['nama_menu'] ?? '',
      kategori: data['kategori'] ?? 'Authentic',
      harga: (data['harga'] ?? 0).toDouble(),
      label: data['label'] ?? '',
      deskripsi: data['deskripsi'],
      imageUrl: data['image_url'],
      isAvailable: data['is_available'] ?? true,
      stok: data['stok'] ?? 0,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
    'nama_menu': namaMenu,
    'kategori': kategori,
    'harga': harga,
    'label': label,
    'deskripsi': deskripsi,
    'image_url': imageUrl,
    'is_available': isAvailable,
    'stok': stok,
    'created_at': Timestamp.fromDate(createdAt),
  };

  MenuItem copyWith({
    String? id,
    String? namaMenu,
    String? kategori,
    double? harga,
    String? label,
    String? deskripsi,
    String? imageUrl,
    bool? isAvailable,
    int? stok,
    DateTime? createdAt,
  }) => MenuItem(
    id: id ?? this.id,
    namaMenu: namaMenu ?? this.namaMenu,
    kategori: kategori ?? this.kategori,
    harga: harga ?? this.harga,
    label: label ?? this.label,
    deskripsi: deskripsi ?? this.deskripsi,
    imageUrl: imageUrl ?? this.imageUrl,
    isAvailable: isAvailable ?? this.isAvailable,
    stok: stok ?? this.stok,
    createdAt: createdAt ?? this.createdAt,
  );

  bool get isBestSeller => label == MenuLabel.bestSeller.label;
  bool get isRekomendasi => label == MenuLabel.rekomendasi.label;
  bool get hasLabel => label.isNotEmpty;
}
