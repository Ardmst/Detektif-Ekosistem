extends "res://scripts/stages/StageBase.gd"

## Stage 1 — Investigasi Awal (Desa Rimba Indah).
## 1 NPC (Pak RT) + 3 Environmental Items.

const INTRO_SCRIPT := "res://scripts/ui/IntroMonologue.gd"


func _init() -> void:
	stage_id = 1
	next_scene_path = "res://scenes/stages/Stage2.tscn"


func _ready() -> void:
	super._ready()
	call_deferred("_trigger_intro_monologue")


func _trigger_intro_monologue() -> void:
	if DisplayServer.get_name() == "headless":
		return

	var pages: Array[String] = [
		"Kabut asap mulai menyelimuti langit Desa Rimba Indah... Aku ditugaskan sebagai Detektif Lingkungan setelah sensor satelit mendeteksi lonjakan titik panas abnormal di batas timur desa. Udara berbau sangit menyengat, pertanda kebakaran gambut mulai mengancam pemukiman warga!",
		"Kebakaran lahan gambut sangat berbahaya karena apinya menjalar di bawah permukaan tanah (smoldering fire), membakar biomassa, dan melepaskan emisi gas CO2 masif ke atmosfer. Tugasku adalah mengumpulkan bukti-bukti ilmiah di lapangan: memeriksa stasiun cuaca, mengukur suhu kedalaman gambut, dan menganalisis jejak titik api.",
		"Pak RT di pusat desa tampak gelisah menunggu bantuan kita. PENTING: Untuk memastikan keselamatan dan membuka pos perbatasan timur ke Stage 2, aku WAJIB memeriksa dan menganalisis MINIMAL 2 BUKTI di desa ini. Waktu kita terbatas, mari segera bergerak!"
	]

	if ResourceLoader.exists(INTRO_SCRIPT):
		var intro_class = load(INTRO_SCRIPT)
		intro_class.show_pages(self, "Detektif Tedy (Batin)", pages)


func get_stage_title() -> String:
	return "Stage 1 — Investigasi Awal"


func get_evidence_data() -> Array:
	return [
		{
			"story": "Pak RT menghampirimu dengan wajah gelisah, mengusap peluh di dahinya sambil menatap ke arah hutan sebelah timur.",
			"id": "s1_npc_pak_rt",
			"title": "Pak RT",
			"sprite_path": "res://assets/characters/npc_pak_rt.png",
			"infographic_path": "res://assets/ui/infographics/info_s1_buku_cuaca.png",
			"description": "Pak RT menjelaskan bahwa beberapa hari terakhir suhu udara di desa meningkat tajam dan angin membawa bau sangit membara dari hutan timur. Sumur warga mulai surut drastis dan hewan ternak tampak panik. Beliau menyarankanmu memeriksa stasiun cuaca dan batas hutan timur sebelum kebakaran merembet.",
			"option_a": {"label": "Dengarkan cerita warga dengan empati & rasakan kecemasan sosial warga.", "weights": {"CE": 8, "RO": 4}},
			"option_b": {"label": "Minta izin periksa pos pantau cuaca & analisis anomali suhu ilmiah.", "weights": {"AC": 8, "AE": 4}},
		},
		{
			"story": "Kamu menemukan catatan iklim stasiun pemantau yang mencatat perubahan drastis kondisi atmosfer lokal.",
			"id": "s1_buku_cuaca",
			"title": "Catatan Data Cuaca",
			"sprite_path": "res://assets/props/stage1/s1_buku_cuaca.png",
			"infographic_path": "res://assets/ui/infographics/info_s1_buku_cuaca.png",
			"description": "Catatan iklim menunjukkan suhu regional naik drastis pasca kebakaran. Hilangnya tajuk pohon menghentikan penyerapan CO2, memutus siklus karbon secara lokal, dan memperparah efek rumah kaca karena gas menumpuk di atmosfer.",
			"option_a": {"label": "Pelajari grafik korelasi antara hilangnya vegetasi dengan tren peningkatan suhu sekitar.", "weights": {"AC": 8, "RO": 4}},
			"option_b": {"label": "Kalibrasi ulang alat ukur cuaca mini untuk memprediksi arah sebaran gas CO2.", "weights": {"AE": 8, "AC": 4}},
		},
		{
			"story": "Sebuah sensor termokopel tertancap di tanah gambut. Jarumnya mendeteksi panas membara jauh di bawah permukaan tanah.",
			"id": "s1_alat_ukur_suhu",
			"title": "Sensor Suhu Gambut",
			"sprite_path": "res://assets/props/stage1/s1_alat_ukur_suhu.png",
			"infographic_path": "res://assets/ui/infographics/info_s1_alat_ukur_suhu.png",
			"description": "Sensor mendeteksi suhu gambut 72°C di kedalaman 20cm (api tersembunyi). Panas ekstrem ini merusak unsur hara tanah dan membunuh mikroorganisme pengurai yang sangat penting bagi pemulihan ekosistem hutan.",
			"option_a": {"label": "Bandingkan data suhu ini dengan literatur daya tahan mikroorganisme tanah.", "weights": {"AC": 8, "RO": 4}},
			"option_b": {"label": "Gali permukaan tanah tersebut secara manual untuk memastikan titik api tersembunyi.", "weights": {"AE": 8, "CE": 6}},
		},
		{
			"story": "Hamparan abu dengan jejak jerigen bahan bakar tergeletak mencurigakan di semak sekitar batas desa.",
			"id": "s1_jejak_abu",
			"title": "Bekas Titik Kebakaran",
			"sprite_path": "res://assets/props/stage1/s1_jejak_abu.png",
			"infographic_path": "res://assets/ui/infographics/info_s1_jejak_abu.png",
			"description": "Terdapat jejak bahan bakar kimia pada sisa abu ini. Proses pembakaran paksa seperti ini menghancurkan biomassa dengan cepat dan memproduksi gas CO2 berlebih secara instan ke udara.",
			"option_a": {"label": "Reka alur abu di sekitar jerigen untuk memastikan suhu area ini sudah benar-benar aman.", "weights": {"AE": 8, "CE": 6}},
			"option_b": {"label": "Amati pola sebaran abu yang tertiup angin untuk melihat seberapa jauh dampak partikelnya.", "weights": {"RO": 8, "AC": 4}},
		},
	]
