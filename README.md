# 🛡️ CORE-SENTRY

**Sistem Monitoring Kesehatan & Ibadah Terpadu** *Empowering Care, Ensuring Health, and Maintaining Faith.*

CORE-SENTRY adalah aplikasi berbasis Flutter yang dirancang khusus untuk membantu pengawasan aktivitas harian, kesehatan, dan ibadah orang tua secara real-time. Proyek ini mengintegrasikan pemantauan medis dengan sistem manajemen tugas harian yang intuitif.

---

## 🚀 Fitur Utama

### 1. Monitoring Peran (Dual Role)
- **Role Ortu:** Tampilan dashboard bersih yang berfokus pada penyelesaian tugas harian (Sholat, Obat, Checkup).
- **Role Anak:** Akses penuh untuk manajemen jadwal, monitoring perkembangan kesehatan, dan pengawasan lokasi.

### 2. Manajemen Medis Canggih
- **Input Obat Massal:** Menjadwalkan rutin minum obat untuk durasi tertentu (misal: 30 hari) hanya dengan satu kali input.
- **Monitoring Vital:** Pencatatan statistik harian untuk Gula Darah, Berat Badan, Creatinin, dan Ureum.
- **Arsip Dokumen Medis:** Galeri otomatis yang menyimpan foto bukti checkup atau resep obat yang diunggah.

### 3. Keamanan & Lokasi
- **Geotagging:** Mencatat koordinat GPS Papa saat menandai tugas sebagai selesai.
- **Integrasi Google Maps:** Anak bisa langsung melihat lokasi penandaan tugas melalui link peta yang akurat.

### 4. Smart Notifications
- **Dynamic Prayer Times:** Jadwal sholat otomatis yang sinkron dengan lokasi perangkat.
- **Trigger Alarm:** Notifikasi persiapan (15 menit sebelum) dan peringatan waktu akan habis.

---

## 🛠️ Tech Stack

- **Framework:** Flutter
- **State Management:** Bloc/Cubit
- **Backend:** Firebase (Auth, Firestore, Storage)
- **UI Components:** Shadcn UI (Shadcn Flutter)
- **Local Services:** Flutter Local Notifications, Workmanager, Geolocator

---

## 📦 Cara Instalasi

1. **Clone Proyek**
   ```bash
   git clone [https://github.com/usernamekamu/core_sentry.git](https://github.com/usernamekamu/core_sentry.git)
   cd core_sentry