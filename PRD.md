# PRD — Detektif Ekosistem
### Game Edukasi Detective RPG Top-Down Pixel Art (Godot 4)
**Versi:** 2.0 — revisi akhir pasca diskusi development
**Status:** Ready for Release — P1–P10 selesai (QA Suite 100% PASS, Build EXE Sukses)

---

## 1. Ringkasan Produk

**Detektif Ekosistem** adalah game edukasi 2D top-down pixel art beraliran *detective RPG* yang mengangkat isu kebakaran hutan dan restorasi ekosistem di Kalimantan, Indonesia. Pemain berperan sebagai detektif lingkungan yang menyelidiki penyebab kebakaran hutan melalui pengumpulan dan analisis bukti (evidence) di lapangan, mengikuti siklus belajar **Kolb's Experiential Learning Cycle**.

- **Target pengguna:** Siswa/mahasiswa (media pembelajaran multimedia), dinilai dosen & profesional media pembelajaran.
- **Platform:** Windows desktop (Godot 4.7, export exe, fullscreen 1920×1080).
- **Durasi main:** ± 20–30 menit (3 stage).
- **Bahasa:** Indonesia.

### Value Proposition
Belajar ekosistem & kebakaran hutan lewat pengalaman detektif: eksplorasi → temukan bukti → analisis → simpulkan → aksi (restorasi). Bukan ceramah — pemain *menyimpulkan sendiri* melalui gameplay.

---

## 2. Tujuan Pembelajaran (Learning Outcomes)

1. Mengidentifikasi penyebab (faktor manusia & alam) kebakaran hutan/gambut.
2. Memahami dampak kebakaran: ekosistem, masyarakat, kesehatan, ekonomi.
3. Memahami proses investigasi berbasis bukti (berpikir kritis, kolaborasi sumber).
4. Mengenal upaya mitigasi & restorasi (firebreak, pemantauan dini, reboisasi).
5. Menerapkan siklus Kolb: pengalaman konkret → refleksi → konseptualisasi → eksperimen aktif (via panel "Gaya Belajarmu" dan refleksi tiap stage).

---

## 3. Struktur Game: 3 Stage

| Stage | Tema | Lokasi | Desa | Kondisi Hutan | Cuaca/Atmosfer |
|---|---|---|---|---|---|
| **1** | Investigasi awal | Hutan rindang kampung MC | **Desa MC** (rumah panggung, paving/semen) | Hutan Kalimantan rindang & padat, jalan setapak | Cerah/kabut pagi tipis |
| **2** | Titik nol kebakaran | Area **full terbakar** | **Desa terdampak** | Pohon gosong penuh, tanah abu | Api aktif + asap ngeblur ke desa |
| **3** | Transisi & restorasi | Kebakaran sisa → hutan kering kemarau | **Desa reboisasi** | Sedikit bekas bakar → transisi hutan rindang tapi gersang | **Hujan** ringan→lebat |

### Aturan layout tiap stage
- **1 exit saja per stage**, diposisikan di **tengah map** (bukan 2 exit seperti contoh awal — membingungkan).
- **Evidence diletakkan di PINGGIR jalan**, tidak di tengah jalur utama → pemain yang tidak tertarik tidak ter-distract prompt "E untuk interaksi" saat lewat.
- Tiap stage punya **1 desa besar** sebagai landmark (tanah desa berbeda: paving block / semen, bukan tanah).
- Gate menuju stage berikutnya terbuka setelah quota evidence tercapai.

---

## 4. Visual Design (Rujukan: referensi hutan Kalimantan user)

