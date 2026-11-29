# KosKu — Aplikasi Manajemen Kos Berbasis Peran (Android & Chrome Web)

**KosKu** adalah aplikasi manajemen kos tunggal berbasis **Flutter (Material 3)**, **Riverpod**, dan **Firebase** dengan dua peran utama: **Pemilik Kos (`pemilik`)** dan **Penghuni (`penghuni`)**. Proyek ini dikembangkan secara paralel oleh **tim 3 orang** sebagai Tugas Akhir mata kuliah **Pemrograman Mobile** dengan target rilis **APK / AAB Android** (serta dukungan eksekusi cepat di **Chrome Web** untuk pengembangan harian).

---

## 1. Ringkasan Arsitektur & Fitur MVP

Struktur kode dipisahkan secara tegas berdasarkan lapisan tanggung jawab (`models/`, `services/`, `providers/`) dan peran antarmuka (`features/auth/`, `features/owner/`, `features/resident/`) agar kolaborasi 3 branch bebas konflik *merge*.

### Alur Inti MVP
1. **Autentikasi & Pengalihan Peran (`AuthGate`)**
   - Masuk dan daftar menggunakan Email & Kata Sandi (Firebase Auth).
   - Pengalihan otomatis ke `OwnerHomeScreen` (`pemilik`) atau `ResidentHomeScreen` (`penghuni`) berdasarkan dokumen `users/{uid}` di Cloud Firestore.
2. **Manajemen Kamar & Onboarding Kode Undangan / QR**
   - Pemilik menambah/mengubah kamar, harga sewa, status (`kosong`, `terisi`, `perbaikan`), serta menyalin atau memperbarui 6 karakter kode undangan kamar.
   - Penghuni memasukkan kode undangan melalui `JoinRoomSheet` untuk menghubungkan akunnya ke kamar secara atomik (`WriteBatch`).
3. **Tagihan Bulanan & Verifikasi Bukti Pembayaran**
   - Pemilik menerbitkan tagihan bulanan untuk kamar `terisi`.
   - Penghuni mengirim konfirmasi pembayaran (`belum_bayar` -> `menunggu_verifikasi`) beserta catatan transfer/tautan bukti bayar.
   - Pemilik memeriksa dan memverifikasi tagihan (`lunas` atau dikembalikan ke `belum_bayar`).
4. **Pelaporan Keluhan Fasilitas & Pengumuman Kos**
   - Penghuni melaporkan kerusakan fasilitas beserta kategori dan tingkat urgensi (`rendah`, `sedang`, `tinggi`, `darurat`).
   - Pemilik memperbarui progres penanganan (`menunggu` -> `diproses` -> `selesai`) serta menyiarkan pengumuman ke seluruh penghuni.

### Standarisasi Istilah Status (`lib/core/constants/app_statuses.dart`)
| Entitas | Nilai Field Resmi di Firestore | Label Antarmuka |
| :--- | :--- | :--- |
| **Peran (`role`)** | `pemilik`, `penghuni` | Pemilik Kos, Penghuni |
| **Kamar (`status`)** | `kosong`, `terisi`, `perbaikan` | Kosong, Terisi, Perbaikan |
| **Tagihan (`status`)** | `belum_bayar`, `menunggu_verifikasi`, `lunas` | Belum Bayar, Menunggu Verifikasi, Lunas |
| **Keluhan (`status`)** | `menunggu`, `diproses`, `selesai` | Menunggu, Diproses, Selesai |
| **Urgensi (`urgency`)** | `rendah`, `sedang`, `tinggi`, `darurat` | Rendah, Sedang, Tinggi, Darurat |

### Struktur Direktori `lib/`
```text
lib/
├── main.dart
├── firebase_options.dart
├── core/
│   ├── constants/
│   │   ├── app_colors.dart
│   │   ├── app_statuses.dart
│   │   └── firestore_collections.dart
│   ├── theme/
│   │   └── app_theme.dart
│   ├── utils/
│   │   ├── currency_formatter.dart
│   │   └── date_formatter.dart
│   └── widgets/
│       └── role_bottom_nav.dart
├── models/
│   ├── user_model.dart
│   ├── room_model.dart
│   ├── bill_model.dart
│   ├── complaint_model.dart
│   └── announcement_model.dart
├── services/
│   ├── auth_service.dart
│   └── firestore_service.dart
├── providers/
│   ├── auth_provider.dart
│   ├── rooms_provider.dart
│   ├── bills_provider.dart
│   ├── complaints_provider.dart
│   └── announcements_provider.dart
└── features/
    ├── auth/
    │   ├── auth_gate.dart
    │   ├── login_screen.dart
    │   └── register_screen.dart
    ├── owner/
    │   ├── owner_home_screen.dart
    │   ├── owner_rooms_screen.dart
    │   ├── owner_bills_screen.dart
    │   ├── owner_complaints_screen.dart
    │   └── owner_announcement_dialog.dart
    └── resident/
        ├── resident_home_screen.dart
        ├── join_room_sheet.dart
        ├── resident_bills_screen.dart
        ├── resident_complaints_screen.dart
        └── resident_info_dialog.dart
```

