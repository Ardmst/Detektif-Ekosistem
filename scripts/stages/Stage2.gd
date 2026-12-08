extends "res://scripts/stages/StageBase.gd"

## Stage 2 — Analisis & Verifikasi Forensik (Hutan Terbakar).
## 1 NPC (Komandan Damkar) + 3 Environmental Items.

func _init() -> void:
	stage_id = 2
	next_scene_path = "res://scenes/stages/Stage3.tscn"


func get_stage_title() -> String:
	return "Stage 2 — Verifikasi Forensik"


func get_evidence_data() -> Array:
	return [
		{
			"story": "Petugas pemadam kebakaran mengarahkan regunya di batas pemadaman, seragam oranyenya penuh bercak jelaga hitam.",
			"id": "s2_npc_damkar",
			"title": "Pemadam Kebakaran",
			"sprite_path": "res://assets/characters/npc_komandan_damkar.png",
			"infographic_path": "res://assets/ui/infographics/info_s2_pos_saksi.png",
			"description": "Komandan Damkar melaporkan bahwa api permukaan telah dipadamkan, namun bara gambut di kedalaman 50cm masih terus membara dan berisiko memicu kebakaran baru bila angin barat daya kembali bertiup kencang.",
			"option_a": {"label": "Refleksikan perjuangan fisik regu damkar & dengarkan kesaksian kronologi api.", "weights": {"CE": 8, "RO": 8}},
			"option_b": {"label": "Bantu operasikan pompa semprot tekanan tinggi ke titik api bawah tanah.", "weights": {"CE": 4, "AE": 8}},
		},
		{
			"story": "Terminal drone berdiri di tengah semak, antenanya masih berkedip merekam suhu hotspot gambut.",
			"id": "s2_terminal_drone",
			"title": "Terminal Citra Drone Termal",
			"sprite_path": "res://assets/props/stage2/s2_terminal_drone.png",
			"infographic_path": "res://assets/ui/infographics/info_s2_terminal_drone.png",
			"description": "Drone dengan kamera inframerah memetakan area api tersembunyi (subsurface fire) seluas 3.4 hektar yang tidak terlihat dari permukaan. Titik panas bergerak perlahan mengikuti ketebalan lapisan gambut.",
			"option_a": {"label": "Rumuskan model rambatan panas gambut berdasarkan data sensor drone.", "weights": {"AC": 8, "RO": 4}},
			"option_b": {"label": "Kalibrasi algoritma pelacakan drone untuk mendeteksi titik rembetan baru.", "weights": {"AC": 4, "AE": 8}},
		},
		{
			"story": "Di laboratorium lapangan, spektrometer masih menyala menampilkan analisis kimiawi residu pembakaran.",
			"id": "s2_lab_spektrometer",
			"title": "Spektrometer Lab Residu Abu",
			"sprite_path": "res://assets/props/stage2/s2_lab_spektrometer.png",
			"infographic_path": "res://assets/ui/infographics/info_s2_lab_spektrometer.png",
			"description": "Hasil uji GC-MS spektrometer menunjukkan konsentrasi hidrokarbon 840 ppm pada residu abu — jauh di atas ambang normal tanah gambut, membuktikan adanya cairan pemantik pembakaran buatan.",
			"option_a": {"label": "Pelajari model reaksi kimia kromatografi untuk analisis rantai karbon.", "weights": {"AC": 8, "RO": 4}},
			"option_b": {"label": "Lakukan uji sampel titik nyala lanjutan di tabung reaksi portabel.", "weights": {"AC": 4, "AE": 8}},
		},
		{
			"story": "Pipa piezometer menjulang dari tanah gambut, memperlihatkan tinggi air tanah yang menyusut jauh di bawah normal.",
			"id": "s2_piezometer_gambut",
			"title": "Piezometer Muka Air Gambut",
			"sprite_path": "res://assets/props/stage2/s2_piezometer_gambut.png",
			"infographic_path": "res://assets/ui/infographics/info_s2_piezometer_gambut.png",
			"description": "Piezometer membaca tinggi muka air gambut (TMAT) -65 cm, jauh di bawah batas aman -40 cm. Kekeringan ekstrem ini membuat gambut sangat rentan terbakar dan sulit dipadamkan.",
			"option_a": {"label": "Evaluasi dampak fluktuasi tata air terhadap kerentanan ekosistem gambut.", "weights": {"CE": 8, "RO": 8}},
			"option_b": {"label": "Uji sistem pompa pembasahan (rewetting) darurat di kanal terdekat.", "weights": {"CE": 4, "AE": 8}},
		},
	]
