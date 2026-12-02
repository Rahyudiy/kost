# MCP CONTEXT — NGURAH (Core Engine, Storage, & Fitur Beranda)

## 1. System Overview, Environment & Core Principles
- **Project Name:** `kost` — Aplikasi Catatan Pengeluaran Kos (Flutter Android/iOS).
- **Import Path Rule:** Seluruh import internal antar-file WAJIB menggunakan prefix `package:kost/...` (sesuai `name: kost` di `pubspec.yaml`).
- **Developer & Branch:** Ngurah (wajib bekerja di branch `ngurah`, dibuat dari `dev` via `git checkout -b ngurah`).
- **Aturan Git & Konteks Lokal:**
  - File `MCP_NGURAH.md` ini disimpan secara manual di folder root project khusus pada branch `ngurah`.
  - Sebelum mengubah kode atau menjalankan perintah Git, pastikan branch aktif adalah `ngurah`.
  - Dilarang `git push` langsung ke `main` atau `dev`. Penggabungan kode dilakukan lewat **Pull Request** dengan arah `base: dev` <- `compare: ngurah`.
- **Scope Tanggung Jawab:** Fondasi aplikasi (`main.dart`, `models/`, `services/`, `providers/`, `utils/`, `main_navigation.dart`), pengelolaan `pubspec.yaml` & folder `assets/`, serta **Fitur Beranda** (`beranda_screen.dart`).
- **Tech Stack:** Flutter (Dart), `provider`, `shared_preferences` (atau `sqflite`), `intl` (`id_ID`), `fl_chart`, `google_fonts`.
- **Aturan Arsitektur & Typography:**
  - Seluruh kalkulasi budget, persentase kategori, grouping tanggal, dan filter bulan WAJIB berada di dalam `ExpenseProvider`, bukan di dalam Widget.
  - Gunakan `Formatters` dari `package:kost/utils/formatters.dart` untuk seluruh tampilan Rupiah dan Tanggal.
  - Gunakan `google_fonts` (`GoogleFonts.poppinsTextTheme()` di `main.dart`) untuk tipografi global. Jangan gunakan font `.ttf` lokal di `pubspec.yaml`.
  - Jangan menambahkan package baru di `pubspec.yaml` tanpa kesepakatan tim.

## 2. Directory & File Ownership Boundaries
**File & Folder yang BOLEH dibuat/diedit oleh Ngurah:**
- `MCP_NGURAH.md` (khusus di branch `ngurah`)
- `pubspec.yaml` & `assets/` (`assets/images/`, `assets/icons/`)
- `lib/main.dart`
- `lib/models/expense_model.dart`
- `lib/services/storage_service.dart`
- `lib/providers/expense_provider.dart`
- `lib/utils/app_constants.dart`
- `lib/utils/formatters.dart`
- `lib/screens/main_navigation.dart`
- `lib/screens/beranda_screen.dart`
- `lib/widgets/summary_card.dart`
- `lib/widgets/category_pie_chart.dart`

**File TERLARANG (JANGAN disentuh, milik Reina & Icha):**
- `lib/screens/form_expense_screen.dart` (milik Reina)
- `lib/screens/pengaturan_screen.dart` (milik Reina)
- `lib/widgets/category_selector.dart` (milik Reina)
- `lib/screens/daftar_screen.dart` (milik Icha)
- `lib/widgets/expense_tile.dart` (milik Icha)
- `lib/widgets/daily_expense_group.dart` (milik Icha)

## 3. Kontrak Data & Interface (Wajib Dipatuhi untuk Integrasi Tim)
- **Model (`ExpenseModel`):**
  - `id` (`String`): Timestamp/UUID unik.
  - `nominal` (`int`): Nominal pengeluaran dalam Rupiah (`> 0`).
  - `kategori` (`String`): Salah satu dari `['Makan', 'Transport', 'Kos', 'Pulsa', 'Lain-lain']`.
  - `tanggal` (`DateTime`): Tanggal transaksi.
  - `catatan` (`String`): Keterangan singkat (default `''`).
