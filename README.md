<div align="center">

# SakuKost

**Kelola uang saku anak kos lebih tenang, rapi, dan tanpa ribet.**

Aplikasi mobile *offline-first* berbasis Flutter untuk membantu mahasiswa dan anak kos mengatur budget bulanan, memantau batas aman jajan harian, mencatat tagihan rutin, hingga menyisihkan target tabungan dalam tampilan *Clean Minimalism* dan *Frosted Glassmorphism*.

![Flutter](https://img.shields.io/badge/Flutter-Mobile_App-0D3B31?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-Material_3-1B6654?style=for-the-badge&logo=dart&logoColor=white)
![State](https://img.shields.io/badge/State-Provider-2E8B75?style=for-the-badge)
![Storage](https://img.shields.io/badge/Storage-Offline--First-5CC4A8?style=for-the-badge&logoColor=0D3B31)
![Mode](https://img.shields.io/badge/UI-Light_Mode-F7C352?style=for-the-badge&logoColor=102620)

</div>

---

## Tentang Proyek

Masalah klasik anak kos bukan sekadar berapa uang masuk, melainkan bagaimana memastikan uang tersebut cukup sampai akhir bulan tanpa terasa hilang untuk pengeluaran kecil yang lupa dicatat.

**KostFinance** dirancang khusus untuk kebutuhan harian tersebut tanpa memerlukan proses login, server, atau koneksi internet:
- **Langsung pakai:** Semua data transaksi, budget, tagihan rutin, dan tabungan tersimpan aman secara lokal di perangkat.
- **Tahu batas hari ini:** Menghitung otomatis berapa nominal maksimal yang aman dibelanjakan hari ini berdasarkan sisa hari bulan berjalan.
- **Cepat dicatat:** Dirancang agar pencatatan pengeluaran harian selesai dalam hitungan detik.

---

## Fitur Utama

### Dashboard Beranda & Kontrol Budget
- **Month Switcher:** Berpindah antar periode bulan untuk memantau riwayat dan perbandingan pengeluaran bulan-bulan sebelumnya. Tombol bulan berikutnya otomatis terkunci pada bulan berjalan.
- **Safe-to-Spend (Batas Aman Harian):** Menghitung otomatis `Sisa Budget ÷ Sisa Hari` pada bulan aktif lengkap dengan badge status dinamis:
  - **Aman** — sisa budget $\ge 20\%$
  - **Hemat** — sisa budget $< 20\%$
  - **Overbudget** — sisa budget habis atau minus
- **Ringkasan Budget Bulanan:** Visualisasi progres pemakaian budget dengan banner peringatan otomatis saat pengeluaran melewati batas $80\%$.
- **Animasi Angka & Transisi Halus:** Pergerakan angka nominal menggunakan `TweenAnimationBuilder` dan perpindahan konteks bulan dengan `AnimatedSwitcher`.
- **Akses Cepat & Ekspor Ringkasan:** Tombol cepat untuk mengatur budget, melihat seluruh transaksi, serta mengekspor ringkasan pengeluaran ke format teks.

### Tagihan Rutin, Daftar & Grafik Interaktif
- **Checklist Tagihan Rutin Kos:** Pengelolaan tagihan tetap bulanan (Sewa Kamar, Token Listrik, Air Galon, dan Wi-Fi) per periode bulan. Tagihan yang dicentang lunas otomatis tercatat sebagai pengeluaran sesuai nominalnya.
- **Gesture Swipe Transaksi:**
  - *Geser kiri* untuk menghapus transaksi dilengkapi tombol **Undo** pada `SnackBar`.
  - *Geser kanan* untuk langsung membuka form edit tanpa menghilangkan item dari layar.
- **Detail Grafik Interaktif (`fl_chart`):** Visualisasi distribusi kategori pengeluaran yang dapat disentuh untuk melihat nominal, persentase kontribusi bulan aktif, dan selisihnya terhadap rata-rata pengeluaran per kategori.

### Target Tabungan & Kecepatan Input
- **Savings Jar (Target Tabungan / Dana Darurat):** Membuat target khusus seperti bayar kos bulan depan atau dana darurat, dilengkapi *progress bar*, fitur **+ Setor**, dan **- Tarik** dengan validasi saldo anti-minus.
- **Quick Input Chips:** Tombol nominal instan (`+10rb`, `+15rb`, `+20rb`, `+50rb`, `+100rb`) serta template catatan cepat kebutuhan anak kos (*Makan Siang*, *Kopi / Jajan*, *Bensin*, *Laundry*, *Air Galon*, *Paket Data*) yang langsung mengisi judul dan kategori secara otomatis.

---

## Konsep Desain UI/UX

KostFinance mengusung bahasa visual **Clean Minimalism + Frosted Glassmorphism** (Light Mode) dengan komposisi *split-canvas*: header gradasi hijau emerald dengan kartu kaca buram berlapis (*layered glass*) menggunakan `BackdropFilter`, berpadu area konten putih bersih bersudut membulat (`32px`), tombol pill (`100px`), *floating navbar*, serta tipografi **Poppins** dengan *tabular figures* agar nominal Rupiah selalu sejajar rapi.

| Peran Warna | Nama Token | Kode Hex |
| :--- | :--- | :--- |
| Header Gelap / Tombol Utama | Emerald Darkest | `#0D3B31` |
| Warna Utama Brand | Emerald Primary | `#1B6654` |
| Gradasi Highlight Segar | Emerald Vibrant | `#2E8B75` |
| Aksen Cahaya & Tint | Mint Glow | `#5CC4A8` |
| Aksen Tabungan & Badge | Coin Gold | `#F7C352` |
| Latar Konten Bersih | Canvas Light | `#F7F9F8` |

---

## Tech Stack

| Kategori | Teknologi |
| :--- | :--- |
| Framework & Bahasa | Flutter & Dart (Material 3, Light Mode) |
| State Management | `provider` |
| Penyimpanan Lokal | `shared_preferences` (JSON serialization) |
| Visualisasi Grafik | `fl_chart` |
| Format Tanggal & Mata Uang | `intl` (Lokal Indonesia / Rupiah) |
| Tipografi | `google_fonts` (Poppins) |
| Efek Kaca & Animasi | Widget native Flutter (`BackdropFilter`, `TweenAnimationBuilder`, `AnimatedSwitcher`, `Dismissible`) |

---

## Struktur Proyek

```text
lib/
├── main.dart                     # Entry point, MultiProvider, dan konfigurasi tema
├── theme/                        # Token warna emerald-mint & konfigurasi ThemeData
├── models/                       # Model data (Expense, RecurringBill, SavingsGoal)
├── providers/                    # State management & logika bisnis (Provider)
├── services/                     # Persistensi data lokal (SharedPreferences)
├── utils/                        # Konstanta kategori, ikon, warna, dan helper
├── screens/                      # Layar utama (Beranda, Daftar, Form Input, Pengaturan)
└── widgets/                      # Komponen UI modular (Glassmorphism, Chart, Navbar, Chips)
```

---

## Menjalankan Proyek Secara Lokal

Pastikan **Flutter SDK** sudah terpasang dan perangkat Android/iOS atau emulator siap digunakan.

```bash
# 1. Clone repository
git clone [https://github.com/Rahyudiy/kost.git](https://github.com/Rahyudiy/kost.git)
cd kost

# 2. Unduh seluruh dependency
flutter pub get

# 3. Jalankan pengecekan statis
flutter analyze

# 4. Jalankan aplikasi di perangkat / emulator
flutter run
```

---

## Tim Pengembang

Aplikasi ini dikembangkan secara kolaboratif dengan pembagian kepemilikan modul dan isolasi *branch* yang terstruktur:

| Nama Lengkap | Peran & Modul | Kontribusi Utama | Branch |
| :--- | :--- | :--- | :---: |
| **Dewa Ayu Manisha Candra** | Daftar, Tagihan & Analitik | Checklist Tagihan Rutin Kos (`FR-03`), Gesture Swipe + Undo Delete & Quick Edit (`FR-06`), Detail Grafik Interaktif (`FR-07`) | `icha` |
| **Gde Ngurah Yudiantara** | Core State, Beranda & UI System | Fondasi `ExpenseProvider` & `StorageService`, Navigasi Utama, Month Switcher (`FR-01`), Safe-to-Spend (`FR-02`), Animasi Angka (`FR-05`), & Redesign UI Glassmorphism | `ngurah` |
| **Ni Putu Reina Puspita** | Tabungan & Pengalaman Input | Target Tabungan / Savings Jar (`FR-04`), Preset Nominal Instan & Chip Catatan Cepat (`FR-08`) | `reina` |

---

<div align="center">

Dibuat dengan Flutter oleh tim **KostFinance** untuk membantu anak kos mengatur keuangan dengan lebih cerdas.

</div>
