# assets/images/

Folder ini untuk gambar statis aplikasi.

## File yang diperlukan:
- `logo.png` — Logo KaKo Thai Tea (rekomendasi: 512x512px)
- `logo_dark.png` — Versi dark mode (opsional)

## Cara menambahkan:
1. Taruh file gambar di folder ini
2. Daftarkan di `pubspec.yaml` jika file spesifik (bukan folder wildcard)
3. Gunakan: `Image.asset('assets/images/logo.png')`

Folder ini sudah terdaftar sebagai `assets/images/` di pubspec.yaml
sehingga **semua file di folder ini** otomatis tersedia.