---

## 2. Daftar Dependensi Utama

| Paket | Kegunaan |
| :--- | :--- |
| `flutter_riverpod` | State management reaktif dan injeksi dependensi (`Provider`, `StreamProvider`, `Notifier`, `AsyncNotifier`). |
| `firebase_core` | Inisialisasi koneksi aplikasi Flutter ke proyek Firebase (`kosku-520b9`). |
| `firebase_auth` | Autentikasi pengguna berbasis Email dan Kata Sandi. |
| `cloud_firestore` | Database NoSQL real-time untuk profil pengguna, kamar, tagihan, keluhan, dan pengumuman. |
| `intl` | Pemformatan nominal mata uang Rupiah (`Rp`). |

---

## 3. Langkah Setup & Eksekusi Lokal

Proyek ini telah terhubung ke proyek Firebase **`kosku-520b9`** (Android & Chrome Web). Anggota tim yang baru meng-*clone* repositori cukup menjalankan:

```bash
# 1. Unduh dependensi paket
flutter pub get

# 2. Pastikan analisis kode statis & unit test lulus
flutter analyze
flutter test

# 3a. Jalankan cepat lewat Chrome (hemat RAM untuk pengembangan harian)
flutter run -d chrome

# 3b. Jalankan pada HP Android / Emulator Android
flutter run

# 4. Bangun paket rilis APK / AAB Android
flutter build apk --release
flutter build appbundle --release
```

Jika aturan keamanan di `firestore.rules` diperbarui oleh tim Back-End, unggah ke Firebase melalui Firebase Console (tab **Firestore -> Rules**) atau jalankan:
```bash
firebase deploy --only firestore:rules
```

---

## 4. Pembagian Kerja & Aturan Branch Git (Tim 3 Orang)

Untuk meminimalkan konflik *merge*, setiap anggota tim bekerja pada branch terpisah dengan batas kepemilikan direktori yang jelas:

| Peran Tim | Nama Branch | Kepemilikan Direktori Utama |
| :--- | :--- | :--- |
| **Back-End & Auth** | `feature/backend-firebase` | `lib/models/`, `lib/services/`, `lib/providers/`, `lib/features/auth/`, `lib/core/constants/app_statuses.dart`, `lib/core/constants/firestore_collections.dart`, `firestore.rules` |
| **Front-End Pemilik** | `feature/fe-owner` | `lib/features/owner/**` (Dashboard pemilik, kelola kamar & kode undangan, buat/verifikasi tagihan, kelola status keluhan, siaran pengumuman) |
| **Front-End Penghuni** | `feature/fe-resident` | `lib/features/resident/**` (Beranda penghuni, klaim kamar via kode/QR, konfirmasi pembayaran tagihan, buat keluhan fasilitas, info tata tertib kos) |

### Aturan Kolaborasi Harian
1. **Inisialisasi & Pindah ke Branch Masing-Masing:**
   ```bash
   git checkout feature/backend-firebase
   # atau:
   git checkout feature/fe-owner
   git checkout feature/fe-resident
   ```
2. **Disiplin Batas Folder:**
   - Branch `feature/fe-owner` hanya mengedit file di dalam `lib/features/owner/`.
   - Branch `feature/fe-resident` hanya mengedit file di dalam `lib/features/resident/`.
   - Bila Front-End membutuhkan provider/method baru di `lib/providers/` atau `lib/services/`, koordinasikan dengan pemegang `feature/backend-firebase` agar perubahan fondasi digabung ke `main` terlebih dahulu.
3. **Wajib Hijau Sebelum Pull Request ke `main`:**
   ```bash
   git pull origin main
   flutter pub get
   flutter analyze
   flutter test
   ```
