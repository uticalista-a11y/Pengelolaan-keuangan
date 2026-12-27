# AGENTS.md — Money Track (`flutter_pengelolaan_keuangan`)

Panduan proyek dan konteks teknis untuk AI agent yang bekerja pada repositori **Money Track**, aplikasi pengelolaan keuangan pribadi berbasis Flutter + Firebase.

## 1. Ringkasan Proyek
- **Nama Aplikasi**: Money Track (`flutter_pengelolaan_keuangan`)
- **Platform Target**: Web, Android, iOS, Windows
- **Bahasa UI**: Bahasa Indonesia
- **Tema Desain**: **Fresh Green Finance** (`lib/theme/app_theme.dart`)
  - Warna utama: `AppColors.emerald` (`#059669`), `AppColors.emeraldDark` (`#047857`), `AppColors.backgroundMint` (`#F3FAF6`), `AppColors.surfaceWhite` (`#FFFFFF`), `AppColors.textPrimary` (`#064E3B`), `AppColors.textSecondary` (`#4B6B5D`), `AppColors.borderSubtle` (`#D1E7DD`).
  - Pertahankan palet warna, gaya kartu (`CardThemeData` radius 20), dan konsistensi desain yang sudah ada saat melakukan perubahan.

## 2. Teknologi & Dependensi Utama (`pubspec.yaml`)
- **Dart/Flutter**: `sdk: ^3.13.7`, Material 3 (`useMaterial3: true`)
- **Firebase**: `firebase_core`, `firebase_auth`, `cloud_firestore`
- **Grafik & Format**: `fl_chart`, `intl`
- **Ekspor Laporan**: `pdf`, `printing`, `excel`, `path_provider`, `share_plus`

## 3. Struktur Direktori (`lib/`)
- `lib/main.dart`: Entry point aplikasi; menginisialisasi Firebase dengan `DefaultFirebaseOptions.currentPlatform`.
- `lib/firebase_options.dart`: Konfigurasi resmi FlutterFire CLI untuk proyek `pengelolaan-keuangan-36afe` (Web, Android, iOS, Windows).
- `lib/models/`
  - `income_model.dart`: Model `Income` dan enum `IncomeCategory` (`Gaji`, `Bisnis`, `Hadiah`, `Lainnya`).
  - `expense_model.dart`: Model `Expense` dan enum `ExpenseCategory` (`Makanan`, `Transportasi`, `Belanja`, `Pendidikan`, `Tagihan`, `Kesehatan`, `Lainnya`).
  - `report_model.dart`: Model `ReportTransaction` dan `MonthlyReportData` (`netBalance = totalIncome - totalExpense`).
- `lib/services/`
  - `auth_service.dart`: Autentikasi Email/Password (`FirebaseAuth.instance`), memantau `userChanges`.
  - `income_service.dart`: CRUD real-time koleksi `incomes` terikat `uid`.
  - `expense_service.dart`: CRUD real-time koleksi `expenses` terikat `uid`.
  - `report_export_service.dart`: Ekspor laporan bulanan ke PDF (`Printing.sharePdf`) dan Excel `.xlsx` (`SharePlus` + `XFile.fromData` di Web / file sementara di mobile/desktop).
- `lib/pages/`
  - `auth_wrapper.dart`: Gerbang autentikasi antara `LoginPage`/`SignUpPage` dan `HomePage`.
  - `login_page.dart`, `sign_up_page.dart`: Halaman autentikasi.
  - `home_page.dart`: Navigasi utama (Beranda, Pemasukan, Pengeluaran, Laporan) dan tombol keluar.
  - `dashboard_page.dart`: Ringkasan saldo (`totalIncome - totalExpense`), total pemasukan, total pengeluaran, dan transaksi terbaru dari stream Firestore.
  - `income_page.dart`, `income_form_page.dart`: Daftar, tambah, edit, hapus pemasukan.
  - `expense_page.dart`, `expense_form_page.dart`: Daftar, tambah, edit, hapus pengeluaran.
  - `report_page.dart`: Laporan bulanan dengan filter bulan/tahun, ringkasan, grafik (`fl_chart`), rincian transaksi, serta tombol unduh PDF & Excel.
- `lib/theme/app_theme.dart`: Konfigurasi `AppColors` dan `AppTheme`.
- `lib/utils/`: `formatters.dart`, `validators.dart`, `firestore_error_mapper.dart`.
- `lib/widgets/auth_widgets.dart`: Komponen UI autentikasi.

## 4. Konfigurasi Firebase & Cloud Firestore
- **Firebase Project ID**: `pengelolaan-keuangan-36afe`
- **Konfigurasi CLI**: `firebase.json` menunjuk ke `firestore.rules`.
- **Koleksi Firestore**:
  - `incomes`
  - `expenses`
- **Struktur Dokumen (keduanya)**:
  - `user_id` (`string`, wajib sama dengan `request.auth.uid`, immutable)
  - `nama_transaksi` (`string`, panjang 2..80 karakter)
  - `kategori` (`string`, sesuai label enum kategori)
  - `jumlah` (`int` atau `float`, `> 0`)
  - `tanggal` (`timestamp`)
  - `created_at` (`timestamp`, immutable, diisi `FieldValue.serverTimestamp()` saat `create`)
- **Aturan Payload Update**: Saat `update`, `toFirestore(isCreate: false)` hanya mengirim field yang dapat diubah (`nama_transaksi`, `kategori`, `jumlah`, `tanggal`) agar tidak memicu penolakan rule `areImmutableFieldsUnchanged(['user_id', 'created_at'])`.
- **Firestore Security Rules (`firestore.rules`)**:
  - Hanya pengguna yang sudah login (`request.auth != null`) yang dapat mengakses data.
  - Pengguna hanya dapat membaca (`where('user_id', isEqualTo: uid)`), membuat, mengubah, dan menghapus dokumen miliknya sendiri (`user_id == request.auth.uid`).
  - Semua path lain ditolak secara default (`allow read, write: if false;`).

## 5. Perintah Pengembangan
- Install dependensi: `flutter pub get`
- Analisis statis: `flutter analyze`
- Jalankan di Chrome (Web): `flutter run -d chrome`
- Build Web: `flutter build web`
- Deploy Firestore rules: `firebase deploy --only firestore:rules --project pengelolaan-keuangan-36afe`

## 6. Aturan Kerja untuk Agent
1. Jangan membuat proyek baru atau menghapus fitur/data Firebase yang sudah ada.
2. Jangan mengganti desain/tema **Fresh Green Finance** kecuali diminta secara eksplisit.
3. Jangan membuat nilai konfigurasi Firebase palsu atau placeholder.
4. Jika mengubah field atau kategori pada `Income`/`Expense`, pastikan `firestore.rules` dan `Validators` (`lib/utils/validators.dart`) ikut diperbarui dan di-deploy.
5. Setelah mengubah kode Dart, selalu jalankan `flutter analyze` untuk memastikan tidak ada error atau warning.
