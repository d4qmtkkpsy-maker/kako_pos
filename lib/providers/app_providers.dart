import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/menu_item.dart';
import '../models/shift.dart';
import '../models/transaction.dart';
import '../services/shift_service.dart';
import '../services/menu_service.dart';
import '../services/transaction_service.dart';
import '../services/settings_storage.dart';

// ─── SERVICE PROVIDERS ──────────────────────────────────────────
final shiftServiceProvider = Provider<ShiftService>((ref) => ShiftService());
final menuServiceProvider = Provider<MenuService>((ref) => MenuService());
final transactionServiceProvider = Provider<TransactionService>((ref) => TransactionService());

// ─── SHIFT PROVIDERS ────────────────────────────────────────────
final activeShiftProvider = StreamProvider<Shift?>((ref) {
  final service = ref.read(shiftServiceProvider);
  return service.streamActiveShift();
});

final shiftHistoryProvider = StreamProvider<List<Shift>>((ref) {
  final service = ref.read(shiftServiceProvider);
  return service.streamShiftHistory(limit: 20);
});

// ─── MENU PROVIDERS ─────────────────────────────────────────────
final selectedKategoriProvider = StateProvider<String>((ref) => 'Semua');

final menuItemsProvider = StreamProvider.family<List<MenuItem>, String>((ref, kategori) {
  final service = ref.read(menuServiceProvider);
  return service.streamMenuItems(kategori: kategori == 'Semua' ? null : kategori);
});

final allMenuItemsProvider = StreamProvider<List<MenuItem>>((ref) {
  final service = ref.read(menuServiceProvider);
  return service.streamAllMenuItems();
});

// ─── CART PROVIDER ──────────────────────────────────────────────
class CartNotifier extends StateNotifier<List<CartItem>> {
  CartNotifier() : super([]);

  void addItem(MenuItem menu) {
    final index = state.indexWhere((item) => item.menuId == menu.id);
    if (index >= 0) {
      state = [
        for (int i = 0; i < state.length; i++)
          if (i == index)
            state[i].copyWith(kuantitas: state[i].kuantitas + 1)
          else
            state[i],
      ];
    } else {
      state = [
        ...state,
        CartItem(
          menuId: menu.id,
          namaMenu: menu.namaMenu,
          hargaSatuan: menu.harga,
        ),
      ];
    }
  }

  void removeItem(String menuId) {
    final index = state.indexWhere((item) => item.menuId == menuId);
    if (index < 0) return;

    if (state[index].kuantitas <= 1) {
      state = state.where((item) => item.menuId != menuId).toList();
    } else {
      state = [
        for (int i = 0; i < state.length; i++)
          if (i == index)
            state[i].copyWith(kuantitas: state[i].kuantitas - 1)
          else
            state[i],
      ];
    }
  }

  void deleteItem(String menuId) {
    state = state.where((item) => item.menuId != menuId).toList();
  }

  void clearCart() => state = [];

  double get total => state.fold(0, (sum, item) => sum + item.subtotal);
  int get itemCount => state.fold(0, (sum, item) => sum + item.kuantitas);
  bool get isEmpty => state.isEmpty;
}

final cartProvider = StateNotifierProvider<CartNotifier, List<CartItem>>(
  (ref) => CartNotifier(),
);

final cartTotalProvider = Provider<double>((ref) {
  final cart = ref.watch(cartProvider);
  return cart.fold(0, (sum, item) => sum + item.subtotal);
});

final cartItemCountProvider = Provider<int>((ref) {
  final cart = ref.watch(cartProvider);
  return cart.fold(0, (sum, item) => sum + item.kuantitas);
});

// ─── TRANSACTION PROVIDERS ───────────────────────────────────────
final selectedDateProvider = StateProvider<DateTime>((ref) => DateTime.now());

final transactionsProvider = StreamProvider.family<List<Transaction>, DateTime?>((ref, date) {
  final service = ref.read(transactionServiceProvider);
  return service.streamTransactions(tanggal: date);
});

// ─── SETTINGS PROVIDER ───────────────────────────────────────────
class AppSettings {
  final String businessName;
  final String businessAddress;
  final String ownerWhatsApp;
  final bool autoPrintReceipt;
  final String printerType;

  const AppSettings({
    this.businessName = 'KaKo Thai Tea',
    this.businessAddress = 'Jl. Contoh No. 1, Samarinda',
    this.ownerWhatsApp = '+6281234567890',
    this.autoPrintReceipt = true,
    this.printerType = 'bluetooth',
  });

  AppSettings copyWith({
    String? businessName,
    String? businessAddress,
    String? ownerWhatsApp,
    bool? autoPrintReceipt,
    String? printerType,
  }) => AppSettings(
    businessName: businessName ?? this.businessName,
    businessAddress: businessAddress ?? this.businessAddress,
    ownerWhatsApp: ownerWhatsApp ?? this.ownerWhatsApp,
    autoPrintReceipt: autoPrintReceipt ?? this.autoPrintReceipt,
    printerType: printerType ?? this.printerType,
  );

  /// Load from SettingsStorage (persisted SharedPreferences)
  factory AppSettings.fromStorage() => AppSettings(
    businessName: SettingsStorage.businessName,
    businessAddress: SettingsStorage.businessAddress,
    ownerWhatsApp: SettingsStorage.ownerWhatsApp,
    autoPrintReceipt: SettingsStorage.autoPrint,
    printerType: SettingsStorage.printerType,
  );
}

final appSettingsProvider = StateNotifierProvider<AppSettingsNotifier, AppSettings>(
  (ref) => AppSettingsNotifier(),
);

class AppSettingsNotifier extends StateNotifier<AppSettings> {
  /// Load persisted settings from SharedPreferences on startup
  AppSettingsNotifier() : super(AppSettings.fromStorage());

  void update(AppSettings settings) => state = settings;
  void updateWhatsApp(String number) =>
      state = state.copyWith(ownerWhatsApp: number);
  void updateBusinessName(String name) =>
      state = state.copyWith(businessName: name);
  void updateAutoPrint(bool value) =>
      state = state.copyWith(autoPrintReceipt: value);
}
