import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:uuid/uuid.dart';
import '../models/menu_item.dart';

class MenuService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  static const _uuid = Uuid();

  CollectionReference get _menuRef => _db.collection('menu_items');

  // Stream semua menu
  Stream<List<MenuItem>> streamMenuItems({String? kategori}) {
    Query query = _menuRef
        .where('is_available', isEqualTo: true)
        .orderBy('nama_menu');

    if (kategori != null && kategori != 'Semua') {
      query = query.where('kategori', isEqualTo: kategori);
    }

    return query.snapshots().map(
          (snap) => snap.docs.map((d) => MenuItem.fromFirestore(d)).toList(),
        );
  }

  // Stream semua menu termasuk tidak tersedia (untuk manajemen)
  Stream<List<MenuItem>> streamAllMenuItems() {
    return _menuRef
        .orderBy('kategori')
        .orderBy('nama_menu')
        .snapshots()
        .map((snap) => snap.docs.map((d) => MenuItem.fromFirestore(d)).toList());
  }

  // Tambah menu baru
  Future<MenuItem> addMenuItem(MenuItem item, {XFile? imageFile}) async {
    String? imageUrl;

    if (imageFile != null) {
      imageUrl = await _uploadImage(imageFile, _uuid.v4());
    }

    final newItem = item.copyWith(
      id: _uuid.v4(),
      imageUrl: imageUrl,
      createdAt: DateTime.now(),
    );

    await _menuRef.doc(newItem.id).set(newItem.toFirestore());
    return newItem;
  }

  // Edit menu
  Future<void> updateMenuItem(MenuItem item, {XFile? newImageFile}) async {
    String? imageUrl = item.imageUrl;

    if (newImageFile != null) {
      // Hapus gambar lama jika ada
      if (item.imageUrl != null) {
        await _deleteImage(item.imageUrl!);
      }
      imageUrl = await _uploadImage(newImageFile, item.id);
    }

    final updatedItem = item.copyWith(imageUrl: imageUrl);
    await _menuRef.doc(item.id).update(updatedItem.toFirestore());
  }

  // Hapus menu
  Future<void> deleteMenuItem(MenuItem item) async {
    if (item.imageUrl != null) {
      await _deleteImage(item.imageUrl!);
    }
    await _menuRef.doc(item.id).delete();
  }

  // Toggle ketersediaan menu
  Future<void> toggleAvailability(String menuId, bool isAvailable) async {
    await _menuRef.doc(menuId).update({'is_available': isAvailable});
  }

  // Upload gambar menu (web & mobile compatible)
  Future<String> _uploadImage(XFile file, String menuId) async {
    final ref = _storage.ref('menu_images/$menuId.jpg');
    UploadTask uploadTask;

    if (kIsWeb) {
      final bytes = await file.readAsBytes();
      uploadTask = ref.putData(
        bytes,
        SettableMetadata(contentType: 'image/jpeg'),
      );
    } else {
      uploadTask = ref.putFile(
        File(file.path),
        SettableMetadata(contentType: 'image/jpeg'),
      );
    }

    final snapshot = await uploadTask;
    return await snapshot.ref.getDownloadURL();
  }

  // Hapus gambar menu
  Future<void> _deleteImage(String imageUrl) async {
    try {
      final ref = _storage.refFromURL(imageUrl);
      await ref.delete();
    } catch (_) {
      // Abaikan error jika gambar tidak ditemukan
    }
  }

  // Search menu
  Future<List<MenuItem>> searchMenu(String query) async {
    final result = await _menuRef
        .where('is_available', isEqualTo: true)
        .get();

    return result.docs
        .map((d) => MenuItem.fromFirestore(d))
        .where((item) =>
            item.namaMenu.toLowerCase().contains(query.toLowerCase()) ||
            item.kategori.toLowerCase().contains(query.toLowerCase()))
        .toList();
  }
}