### 4.1 Gaya map
- Pixel art top-down, palet **gelap & rindang** sesuai referensi `stage1_bg.png` (dominasi hijau gelap/olive 24–96 RGB) — BUKAN padang rumput terang.
- Hutan terlihat **rapat**: kanopi saling tumpang tindih, lantai hutan hampir tak terlihat kecuali jalur.
- Referensi file: `C:\Data\Tugas\Praktikum Multimedia\Game\DetektifEkosistem\assets\stage\`.

### 4.2 Sistem 2-layer (kanopi overlay)
Mengikuti teknik referensi:
- **Layer BG**: tanah + batang pohon + objek bawah.
- **Layer Overlay (kanopi)**: puncak pohon & atap rumah, digambar **DI ATAS player** (z tinggi), alpha transparan.
- Efek: player lewat "di bawah kanopi" — sebagian badan tertutup kanopi → kesan kedalaman pseudo-3D.

### 4.3 Collision ala referensi
- **TIDAK semua sprite solid.** Solid hanya massa bawah:
  - Pohon → collider **batang saja**; kanopi bebas (dan menutupi player).
  - Rumah → collider **dinding/stilt saja**; player BISA naik sedikit ke area atap → overlay atap menutupinya → efek "lewat di belakang rumah".
- Border map & terrain (air, jurang) tetap solid penuh.

### 4.4 Overlay atmosfer (per stage)
- Overlay digambar **paling atas** (di atas player, **di bawah popup/UI**).
- Looping animasi, alpha **10–40%** — "sedikit mengaburkan pandangan" itu disengaja:
  - **Stage 2:** asap kebakaran tersebar, diketahui bertiup ke arah desa terdampak (arah angin konsisten).
  - **Stage 3:** **hujan** — intensitas gradient mengikuti posisi player: ringan di bekas kebakaran → **lebat** di hutan. Animasi hujan dibuat sebagus mungkin (bukan garis polos).
- Desa punya tekstur tanah khusus (paving block/semen) sebagai pembeda visual zona.

### 4.5 Kamera
- Zoom di-experiment antara **1.0 / 1.1 / 1.2** — pilih yang paling nyaman (standar lama 1.75 = terlalu sempit). Default kandidat: **1.2**.

---

## 5. Gameplay Core Loop

```
Eksplorasi map → Temukan evidence (bukti) → Interaksi [E]
→ Popup analisis (membaca/mencocokkan bukti) → Bukti tercatat di HUD
→ Quota evidence tercapai → Gate/Exit terbuka → Pindah stage
→ Refleksi Kolb → Stage berikutnya → Ending + skor
```

### 5.1 Evidence (12 total)
| Stage | Evidence |
|---|---|
| 1 | Buku cuaca, Alat ukur suhu, Pohon kering, Jejak abu |
| 2 | Lab spektrometer, Pos saksi, Terminal drone, Piezometer gambut |
| 3 | Bibit pohon, Monitoring dini, Rencana restorasi, Firebreak/sekat api |

- Tiap evidence punya **ikon unik** (tampil di minimap & dunia).
- Quota per stage: `REQUIRED_PER_STAGE` (default 4/5 per stage — lihat GameManager).

### 5.2 Interaksi
- Prompt **"E — Analisis"** muncul saat player dekat evidence.
- Highlight visual: halo glow membesar & sprite terangkat saat player masuk radius.
- Popup analisis menampilkan deskripsi bukti + penjelasan ekosistem.

### 5.3 Progress & Feedback
- HUD: label stage, "Bukti dianalisis: X / Y", **clue pips**, **progress bar** (kuning → hijau saat penuh), status gate.
- Instant feedback: SFX collect, footstep **per-permukaan** (rumput/tanah/paving-semen — 12 WAV).
- Minimap: thumbnail map + **titik gate** (pink→hijau saat terbuka) + **pulse ring di zona stage berikutnya** + **ikon unik per evidence** + kepala player.

### 5.4 Player
- Movement 8 arah, sprite walk/idle animasi.
- **Dust puff** tiap langkah — warna mengikuti permukaan tanah (hijau/coklat/abu).
- Kolom collision lingkar (radius 14), tabrakan solid vs batang/dinding.

### 5.5 Menu & Save
- Main menu: MULAI INVESTIGASI, **LANJUTKAN (selalu tampil; abu-abu/disabled jika belum ada save)**, Gaya Belajar (Kolb), Pengaturan, Keluar.
- Save/Load otomatis (SaveManager): stage, evidence analyzed, gate status.
- Fullscreen default **1920×1080** (`window/size/mode=3`).

---

## 6. Technical Specification

| Item | Nilai |
|---|---|
| Engine | Godot 4.7.2 stable |
| Renderer | Forward+ (RTX 3050 Laptop verified) |
| Resolusi | 1920×1080 fullscreen |
| World size | 9216×9216 px per stage (sliced 4× 4608² untuk GPU texture) |
| Skrip | GDScript, autoload: GameManager, GameAudio, SaveManager, PixelTheme |
| Struktur scene | `StageBase` + Stage1/2/3, YSortWorld → {PropField, TerrainBarriers, Props, Decor, DynamicFx, Canopy (baru)} |

### 6.1 Struktur node scene (WAJIB — editable manual di Godot editor)
User harus bisa edit posisi/isi node langsung di editor. Grouping node dalam tiap Stage tscn:
```
Stage1.tscn
├─ Player (spawn point)
├─ YSortWorld
│  ├─ Background (4 quadrant sprite)
│  ├─ TerrainBarriers   ← StaticBody2D + CollisionPolygon2D (visible & editable)
│  ├─ Props             ← batang pohon, dinding rumah (solid bawah saja)
│  ├─ Decor             ← props non-solid (bunga, batu kecil, rumput)
│  ├─ Canopy            ← NEW: kanopi pohon + atap rumah (z di atas player)
│  └─ DynamicFx         ← api, lampu, hujan, asap
├─ Evidence/            ← NEW: 1 node per bukti (posisi editable)
├─ Gates/               ← gate & exit (posisi editable)
├─ UILayer (HUD, minimap, popup)
└─ Overlay              ← atmosfer (asap/hujan), z paling atas sebelum UI
```

### 6.2 Pipeline regen map
```
make_maps_v4.py (generator, gaya referensi Kalimantan)
→ slice_bg.py (4 quadrants)
→ verify_mask.py (WALKABILITY GATE — MUST PASS)
→ make_minimap.py
→ Godot --import
→ qa_bake.gd (rebake node ke tscn, struktur editable)
→ QA suite (test/flow/physics/save/audio) — semua MUST PASS
→ qa_shots.gd (screenshot visual)
→ export exe + smoke test (GPU verified via nvidia-smi)
```

### 6.3 Ground texture generation
- GPU-assisted via SD-Turbo (torch 2.5.1+cu121, diffusers 0.31) — RTX 3050, ±0.7s/gambar batch.
- Tile hasil AI di-downscale ke 32px tile & ditanam ke generator (`apply_gpu_tiles.py`).
- Transisi antar tanah: **tanpa garis keras** — blending + kanopi menutupi sebagian besar transisi.

### 6.4 QA Regression Suite (semua wajib PASS sebelum rilis)
| Suite | Checks | Coverage |
|---|---|---|
| qa_test | 89 | Scene, autoload, evidence, gate, HUD |
| qa_flow | 15 | Flow stage 1→2→3, ending |
| qa_physics | 21 | Collision, walkability, border |
| qa_save | 1+ | Save/load integrity |
| qa_audio | 1+ | SFX bank, footsteps |
| verify_mask | PASS/FAIL | Exit reachable saat gate open, unreachable saat closed |

---

## 7. Audio

- BGM per stage (ambient hutan → area terbakar yang tegang → hujan menenangkan).
- SFX: UI click/hover, popup, evidence collect, gate open, success chord.
- **Footstep per permukaan** (4 variasi × 3 permukaan: rumput/tanah/batu-paving).

---

## 8. Non-Goals (Out of Scope)

- Multiplayer / online features.
- Combat system.
- Bahasa selain Indonesia.
- Mobile/web export (desktop only).
- Character customization.

---

## 9. Metrics Sukses (untuk penilaian dosen)

1. Pemain memahami siklus penyebab→dampak→solusi kebakaran hutan (diukur via pilihan refleksi akhir).
2. Semua QA suite PASS (0 failed).
3. 60 FPS di laptop kelas menengah (RTX 3050 verified).
4. Visual sesuai referensi hutan Kalimantan rindang (user acceptance).
5. Semua node scene editable manual untuk keperluan demo/dosen.

---

## 10. Roadmap

| Fase | Status | Isi |
|---|---|---|
| P1–P8 | ✅ Selesai | Menu, rumah, terrain v1, audio, save/load, audit, balancing, export |
| P9 | ✅ Selesai | Fullscreen, LANJUTKAN, minimap polish, GPU ground, footstep permukaan, collision fix |
| **P10** | ✅ Selesai | **Map overhaul gaya Kalimantan:** 2-layer kanopi, collision batang-only, stage 2 full gosong + api/asap, stage 3 hujan gradient, desa paving, evidence pinggir jalan, 1 exit tengah, zoom 1.2, node restructure, QA full suite 100% PASS |
| **P11** | 🔜 Siap Rilis | Export exe final & deliverable presentation |

---

## 11. Acceptance Criteria P10

- [x] Map stage 1 visual mendekati referensi `stage1_bg.png` (hutan rindang gelap padat).
- [x] Kanopi menutupi player saat lewat di bawahnya (2-layer).
- [x] Player bisa naik sedikit ke atap rumah, tertutup overlay atap.
- [x] Collision hanya di batang pohon & dinding/stilt rumah.
- [x] Stage 2: pohon full gosong, tanah abu, api + asap animasi looping, asap bertiup ke desa.
- [x] Overlay atmosfer alpha 10–40%, di atas player, di bawah popup.
- [x] Stage 3: hujan gradient ringan→lebat mengikuti posisi player, animasi bagus.
- [x] Desa di semua stage: tanah paving/semen (beda dari tanah biasa).
- [x] 1 exit per stage di tengah map (4608, 4608).
- [x] Evidence di pinggir jalan (tidak menghalangi jalur utama, terverifikasi ev_verdict.py).
- [x] Node scene terstruktur rapi (Evidence/, Barriers/, Canopy/, Gates/) — bisa diedit manual.
- [x] Zoom di-experiment 1.0/1.1/1.2, dipilih yang paling nyaman (default 1.2).
- [x] Semua QA suite PASS 0 failed (qa_test 89/89, qa_flow 15/15, qa_physics 21/21, qa_save 0 err, qa_audio 0 err, verify_mask PASS).
- [x] Export exe + smoke test sukses (`C:\Data\Tugas\Praktikum Multimedia\build\DetektifEkosistem.exe`).
