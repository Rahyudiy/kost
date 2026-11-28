# MCP CONTEXT — ICHA (Fitur Daftar Transaksi, Grouping Tanggal & Filter Bulan)

## 1. System Overview, Environment & Core Principles
- **Project Name:** `kost` — Aplikasi Catatan Pengeluaran Kos (Flutter Android/iOS).
- **Import Path Rule:** Seluruh import internal antar-file WAJIB menggunakan prefix `package:kost/...` (contoh: `import 'package:kost/models/expense_model.dart';`).
- **Developer & Branch:** Icha (wajib bekerja di branch `icha`, dibuat dari `dev` via `git checkout -b icha`).
- **Aturan Git & Konteks Lokal:**
  - File `MCP_ICHA.md` ini disimpan secara manual di folder root project khusus pada branch `icha`.
  - Sebelum mengubah kode atau menjalankan perintah Git, pastikan branch aktif adalah `icha`.
  - Dilarang `git push` langsung ke `main` atau `dev`. Penggabungan kode dilakukan lewat **Pull Request** dengan arah `base: dev` <- `compare: icha`.
- **Scope Tanggung Jawab:** **Fitur Daftar Pengeluaran** (`daftar_screen.dart`) beserta pengelompokan per tanggal, total pengeluaran harian, filter per bulan, serta aksi Ubah dan Hapus.
- **Tech Stack:** Flutter (Dart), `provider`, `intl` (`id_ID`), `google_fonts`.
- **Aturan Arsitektur, Assets & Typography:**
  - Ambil data transaksi terkelompok dan bulan aktif dari `context.watch<ExpenseProvider>()`.
  - Gunakan `AppConstants.getCategoryConfig(kategori)` untuk menampilkan ikon dan warna badge tiap kategori.
  - Gunakan `Formatters` dari `package:kost/utils/formatters.dart` untuk seluruh format Rupiah dan Tanggal.
  - Tipografi aplikasi sudah diatur secara global menggunakan `google_fonts` (Poppins) di `main.dart`. Jika butuh custom style, gunakan `Theme.of(context).textTheme` atau `GoogleFonts.poppins(...)`, jangan pakai `fontFamily` string manual.
  - `pubspec.yaml` dan folder `assets/` DIKUNCI. Jangan menambah/mengubah isi `pubspec.yaml` maupun menambah file aset baru secara mandiri.

## 2. Directory & File Ownership Boundaries
**File yang BOLEH dibuat/diedit oleh Icha:**
- `MCP_ICHA.md` (khusus di branch `icha`)
- `lib/screens/daftar_screen.dart`
- `lib/widgets/expense_tile.dart`
- `lib/widgets/daily_expense_group.dart` (opsional untuk komponen kartu per tanggal)

**File & Folder READ-ONLY (Gunakan kontraknya, JANGAN diubah):**
- `pubspec.yaml` & `pubspec.lock`
- `assets/` (`assets/images/`, `assets/icons/`)
- `lib/models/expense_model.dart`
- `lib/providers/expense_provider.dart`
- `lib/utils/app_constants.dart` (berisi `AppConstants` dan `AppAssets`)
- `lib/utils/formatters.dart`
- `lib/screens/form_expense_screen.dart` (cukup import untuk navigasi mode Ubah)

**File TERLARANG (JANGAN disentuh, milik Ngurah & Reina):**
- `lib/main.dart`, `lib/services/storage_service.dart`, `lib/screens/main_navigation.dart`, `lib/screens/beranda_screen.dart`, `lib/widgets/summary_card.dart`, `lib/widgets/category_pie_chart.dart` (milik Ngurah)
- `lib/screens/pengaturan_screen.dart`, `lib/widgets/category_selector.dart` (milik Reina)

## 3. Kontrak Data & Navigasi yang Digunakan
- **State yang dibaca dari `ExpenseProvider`:**
  - `provider.selectedMonth` (`DateTime`)
  - `provider.groupedExpensesByDate` (`Map<String, List<ExpenseModel>>`)
  - `provider.changeMonth(DateTime newMonth)`
  - `provider.deleteExpense(String id)`
- **Konstanta Aset (`AppAssets` dari `package:kost/utils/app_constants.dart`):**
  - `AppAssets.emptyExpenseIllustration` (`'assets/images/empty_expense.png'`) — jika ditampilkan dengan `Image.asset`, wajib sertakan `errorBuilder` ke ikon Material (misal `Icons.receipt_long_rounded`) agar tidak error apabila file PNG belum ditambahkan.
- **Navigasi ke Form Ubah (milik Reina):**
  ```dart
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => FormExpenseScreen(existingExpense: item),
    ),
  );
  ```

## 4. Functional Requirements — Daftar Pengeluaran (`FR-DAFTAR`)
- **FR-D01 (Filter Per Bulan):**
  - Bagian atas layar menampilkan selector bulan aktif menggunakan `Formatters.bulanTahun(provider.selectedMonth)` (contoh: `November 2026`).
  - Sediakan tombol navigasi bulan sebelumnya (`<`) dan bulan berikutnya (`>`) atau picker bulan yang memanggil `context.read<ExpenseProvider>().changeMonth(newDate)`.
- **FR-D02 (Grouping Per Tanggal & Total Harian):**
  - Transaksi pada bulan terpilih ditampilkan terkelompok berdasarkan tanggal (tanggal terbaru di atas).
  - Setiap header grup tanggal wajib menampilkan:
    1. Tanggal lengkap Indonesia (`Formatters.tanggalLengkap(date)`).
    2. **Total pengeluaran per hari** (hasil penjumlahan `nominal` seluruh item pada tanggal tersebut dalam format Rupiah).
- **FR-D03 (Detail Item Transaksi):**
  - Setiap item menampilkan ikon kategori (dari `AppConstants`), nama kategori, catatan singkat (jika tidak kosong), dan nominal (`Formatters.rupiah(item.nominal)`).
- **FR-D04 (Aksi Ubah & Hapus):**
  - **Ubah:** Ketuk item atau tombol edit untuk membuka `FormExpenseScreen(existingExpense: item)`.
  - **Hapus:** Sediakan tombol hapus atau `Dismissible` yang menampilkan `AlertDialog` konfirmasi ("Hapus pengeluaran ini?") sebelum memanggil `context.read<ExpenseProvider>().deleteExpense(item.id)`, lalu tampilkan `SnackBar` konfirmasi terhapus.
- **FR-D05 (Empty State):**
  - Jika pada bulan yang dipilih belum ada transaksi, tampilkan ilustrasi dari `AppAssets.emptyExpenseIllustration` (dengan `errorBuilder` fallback ke ikon Material) dan pesan ramah (misal: *"Belum ada catatan pengeluaran di bulan ini"*).

## 5. Phased Execution Order
1. Bangun `DaftarScreen` dengan header filter bulan (`FR-D01`) dan empty state aman (`FR-D05`).
2. Bangun komponen `ExpenseTile` dan grup harian yang menghitung serta menampilkan total pengeluaran per tanggal (`FR-D02` & `FR-D03`).
3. Tambahkan interaksi Ubah (navigasi ke `FormExpenseScreen`) dan Hapus dengan dialog konfirmasi (`FR-D04`).
4. Uji perpindahan antar bulan dan pastikan total harian selalu akurat saat item ditambah/diubah/dihapus, lalu push ke branch `icha` dan buat Pull Request ke `dev`.