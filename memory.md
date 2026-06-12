# 🧋 MEMORY.md — KaKo Thai Tea POS
> Dokumen handoff untuk melanjutkan development di sesi berikutnya.
> Dibuat otomatis pada sesi ke-6 pengembangan.

---

## 📁 Lokasi File Project

**File ZIP terbaru:** `kako_pos_flutter_complete.zip` (di folder outputs)

---

## ✅ Riwayat Pengerjaan

### Sesi 1–3
- Setup awal project: Firebase, Riverpod, GoRouter, AppTheme (Emerald & Roast Dark).
- Semua model (MenuItem, Shift, Transaction), semua service dasar.
- Semua screen: Dashboard, Kasir, Menu Manajemen, Shift, Laporan, Pengaturan.

### Sesi 4
- Fitur Pengeluaran Harian: tombol "Tambah Pengeluaran" di kartu shift aktif.
- Grafik Penjualan Mingguan (`fl_chart` BarChart) di Dashboard.

### Sesi 5
- **Riwayat Pengeluaran (Expense Log List)** ✅ SELESAI
  - `ShiftService.streamExpenses(shiftId)` — stream realtime subcollection `shifts/{id}/expenses`.
  - Widget `_ExpenseLogList` di `shift_screen.dart`.

### Sesi 6 (ini)
- **Laporan PDF Export** ✅ SELESAI
  - Package baru: `pdf: ^3.10.7` + `printing: ^5.12.0` ditambah ke `pubspec.yaml`.
  - File baru: `lib/services/pdf_export_service.dart` — class `PdfExportService`.
    - `exportDailyReport(date, transactions, businessName, businessAddress)`.
    - Layout PDF: Header (nama bisnis + tanggal), Summary Cards (Total/Tunai/QRIS), Tabel Transaksi, Rincian Item per Transaksi, Footer (halaman + timestamp).
    - Mendukung Web (preview via `Printing.layoutPdf`) dan Mobile (`Printing.sharePdf`).
  - Update `lib/screens/laporan/laporan_screen.dart`:
    - `_isExporting` state baru.
    - Tombol ikon PDF (`Icons.picture_as_pdf_outlined`) di AppBar.
    - Disable tombol saat tidak ada transaksi atau sedang proses.
    - Method `_exportPdf(transactions)` memanggil service + error handling.

---

## ⚠️ Setup Wajib (belum berubah)
1. `flutterfire configure` — generate `lib/firebase_options.dart`
2. Buat project Firebase, aktifkan Auth/Firestore/Storage
3. `firebase deploy --only firestore:rules,storage:rules`
4. `dart run scripts/seed_firestore.dart`
5. `flutter pub get` — **pastikan `pdf`, `printing`, `fl_chart` sudah terpasang**

### ⚠️ Firestore Index yang mungkin dibutuhkan
- `getWeeklySales()` — composite index `waktu_transaksi` + `status`.
- `streamExpenses()` — `orderBy('waktu')` pada subcollection, biasanya tidak perlu index.

---

## 📋 Sisa Daftar Opsional / Enhancement

- [ ] Tambah gambar logo ke `assets/images/logo.png` *(butuh file gambar asli)*
- [ ] Animasi Lottie ke `assets/lottie/` *(butuh file .json Lottie)*
- [ ] Ikon launcher Android/iOS *(butuh asset icon, pakai flutter_launcher_icons)*
- [ ] Signing keystore untuk release APK *(keygen manual)*
- [ ] Multi-kasir / multi-user support *(role-based: owner vs kasir, Firestore rules update)*
- [ ] Notifikasi shift reminder *(`flutter_local_notifications` + scheduling)*
- [x] ~~Laporan PDF export~~ ✅ Sesi 6

---

## 🔄 Cara Melanjutkan di Sesi Berikutnya

Upload `memory.md` ini + ZIP project terbaru ke Claude, lalu minta:
> "Lanjutkan development KaKo POS dari memory.md. Yang perlu dilakukan: [pilih dari daftar opsional]"

```bash
unzip kako_pos_flutter_complete.zip
cd kako_pos
flutter pub get          # pastikan pdf + printing terinstall
flutterfire configure    # jika belum
flutter run -d chrome
```

---

## 📦 Packages yang Digunakan

```yaml
firebase_core, firebase_auth, cloud_firestore, firebase_storage
flutter_riverpod, go_router
fl_chart          # sesi 4 — grafik mingguan
pdf, printing     # sesi 6 — export laporan harian PDF
image_picker, blue_thermal_printer, esc_pos_utils
url_launcher, google_fonts, gap, intl
uuid, shared_preferences, connectivity_plus, permission_handler
```

---

## 🗂️ File Baru/Dimodifikasi di Sesi 6

| File | Perubahan |
|------|-----------|
| `pubspec.yaml` | +`pdf ^3.10.7`, +`printing ^5.12.0` |
| `lib/services/pdf_export_service.dart` | **BARU** — class PdfExportService |
| `lib/screens/laporan/laporan_screen.dart` | +import pdf service, +`_isExporting`, +tombol PDF di AppBar, +`_exportPdf()` |

---

*Memory.md diupdate: Sesi 6 — Laporan PDF Export selesai*
