extends "res://scripts/stages/StageBase.gd"

## Stage 3 — Restorasi & Pencegahan (Kawasan Pemulihan).
## 1 NPC (Peneliti Restorasi) + 3 Environmental Items.

func _init() -> void:
	stage_id = 3
	next_scene_path = "res://scenes/ui/EvaluationScreen.tscn"


func get_stage_title() -> String:
	return "Stage 3 — Restorasi"


func get_evidence_data() -> Array:
	return [
		{
			"story": "Windah Basudara menyambutmu dengan penuh semangat khasnya di zona pemulihan ekosistem gambut.",
			"id": "s3_npc_peneliti",
			"title": "Windah Basudara",
			"sprite_path": "res://assets/characters/npc_windah_basudara.png",
			"infographic_path": "res://assets/ui/infographics/info_s3_rencana_restorasi.png",
			"description": "Windah Basudara menjelaskan rencana aksi restorasi 3R (Rewetting, Revegetation, Revitalization). Beliau mengajak Detektif Tedy dan seluruh warga bersatu memulihkan ekosistem gambut demi masa depan bumi pertiwi!",
			"option_a": {"label": "Musyawarahkan strategi pelibatan warga lokal agar memiliki kepemilikan hutan.", "weights": {"CE": 8, "RO": 8}},
			"option_b": {"label": "Susun matriks blueprint target vegetasi 10 tahun berdasarkan sains zonasi.", "weights": {"AC": 8, "RO": 4}},
		},
		{
			"story": "Nampan bibit pohon endemik tersusun rapi di atas meja kayu pembibitan, siap untuk ditanam di plot suksesi.",
			"id": "s3_bibit_pohon",
			"title": "Bibit Pohon Endemik",
			"sprite_path": "res://assets/props/stage3/s3_bibit_pohon.png",
			"infographic_path": "res://assets/ui/infographics/info_s3_bibit_pohon.png",
			"description": "Bibit pohon endemik seperti Balangeran dan Jelutung ditanam dengan jarak tanam 2x2 meter. Satu pohon dewasa mampu menyerap rata-rata 22 kg CO2 per tahun dan mengikat hidrologi gambut.",
			"option_a": {"label": "Tanam langsung bibit ke lahan gambut dengan teknik gundukan tanah.", "weights": {"CE": 8, "AE": 8}},
			"option_b": {"label": "Hitung kuota serapan karbon matematis per hektar untuk laporan emisi.", "weights": {"AC": 8, "AE": 4}},
		},
		{
			"story": "Menara sensor peringatan dini berdiri di tepi lahan restorasi, merekam telemetri iklim dan kelembapan secara real-time.",
			"id": "s3_monitoring_dini",
			"title": "Sistem Monitoring Dini",
			"sprite_path": "res://assets/props/stage3/s3_monitoring_dini.png",
			"infographic_path": "res://assets/ui/infographics/info_s3_monitoring_dini.png",
			"description": "Sistem peringatan dini menggabungkan sensor infra-merah, drone patroli, dan sensor muka air tanah untuk memangkas waktu deteksi api hingga di bawah 30 menit sejak kemunculan titik panas.",
			"option_a": {"label": "Kalibrasi sensor kelembapan tanah & uji sirine peringatan dini.", "weights": {"AC": 8, "AE": 8}},
			"option_b": {"label": "Analisis arsitektur telemetri transmisi data sensor ke pusat kendali.", "weights": {"AC": 8, "RO": 4}},
		},
		{
			"story": "Jalur pemisah lahan yang dibersihkan membentang melindungi kawasan pembibitan dari potensi kebakaran liar.",
			"id": "s3_firebreak_sekat",
			"title": "Firebreak / Sekat Bakar",
			"sprite_path": "res://assets/props/stage3/s3_firebreak_sekat.png",
			"infographic_path": "res://assets/ui/infographics/info_s3_firebreak_sekat.png",
			"description": "Sekat bakar (firebreak) dan parit basah memutus kontak bahan bakar vegetasi kering sehingga kobaran api tidak dapat melompat masuk ke zona restorasi yang sedang tumbuh.",
			"option_a": {"label": "Observasi harmoni kontur lanskap dan koridor jelajah satwa liar.", "weights": {"CE": 8, "RO": 8}},
			"option_b": {"label": "Perlebar jalur buffer zone & bersihkan serasah kering di sekat bakar.", "weights": {"CE": 4, "AE": 8}},
		},
	]
