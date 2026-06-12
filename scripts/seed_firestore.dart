// scripts/seed_firestore.dart
// Jalankan dengan: dart run scripts/seed_firestore.dart
//
// Script ini akan mengisi Firestore dengan data menu awal
// untuk KaKo Thai Tea POS.
//
// Prasyarat:
// 1. Sudah setup firebase_options.dart
// 2. Sudah aktifkan Firestore di Firebase Console
// 3. Jalankan: dart pub get sebelum menjalankan script ini

import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../lib/firebase_options.dart';

final _menuItems = [
  // ── Authentic ─────────────────────────────────
  {
    'nama_menu': 'Iced Thai Tea Original',
    'kategori': 'Authentic',
    'harga': 25000,
    'label': 'Best Seller',
    'deskripsi': 'Thai tea klasik dengan cita rasa autentik, disajikan dingin.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Thai Milk Tea',
    'kategori': 'Authentic',
    'harga': 28000,
    'label': 'Rekomendasi',
    'deskripsi': 'Thai tea dengan sentuhan susu segar yang creamy.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Thai Tea Pandan',
    'kategori': 'Authentic',
    'harga': 27000,
    'label': '',
    'deskripsi': 'Thai tea dengan aroma pandan yang harum.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Thai Tea Taro',
    'kategori': 'Authentic',
    'harga': 29000,
    'label': '',
    'deskripsi': 'Thai tea dengan rasa taro ungu yang lembut.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },

  // ── Moodboster ─────────────────────────────────
  {
    'nama_menu': 'Brown Sugar Boba',
    'kategori': 'Moodboster',
    'harga': 35000,
    'label': 'Best Seller',
    'deskripsi': 'Minuman boba dengan gula aren yang karamel dan manis.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Matcha Latte',
    'kategori': 'Moodboster',
    'harga': 32000,
    'label': 'Rekomendasi',
    'deskripsi': 'Matcha premium dari Jepang dicampur susu segar.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Strawberry Yakult',
    'kategori': 'Moodboster',
    'harga': 30000,
    'label': '',
    'deskripsi': 'Minuman segar stroberi dengan yakult yang menyegarkan.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Passion Fruit Tea',
    'kategori': 'Moodboster',
    'harga': 33000,
    'label': 'Baru',
    'deskripsi': 'Teh segar dengan rasa passion fruit yang tropis.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },

  // ── Kopi Susu ──────────────────────────────────
  {
    'nama_menu': 'Kopi Susu Gula Aren',
    'kategori': 'Kopi Susu',
    'harga': 28000,
    'label': 'Best Seller',
    'deskripsi': 'Espresso dengan susu segar dan gula aren asli.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Kopi Susu Klasik',
    'kategori': 'Kopi Susu',
    'harga': 25000,
    'label': '',
    'deskripsi': 'Kopi susu dengan cita rasa klasik yang timeless.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Hazelnut Latte',
    'kategori': 'Kopi Susu',
    'harga': 32000,
    'label': 'Rekomendasi',
    'deskripsi': 'Latte dengan sirup hazelnut yang wangi dan manis.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Vietnamese Coffee',
    'kategori': 'Kopi Susu',
    'harga': 30000,
    'label': '',
    'deskripsi': 'Kopi ala Vietnam dengan susu kental manis.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },

  // ── Rokusi ─────────────────────────────────────
  {
    'nama_menu': 'Rokusi Special Blend',
    'kategori': 'Rokusi',
    'harga': 38000,
    'label': 'Best Seller',
    'deskripsi': 'Minuman signature dengan blend teh spesial dari Rokusi.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Rokusi Green Tea',
    'kategori': 'Rokusi',
    'harga': 35000,
    'label': '',
    'deskripsi': 'Green tea premium dari koleksi Rokusi.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
  {
    'nama_menu': 'Rokusi Oolong',
    'kategori': 'Rokusi',
    'harga': 36000,
    'label': 'Rekomendasi',
    'deskripsi': 'Oolong tea dengan aroma bunga yang elegan.',
    'image_url': null,
    'is_available': true,
    'stok': 100,
  },
];

Future<void> main() async {
  print('🚀 Memulai seed data Firestore...');

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final db = FirebaseFirestore.instance;
  final menuRef = db.collection('menu_items');

  // Cek apakah sudah ada data
  final existing = await menuRef.limit(1).get();
  if (existing.docs.isNotEmpty) {
    print('⚠️  Data menu sudah ada. Skip seeding.');
    print('   Jika ingin reset, hapus dulu semua dokumen di koleksi menu_items.');
    return;
  }

  print('📝 Menyimpan ${_menuItems.length} item menu...');

  final batch = db.batch();
  for (final item in _menuItems) {
    final doc = menuRef.doc();
    batch.set(doc, {
      ...item,
      'created_at': FieldValue.serverTimestamp(),
    });
  }
  await batch.commit();

  print('✅ Seed selesai! ${_menuItems.length} menu berhasil ditambahkan.');
  print('');
  print('Kategori:');
  final categories = _menuItems.map((m) => m['kategori']).toSet();
  for (final cat in categories) {
    final count = _menuItems.where((m) => m['kategori'] == cat).length;
    print('  • $cat: $count item');
  }
}
