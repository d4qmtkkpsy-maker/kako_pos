# 🚀 Panduan Setup KaKo Thai Tea POS

Dokumen ini menjelaskan cara setup dari nol hingga aplikasi berjalan di Vercel.

---

## Prasyarat

Pastikan sudah terinstall:
- **Flutter SDK** ≥ 3.0 → [flutter.dev/docs/get-started/install](https://flutter.dev/docs/get-started/install)
- **Dart SDK** ≥ 3.0 (bundled dengan Flutter)
- **Node.js** ≥ 18 → [nodejs.org](https://nodejs.org)
- **Git** → [git-scm.com](https://git-scm.com)
- **Android Studio / VS Code** (pilih salah satu)

---

## Langkah 1 – Setup Firebase Project

### 1.1 Buat project Firebase
1. Buka [console.firebase.google.com](https://console.firebase.google.com)
2. Klik **Add project** → beri nama `kako-thai-tea-pos`
3. Matikan Google Analytics (opsional) → **Create project**

### 1.2 Aktifkan layanan
Aktifkan semua layanan berikut di Firebase Console:

**Authentication:**
- Pergi ke **Authentication → Sign-in method**
- Aktifkan **Email/Password**
- Aktifkan **Anonymous** (untuk mode tamu)

**Firestore Database:**
- Pergi ke **Firestore Database → Create database**
- Pilih mode **Production** (rules akan kita atur sendiri)
- Pilih region: **asia-southeast2 (Jakarta)**

**Firebase Storage:**
- Pergi ke **Storage → Get started**
- Pilih region yang sama dengan Firestore

### 1.3 Buat akun kasir pertama
- Pergi ke **Authentication → Users → Add user**
- Email: `kasir@kakotea.com`
- Password: `kasir123` (ganti setelah login pertama kali)

---

## Langkah 2 – Setup Project Flutter

```bash
# Clone atau ekstrak project
cd kako_pos_flutter

# Install dependencies
flutter pub get

# Verify setup
flutter doctor
```

---

## Langkah 3 – Konfigurasi Firebase ke Flutter

```bash
# Install FlutterFire CLI
dart pub global activate flutterfire_cli

# Login ke Firebase
firebase login

# Konfigurasi otomatis (jalankan di root project)
flutterfire configure --project=kako-thai-tea-pos
```

Pilih platform: **Android**, **iOS**, **Web** (centang semua)

File `lib/firebase_options.dart` akan **otomatis dibuat** dengan konfigurasi yang benar.

---

## Langkah 4 – Deploy Firestore & Storage Rules

```bash
# Install Firebase CLI (jika belum ada)
npm install -g firebase-tools

# Login
firebase login

# Init project (pilih Firestore dan Storage)
firebase init

# Deploy rules
firebase deploy --only firestore:rules,storage:rules
```

---

## Langkah 5 – Isi Data Menu Awal (Seed)

```bash
# Jalankan script seeder
dart run scripts/seed_firestore.dart
```

Ini akan mengisi 15 item menu (Authentic, Moodboster, Kopi Susu, Rokusi) ke Firestore.

---

## Langkah 6 – Jalankan Aplikasi Lokal

```bash
# Browser (web)
flutter run -d chrome

# Android (sambungkan device/emulator)
flutter run -d android

# Desktop Windows
flutter run -d windows

# Desktop macOS
flutter run -d macos
```

---

## Langkah 7 – Build & Deploy ke Vercel

### 7.1 Install Vercel CLI
```bash
npm install -g vercel
```

### 7.2 Login Vercel
```bash
vercel login
```

### 7.3 Build Flutter Web
```bash
flutter build web --release --web-renderer canvaskit
```

### 7.4 Deploy ke Vercel
```bash
# Pertama kali (setup project)
vercel

# Deploy production
vercel --prod
```

### 7.5 Atau gunakan script otomatis
```bash
chmod +x deploy.sh
./deploy.sh
```

---

## Langkah 8 – Setup CI/CD GitHub Actions (Opsional)

Untuk auto-deploy setiap push ke `main`:

1. Buka **GitHub Repository → Settings → Secrets and variables → Actions**
2. Tambahkan secrets berikut:

| Secret | Cara mendapatkan |
|--------|-----------------|
| `FIREBASE_OPTIONS_DART` | Isi file `lib/firebase_options.dart` |
| `VERCEL_TOKEN` | Vercel → Account Settings → Tokens |
| `VERCEL_ORG_ID` | `vercel whoami` atau dashboard Vercel |
| `VERCEL_PROJECT_ID` | `.vercel/project.json` setelah `vercel` pertama |

---

## Konfigurasi Aplikasi

Setelah login ke aplikasi, buka **Pengaturan** dan isi:

- **Nama Bisnis:** KaKo Thai Tea
- **Alamat:** *(alamat toko Anda)*
- **Nomor WhatsApp Pemilik:** *(nomor WA untuk menerima bukti QRIS)*
- **Koneksi Printer:** Pilih Bluetooth → Scan → Connect ke printer Anda

---

## Alur Penggunaan Sehari-hari

```
1. Buka aplikasi
2. Login dengan akun kasir
3. Buka Shift → Pilih Pagi/Sore → Input modal awal → Buka Shift
4. Kasir siap digunakan ✅
5. Proses pesanan di menu Kasir
6. Pilih metode bayar (Tunai / QRIS)
7. Di akhir hari → Shift → Tutup Shift
```

---

## Troubleshooting

### "Printer tidak terhubung"
- Pastikan Bluetooth aktif di perangkat
- Printer harus dalam mode pairing
- Di Android 12+, grant permission BLUETOOTH_CONNECT di System Settings

### "Tidak bisa upload foto QRIS"
- Pastikan permission Camera & Storage sudah diberikan
- Cek Firebase Storage rules sudah ter-deploy

### "Firestore permission denied"
- Jalankan ulang: `firebase deploy --only firestore:rules`
- Pastikan user sudah login (tidak anonymous untuk operasi tertentu)

### "WhatsApp tidak terbuka"
- Pastikan WhatsApp sudah terinstall di perangkat
- Cek nomor pemilik sudah diisi dengan benar di Pengaturan

---

## Stack Lengkap

```
📱 Flutter 3.x
  ├── Riverpod 2.x (state management)
  ├── GoRouter (navigation)
  ├── Google Fonts/Manrope (typography)
  └── FL Chart (grafik dashboard)

☁️ Firebase
  ├── Authentication (login kasir)
  ├── Firestore (database realtime)
  └── Storage (foto QRIS & menu)

🖨️ Hardware
  ├── blue_thermal_printer (Bluetooth printer)
  ├── image_picker / camera (foto bukti QRIS)
  └── url_launcher (WhatsApp integration)

🌐 Deployment
  └── Vercel (Flutter Web hosting)
```