- **Local Storage Keys (`StorageService`):**
  - `expenses_data`: List transaksi dalam format JSON string.
  - `monthly_budget`: `int` nilai budget bulanan (default `1500000`).
- **Konstanta Aset (`AppAssets` di `lib/utils/app_constants.dart`):**
  - `AppAssets.emptyExpenseIllustration` = `'assets/images/empty_expense.png'`
  - `AppAssets.appLogo` = `'assets/images/app_logo.png'`
- **Kontrak Publik `ExpenseProvider` (`ChangeNotifier`) untuk Reina & Icha:**
  - `int get monthlyBudget`
  - `DateTime get selectedMonth`
  - `List<ExpenseModel> get filteredExpenses` (transaksi pada `selectedMonth`, urut terbaru)
  - `Map<String, List<ExpenseModel>> get groupedExpensesByDate` (dikelompokkan per tanggal `yyyy-MM-dd`)
  - `int get totalPengeluaranBulanIni`
  - `int get sisaBudget` (`monthlyBudget - totalPengeluaranBulanIni`)
  - `double get persentaseTerpakai` (`monthlyBudget > 0 ? totalPengeluaranBulanIni / monthlyBudget : 0.0`)
  - `bool get isOverWarningThreshold` (`persentaseTerpakai > 0.80`)
  - `Map<String, double> get persentasePerKategori`
  - `Map<String, int> get totalPerKategori`
  - `Future<void> loadInitialData()`
  - `void changeMonth(DateTime newMonth)`
  - `Future<void> setMonthlyBudget(int newBudget)`
  - `Future<void> addExpense(ExpenseModel expense)`
  - `Future<void> updateExpense(ExpenseModel updatedExpense)`
  - `Future<void> deleteExpense(String id)`
  - `String generateSummaryText()` (format teks laporan bulan terpilih untuk disalin/dibagikan)

## 4. Functional Requirements — Fitur Beranda (`FR-BERANDA`)
- **FR-B01 (Navigasi Utama):** `BottomNavigationBar` dengan 3 tab (`Beranda`, `Daftar`, `Pengaturan`) serta `FloatingActionButton` yang membuka `FormExpenseScreen` via `Navigator.push`.
- **FR-B02 (Ringkasan Budget):** Menampilkan `monthlyBudget`, `totalPengeluaranBulanIni`, dan `sisaBudget` dalam format Rupiah Indonesia.
- **FR-B03 (Peringatan > 80%):** Menampilkan banner peringatan berwarna kontras (amber/merah) secara otomatis ketika `isOverWarningThreshold == true` (pengeluaran lebih dari 80% budget).
- **FR-B04 (Pie Chart Kategori):** Menampilkan grafik pie interaktif menggunakan `fl_chart` berdasarkan `totalPerKategori` dan `persentasePerKategori` dengan warna dari `AppConstants.getCategoryConfig()`. Tangani kondisi data kosong (*empty state*) agar chart tidak error.
- **FR-B05 (Ekspor Ringkasan ke Teks):** Menyediakan tombol "Salin Ringkasan" yang memanggil `generateSummaryText()`, menyalin hasilnya ke `Clipboard`, dan menampilkan `SnackBar` konfirmasi.

## 5. Phased Execution Order
1. Implementasi `ExpenseModel`, `AppConstants` (beserta `AppAssets`), dan `Formatters`.
2. Implementasi `StorageService` untuk baca/tulis data lokal.
3. Implementasi `ExpenseProvider` lengkap dengan seluruh getter/method kontrak di Section 3.
4. Bangun `main.dart` (inisialisasi `initializeDateFormatting('id_ID', null)` dan `GoogleFonts.poppinsTextTheme()`) serta `main_navigation.dart`.
5. Bangun `beranda_screen.dart` beserta widget `SummaryCard` dan `CategoryPieChart`, lalu push ke branch `ngurah` dan buat Pull Request ke `dev`.