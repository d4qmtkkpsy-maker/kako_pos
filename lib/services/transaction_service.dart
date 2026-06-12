import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../models/transaction.dart';
import '../models/shift.dart';
import 'shift_service.dart';
import 'printer_service.dart';

class TransactionService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final ShiftService _shiftService = ShiftService();
  final PrinterService _printerService = PrinterService();
  final ImagePicker _imagePicker = ImagePicker();
  static const _uuid = Uuid();

  CollectionReference get _txRef => _db.collection('transactions');

  // Proses pembayaran TUNAI
  Future<Transaction> processCashPayment({
    required List<CartItem> cart,
    required double jumlahBayar,
    required Shift shift,
  }) async {
    final total = cart.fold(0.0, (sum, item) => sum + item.subtotal);
    final kembalian = jumlahBayar - total;

    if (kembalian < 0) {
      throw Exception('Jumlah pembayaran kurang dari total transaksi');
    }

    final transaction = await _saveTransaction(
      cart: cart,
      total: total,
      jumlahBayar: jumlahBayar,
      kembalian: kembalian,
      metode: MetodeBayar.tunai,
      shift: shift,
    );

    // Update shift revenue
    await _shiftService.updateShiftRevenue(
      shiftId: shift.id,
      amount: total,
      isTunai: true,
    );

    // Cetak struk langsung
    await _printerService.printReceipt(transaction);

    return transaction;
  }

  // Proses pembayaran QRIS
  Future<Transaction> processQrisPayment({
    required List<CartItem> cart,
    required Shift shift,
    required String ownerWhatsApp,
  }) async {
    final total = cart.fold(0.0, (sum, item) => sum + item.subtotal);
    final nomorStruk = _generateNomorStruk();

    // Step 1: Buka kamera dan ambil foto bukti
    final XFile? photo = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
      maxWidth: 1280,
    );

    if (photo == null) {
      throw Exception('Foto bukti QRIS tidak diambil. Transaksi dibatalkan.');
    }

    // Step 2: Upload foto ke Firebase Storage
    final String? buktiUrl = await _uploadQrisProof(
      photo: photo,
      nomorStruk: nomorStruk,
    );

    if (buktiUrl == null) {
      throw Exception('Gagal mengupload bukti QRIS. Coba lagi.');
    }

    // Step 3: Simpan transaksi ke Firestore
    final transaction = await _saveTransaction(
      cart: cart,
      total: total,
      jumlahBayar: total,
      kembalian: 0,
      metode: MetodeBayar.qris,
      shift: shift,
      buktiUrl: buktiUrl,
      nomorStruk: nomorStruk,
    );

    // Update shift revenue
    await _shiftService.updateShiftRevenue(
      shiftId: shift.id,
      amount: total,
      isTunai: false,
    );

    // Step 4: Buka WhatsApp dengan link bukti
    await _sendQrisToWhatsApp(
      nomorStruk: nomorStruk,
      buktiUrl: buktiUrl,
      total: total,
      ownerWhatsApp: ownerWhatsApp,
    );

    // Step 5: Cetak struk
    await _printerService.printReceipt(transaction);

    return transaction;
  }

  // Upload bukti QRIS ke Firebase Storage (web & mobile compatible)
  Future<String?> _uploadQrisProof({
    required XFile photo,
    required String nomorStruk,
  }) async {
    try {
      final ref = _storage.ref('qris_proofs/$nomorStruk.jpg');
      UploadTask uploadTask;

      if (kIsWeb) {
        // Web: gunakan bytes karena dart:io File tidak tersedia
        final bytes = await photo.readAsBytes();
        uploadTask = ref.putData(
          bytes,
          SettableMetadata(contentType: 'image/jpeg'),
        );
      } else {
        // Mobile/Desktop: gunakan File dari dart:io
        uploadTask = ref.putFile(
          File(photo.path),
          SettableMetadata(contentType: 'image/jpeg'),
        );
      }

      final snapshot = await uploadTask;
      return await snapshot.ref.getDownloadURL();
    } catch (e) {
      return null;
    }
  }

  // Kirim bukti ke WhatsApp
  Future<void> _sendQrisToWhatsApp({
    required String nomorStruk,
    required String buktiUrl,
    required double total,
    required String ownerWhatsApp,
  }) async {
    final nomor = ownerWhatsApp.replaceAll('+', '').replaceAll(' ', '');
    final pesan = Uri.encodeComponent(
      'Bukti Pembayaran QRIS\n'
      'No. Struk: $nomorStruk\n'
      'Total: Rp ${total.toStringAsFixed(0)}\n'
      'Bukti: $buktiUrl',
    );

    final waUrl = 'https://wa.me/$nomor?text=$pesan';
    final uri = Uri.parse(waUrl);

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } else {
      throw Exception('Tidak dapat membuka WhatsApp. Pastikan aplikasi terinstall.');
    }
  }

  // Simpan transaksi ke Firestore
  Future<Transaction> _saveTransaction({
    required List<CartItem> cart,
    required double total,
    required double jumlahBayar,
    required double kembalian,
    required MetodeBayar metode,
    required Shift shift,
    String? buktiUrl,
    String? nomorStruk,
  }) async {
    final userId = _auth.currentUser?.uid;
    final txId = _uuid.v4();
    final nomor = nomorStruk ?? _generateNomorStruk();

    final items = cart
        .map((e) => TransactionDetail(
              id: _uuid.v4(),
              transactionId: txId,
              menuId: e.menuId,
              namaMenu: e.namaMenu,
              kuantitas: e.kuantitas,
              hargaSatuan: e.hargaSatuan,
              subtotal: e.subtotal,
            ))
        .toList();

    final txData = {
      'shift_id': shift.id,
      'user_id': userId,
      'total_pembayaran': total,
      'jumlah_bayar': jumlahBayar,
      'kembalian': kembalian,
      'metode_bayar': metode.label,
      'bukti_qris_url': buktiUrl,
      'waktu_transaksi': Timestamp.fromDate(DateTime.now()),
      'status': StatusTransaksi.selesai.label,
      'items': items.map((e) => e.toMap()).toList(),
      'nomor_struk': nomor,
    };

    final docRef = await _txRef.doc(txId).set(txData).then((_) => _txRef.doc(txId));
    final doc = await docRef.get();
    return Transaction.fromFirestore(doc);
  }

  // Stream transaksi untuk laporan
  Stream<List<Transaction>> streamTransactions({
    String? shiftId,
    DateTime? tanggal,
    int limit = 50,
  }) {
    Query query = _txRef.orderBy('waktu_transaksi', descending: true);

    if (shiftId != null) {
      query = query.where('shift_id', isEqualTo: shiftId);
    }

    if (tanggal != null) {
      final start = DateTime(tanggal.year, tanggal.month, tanggal.day);
      final end = start.add(const Duration(days: 1));
      query = query
          .where('waktu_transaksi', isGreaterThanOrEqualTo: Timestamp.fromDate(start))
          .where('waktu_transaksi', isLessThan: Timestamp.fromDate(end));
    }

    return query.limit(limit).snapshots().map(
          (snap) => snap.docs.map((d) => Transaction.fromFirestore(d)).toList(),
        );
  }

  // Edit pesanan
  Future<void> editTransaction(String txId, {
    required List<CartItem> newCart,
    required double newTotal,
  }) async {
    final newItems = newCart.map((e) => TransactionDetail(
      id: _uuid.v4(),
      transactionId: txId,
      menuId: e.menuId,
      namaMenu: e.namaMenu,
      kuantitas: e.kuantitas,
      hargaSatuan: e.hargaSatuan,
      subtotal: e.subtotal,
    )).toList();

    await _txRef.doc(txId).update({
      'total_pembayaran': newTotal,
      'items': newItems.map((e) => e.toMap()).toList(),
      'status': StatusTransaksi.diedit.label,
    });
  }

  // Hapus transaksi (soft delete)
  Future<void> deleteTransaction(String txId) async {
    await _txRef.doc(txId).update({
      'status': StatusTransaksi.dihapus.label,
    });
  }

  // Cetak ulang struk
  Future<void> reprintReceipt(String txId) async {
    final doc = await _txRef.doc(txId).get();
    if (!doc.exists) throw Exception('Transaksi tidak ditemukan');
    final transaction = Transaction.fromFirestore(doc);
    await _printerService.printReceipt(transaction);
  }

  String _generateNomorStruk() {
    final now = DateTime.now();
    final prefix = 'KPO';
    final date =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final time =
        '${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    return '$prefix-$date-$time';
  }
}
