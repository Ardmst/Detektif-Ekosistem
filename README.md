# Detektif Ekosistem (v1.1)

Game edukasi **2D Top-Down Pixel Art Detective RPG** berbasis **Godot Engine 4.7** yang mengangkat kasus investigasi kebakaran hutan & restorasi ekosistem gambut, terintegrasi dengan siklus belajar **Kolb's Experiential Learning Cycle**.

---

## Download & Main Langsung (Windows)

Tidak perlu install Godot Engine — langsung download file executable (`.exe`) dan jalankan di Windows:

- **Download Windows Build (v1.1):** https://drive.google.com/file/d/1tzisn2Dt453pEWNs-fH-hJUUwkmx7ggk/view?usp=drive_link

*(Jika muncul peringatan Windows SmartScreen untuk build indie unsigned, klik **More info → Run anyway**.)*

---

## Fitur Utama & Gameplay

- **3 Stage Investigasi Ekosistem:**
  1. **Stage 1 — Investigasi Awal:** Wawancara saksi warga (Pak RT) dan pemeriksaan tanda awal kenaikan suhu & jejak pembakaran di sekitar desa.
  2. **Stage 2 — Verifikasi Forensik:** Koordinasi dengan tim lapangan dan analisis bukti teknis menggunakan citra drone termal, uji spektrometer, serta tinggi muka air gambut.
  3. **Stage 3 — Restorasi:** Penentuan langkah pemulihan ekosistem (penanaman bibit endemik, monitoring dini, dan sekat bakar).
- **Analisis Bukti & Infografik:** Setiap temuan dilengkapi visual infografik data lapangan dengan tipografi pixel *Keluarga Jersey* (`Jersey 10`, `Jersey 20`, `Jersey 25`).
- **Evaluasi Gaya Belajar Kolb:** Setiap pilihan investigasi memetakan kecenderungan 4 pilar belajar (**CE**, **RO**, **AC**, **AE**) dan menampilkan raport akhir profil belajar (**Diverger**, **Assimilator**, **Converger**, **Accommodator**).
- **Save & Audio Settings:** Tersedia auto-save progres stage, pengaturan volume (Master, Musik BGM, SFX), serta mode Layar Penuh (Fullscreen).

## Kontrol Permainan

| Tombol | Fungsi |
| --- | --- |
| `WASD` / `Arah Panah` | Gerak karakter detektif |
| `E` | Periksa bukti / bicara dengan NPC |
| `Klik Kiri` / `Spasi` | Pilih opsi analisis & lanjut dialog |
| `ESC` | Buka menu jeda (Pause) & pengaturan |

---

## Cara Menjalankan Source Code (Godot 4.7+)

1. Clone repository ini:
   ```bash
   git clone https://github.com/Ardmst/Detektif-Ekosistem.git
   ```
2. Buka **Godot Engine 4.7+** → klik **Import** → pilih `project.godot`.
3. Tunggu proses re-import aset selesai (folder `.godot/` dibuat otomatis secara lokal), lalu jalankan scene utama (`scenes/main_menu/MainMenu.tscn`).

Lihat [PRD.md](PRD.md) untuk dokumen rancangan produk & skenario investigasi lengkap.

---

## Tim Developer

- **Ardi (`K3524033`)** — Lead Game Developer *(Game Architecture, Core Systems, Stage 1–3 Gameplay, Maps, Characters, Menu Animation, VFX & SFX)*
- **Eka (`K3524049`)** — Assets & Documentation *(Popup & Panel UI Graphics, Infographics, Props, BGM/Ambience Audio & Project Documentation)*
