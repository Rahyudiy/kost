# MCP CONTEXT — ICHA (Fitur Daftar Transaksi, Grouping Tanggal & Filter Bulan)

## 1. System Overview, Environment & Core Principles
- **Project:** Aplikasi Catatan Pengeluaran Kos (Flutter Android/iOS).
- **Developer & Branch:** Icha (wajib bekerja di branch `icha`, dibuat dari `dev` via `git checkout -b icha`).
- **Aturan Git & Konteks Lokal:**
  - File `MCP_ICHA.md` ini disimpan secara manual di folder root project khusus pada branch `icha`.
  - Sebelum mengubah kode atau menjalankan perintah Git, pastikan branch aktif adalah `icha`.
  - Dilarang `git push` langsung ke `main` atau `dev`. Penggabungan kode dilakukan lewat **Pull Request** dengan arah `base: dev` ← `compare: icha`.
- **Scope Tanggung Jawab:** **Fitur Daftar Pengeluaran** (`daftar_screen.dart`) beserta pengelompokan per tanggal, total pengeluaran harian, filter per bulan, serta aksi Ubah dan Hapus.
- **Tech Stack:** Flutter (Dart), `provider`, `intl` (`id_ID`).
- **Aturan Arsitektur:**
  - Ambil data transaksi terkelompok dan bulan aktif dari `context.watch<ExpenseProvider>()`.
  - Gunakan `AppConstants.getCategoryConfig(kategori)` untuk menampilkan ikon dan warna badge tiap kategori.
  - Gunakan `Formatters` dari `lib/utils/formatters.dart` untuk seluruh format Rupiah dan Tanggal.

## 2. Directory & File Ownership Boundaries
**File yang BOLEH dibuat/diedit oleh Icha:**
- `MCP_ICHA.md` (khusus di branch `icha`)
- `lib/screens/daftar_screen.dart`
- `lib/widgets/expense_tile.dart`
- `lib/widgets/daily_expense_group.dart` (opsional untuk komponen kartu per tanggal)

**File READ-ONLY (Gunakan kontraknya, JANGAN diubah):**
- `lib/models/expense_model.dart`
- `lib/providers/expense_provider.dart`
- `lib/utils/app_constants.dart`
- `lib/utils/formatters.dart`
- `lib/screens/form_expense_screen.dart` (cukup import untuk navigasi mode Ubah)

**File TERLARANG (JANGAN disentuh, milik Ngurah & Reina):**
- `lib/main.dart`, `lib/services/storage_service.dart`, `lib/screens/main_navigation.dart`, `lib/screens/beranda_screen.dart` (milik Ngurah)
- `lib/screens/pengaturan_screen.dart`, `lib/widgets/category_selector.dart` (milik Reina)

## 3. Kontrak Data & Navigasi yang Digunakan
- **State yang dibaca dari `ExpenseProvider`:**
  - `provider.selectedMonth` (`DateTime`)
  - `provider.groupedExpensesByDate` (`Map<String, List<ExpenseModel>>`)
  - `provider.changeMonth(DateTime newMonth)`
  - `provider.deleteExpense(String id)`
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
  - Jika pada bulan yang dipilih belum ada transaksi, tampilkan ilustrasi ikon dan pesan ramah (misal: *"Belum ada catatan pengeluaran di bulan ini"*).

## 5. Phased Execution Order
1. Bangun `DaftarScreen` dengan header filter bulan (`FR-D01`) dan empty state (`FR-D05`).
2. Bangun komponen `ExpenseTile` dan grup harian yang menghitung serta menampilkan total pengeluaran per tanggal (`FR-D02` & `FR-D03`).
3. Tambahkan interaksi Ubah (navigasi ke `FormExpenseScreen`) dan Hapus dengan dialog konfirmasi (`FR-D04`).
4. Uji perpindahan antar bulan dan pastikan total harian selalu akurat saat item ditambah/diubah/dihapus, lalu push ke branch `icha` dan buat Pull Request ke `dev`.