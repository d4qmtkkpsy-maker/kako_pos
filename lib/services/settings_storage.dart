import 'package:shared_preferences/shared_preferences.dart';

/// Menyimpan pengaturan aplikasi secara lokal di perangkat
class SettingsStorage {
  static const _keyBusinessName = 'business_name';
  static const _keyBusinessAddress = 'business_address';
  static const _keyOwnerWhatsApp = 'owner_whatsapp';
  static const _keyAutoPrint = 'auto_print';
  static const _keyPrinterType = 'printer_type';
  static const _keyPrinterAddress = 'printer_address';
  static const _keyReceiptFooter = 'receipt_footer';

  static SharedPreferences? _prefs;

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  static SharedPreferences get _p {
    if (_prefs == null) {
      throw Exception(
        'SettingsStorage.init() belum dipanggil. Panggil di main() sebelum runApp().',
      );
    }
    return _prefs!;
  }

  // ── Getters ────────────────────────────────────────────────────
  static String get businessName =>
      _p.getString(_keyBusinessName) ?? 'KaKo Thai Tea';

  static String get businessAddress =>
      _p.getString(_keyBusinessAddress) ?? 'Jl. Contoh No. 1, Samarinda';

  static String get ownerWhatsApp =>
      _p.getString(_keyOwnerWhatsApp) ?? '+6281234567890';

  static bool get autoPrint => _p.getBool(_keyAutoPrint) ?? true;

  static String get printerType =>
      _p.getString(_keyPrinterType) ?? 'bluetooth';

  static String? get printerAddress =>
      _p.getString(_keyPrinterAddress);

  static String get receiptFooter =>
      _p.getString(_keyReceiptFooter) ??
      'Terima kasih telah berkunjung!';

  // ── Setters ────────────────────────────────────────────────────
  static Future<void> setBusinessName(String v) =>
      _p.setString(_keyBusinessName, v);

  static Future<void> setBusinessAddress(String v) =>
      _p.setString(_keyBusinessAddress, v);

  static Future<void> setOwnerWhatsApp(String v) =>
      _p.setString(_keyOwnerWhatsApp, v);

  static Future<void> setAutoPrint(bool v) =>
      _p.setBool(_keyAutoPrint, v);

  static Future<void> setPrinterType(String v) =>
      _p.setString(_keyPrinterType, v);

  static Future<void> setPrinterAddress(String v) =>
      _p.setString(_keyPrinterAddress, v);

  static Future<void> setReceiptFooter(String v) =>
      _p.setString(_keyReceiptFooter, v);

  // ── Save all at once ───────────────────────────────────────────
  static Future<void> saveAll({
    required String businessName,
    required String businessAddress,
    required String ownerWhatsApp,
    required bool autoPrint,
    required String printerType,
    String? printerAddress,
    String? receiptFooter,
  }) async {
    await Future.wait([
      setBusinessName(businessName),
      setBusinessAddress(businessAddress),
      setOwnerWhatsApp(ownerWhatsApp),
      setAutoPrint(autoPrint),
      setPrinterType(printerType),
      if (printerAddress != null) setPrinterAddress(printerAddress),
      if (receiptFooter != null) setReceiptFooter(receiptFooter),
    ]);
  }

  // ── Reset to defaults ─────────────────────────────────────────
  static Future<void> reset() async {
    final keys = [
      _keyBusinessName,
      _keyBusinessAddress,
      _keyOwnerWhatsApp,
      _keyAutoPrint,
      _keyPrinterType,
      _keyPrinterAddress,
      _keyReceiptFooter,
    ];
    for (final key in keys) {
      await _p.remove(key);
    }
  }
}
