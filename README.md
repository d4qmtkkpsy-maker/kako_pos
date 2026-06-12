# KaKo Thai Tea POS 🧋

Aplikasi Point of Sale (Kasir) untuk KaKo Thai Tea, dibangun dengan **Flutter + Firebase**, dideploy ke **Vercel**.

---

## 🏗️ Tech Stack

| Layer | Teknologi |
|---|---|
| **Frontend App** | Flutter 3.x (Android, iOS, Web, Desktop) |
| **State Management** | Riverpod 2.x |
| **Backend / Auth** | Firebase Authentication |
| **Database** | Firebase Firestore (Realtime) |
| **File Storage** | Firebase Storage (Foto QRIS & Menu) |
| **Hosting** | Vercel (Flutter Web build) |
| **Printer** | Bluetooth Thermal (blue_thermal_printer) |
| **Font** | Manrope (Google Fonts) |

---

## 🎯 Fitur Utama

### 1. 📊 Dashboard
- Statistik penjualan hari ini (Tunai & QRIS)
- Banner status shift aktif
- Tombol aksi cepat ke Kasir, Laporan, Shift

### 2. 🧾 Sistem Kasir (POS)
- List menu dengan filter kategori (Authentic, Moodboster, Kopi Susu, Rokusi)
- Manajemen keranjang belanja (tambah, kurang, hapus)
- **Alur Tunai:** Pilih Tunai → Input jumlah bayar → Hitung kembalian → Cetak struk otomatis
- **Alur QRIS:** Pilih QRIS → Buka kamera → Foto bukti → Upload Firebase Storage → Kirim WA ke pemilik → Cetak struk
- **Guard Shift:** Kasir terkunci jika shift belum dibuka

### 3. 🍵 Master Menu
- CRUD produk (tambah, edit, hapus)
- Kategori: Authentic, Moodboster, Kopi Susu, Rokusi
- Label promosi: Best Seller, Rekomendasi, Baru
- Upload gambar produk ke Firebase Storage
- Toggle ketersediaan produk

### 4. 🕐 Manajemen Shift
- Buka Shift Pagi (07:00–15:00) / Shift Sore (15:00–23:00)
- Input modal awal wajib sebelum mulai
- Tampilan real-time pendapatan tunai & QRIS selama shift
- **Kalkulasi Shift:** `Modal Awal + Tunai Masuk - Pengeluaran Harian`
- Tutup shift dengan konfirmasi
- Riwayat shift sebelumnya

### 5. 📋 Laporan & Transaksi
- Riwayat transaksi per tanggal
- Summary bar (Total, Tunai, QRIS, Jumlah transaksi)
- Edit pesanan (struk tercetak)
- Cetak ulang struk
- Hapus transaksi (soft delete)

### 6. ⚙️ Pengaturan Sistem
- Info bisnis (nama, alamat)
- Nomor WhatsApp pemilik untuk bukti QRIS
- Koneksi printer (Bluetooth / USB / Jaringan)
- Scan dan connect ke printer Bluetooth
- Test cetak struk
- Preview layout struk
- Toggle cetak otomatis

---

## 🚀 Setup & Instalasi

### Prasyarat
- Flutter SDK >= 3.0.0
- Dart SDK >= 3.0.0
- Node.js >= 18 (untuk Vercel CLI)
- Firebase project
- Vercel account

### 1. Clone dan Install Dependencies

```bash
git clone <repo-url>
cd kako_pos
flutter pub get
```

### 2. Setup Firebase

```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Login Firebase
firebase login

# Konfigurasi Firebase untuk project ini
flutterfire configure

# File lib/firebase_options.dart akan otomatis ter-generate
```

Aktifkan layanan Firebase berikut di Firebase Console:
- **Authentication** (Email/Password atau Anonymous)
- **Firestore Database**
- **Firebase Storage**

### 3. Setup Firestore Rules

```bash
firebase deploy --only firestore:rules
firebase deploy --only storage:rules
```

### 4. Jalankan Aplikasi

```bash
# Mode development
flutter run

# Web browser
flutter run -d chrome

# Android
flutter run -d android

# Desktop (Windows/macOS/Linux)
flutter run -d windows
```

### 5. Deploy ke Vercel

```bash
# Install Vercel CLI
npm i -g vercel

# Login Vercel
vercel login

# Build dan deploy
chmod +x deploy.sh
./deploy.sh

# Atau manual:
flutter build web --release
vercel --prod
```

---

## 📁 Struktur Project

```
lib/
├── main.dart                      # Entry point + Firebase init
├── firebase_options.dart          # Konfigurasi Firebase (auto-generated)
│
├── models/
│   ├── menu_item.dart             # Model produk menu
│   ├── shift.dart                 # Model shift kerja
│   └── transaction.dart          # Model transaksi & cart item
│
├── services/
│   ├── shift_service.dart         # Logic buka/tutup shift, statistik
│   ├── transaction_service.dart  # Proses bayar tunai & QRIS
│   ├── menu_service.dart          # CRUD menu produk
│   └── printer_service.dart       # Integrasi printer thermal Bluetooth
│
├── providers/
│   └── app_providers.dart         # Riverpod providers (state global)
│
├── screens/
│   ├── dashboard/                 # Layar beranda
│   ├── kasir/                     # Layar POS transaksi
│   ├── menu/                      # Manajemen produk
│   ├── shift/                     # Manajemen shift
│   ├── laporan/                   # Riwayat & laporan
│   └── pengaturan/                # Pengaturan sistem
│
└── utils/
    ├── app_theme.dart             # Tema Emerald & Roast Dark
    ├── app_router.dart            # GoRouter routing
    └── formatters.dart            # Format mata uang & tanggal
```

---

## 🎨 Design System: Emerald & Roast Dark

- **Background:** `#081612` (Midnight Espresso)
- **Surface:** `#14221E` (Deep Charcoal)
- **Primary:** `#95D3BA` (Emerald Light)
- **Primary Container:** `#064E3B` (Forest Green)
- **Font:** Manrope (Google Fonts)
- **Radius:** 8px (komponen) / 16px (kartu) / 24px (modal)

---

## 🔌 Integrasi Hardware

### Printer Thermal Bluetooth
Package: `blue_thermal_printer` + `esc_pos_utils`

Mendukung printer 58mm seperti:
- POS-5890C
- GOOJPRT PT-210
- Xprinter XP-P300

### Kamera (Bukti QRIS)
Package: `image_picker` + `camera`

Membuka kamera sistem untuk memfoto bukti pembayaran QRIS.

### WhatsApp
Package: `url_launcher`

Format URL: `https://wa.me/{nomor}?text={pesan}`

---

## 📦 Packages Utama

```yaml
firebase_core: ^2.24.2
cloud_firestore: ^4.13.6
firebase_storage: ^11.6.0
flutter_riverpod: ^2.4.9
go_router: ^13.2.0
image_picker: ^1.0.7
blue_thermal_printer: ^1.1.3
esc_pos_utils: ^1.1.0
url_launcher: ^6.2.4
google_fonts: ^6.1.0
intl: ^0.18.1
```

---

## 🔐 Keamanan

- Firestore Rules: user hanya bisa akses data sendiri
- Storage Rules: validasi tipe file dan ukuran maksimal
- Shift guard: middleware mencegah akses kasir tanpa shift aktif
- Soft delete: transaksi tidak dihapus permanen dari database

---

## 📞 Support

Untuk pertanyaan teknis, hubungi developer atau buka issue di repository.
