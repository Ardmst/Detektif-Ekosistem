class_name EvaluationScreen
extends Control

## EvaluationScreen: per-stage Kolb results + final dominant style.
## Scoring is 100% Kolb (CE/RO/AC/AE) — there is no VAK/VARK modality tracking.

const STAGE_LABELS := {
	1: "Stage 1 - Investigasi Awal",
	2: "Stage 2 - Verifikasi Forensik",
	3: "Stage 3 - Restorasi",
}

const PROFILES := {
	"Diverger": "Kamu pembelajar Diverger: kuat dalam pengalaman konkret dan refleksi. Kamu pandai melihat situasi dari banyak sudut pandang dan peka terhadap konteks di lapangan.",
	"Assimilator": "Kamu pembelajar Assimilator: kuat dalam konsep abstrak dan observasi reflektif. Kamu unggul merangkum data dan teori menjadi model yang runtut.",
	"Converger": "Kamu pembelajar Converger: kombinasi konsep abstrak dan eksperimen aktif. Kamu suka mencari solusi praktis dari teori lalu mengujinya langsung.",
	"Accommodator": "Kamu pembelajar Accommodator: mengandalkan pengalaman langsung dan tindakan cepat. Kamu berani mencoba pendekatan baru di lapangan.",
	"Balanced": "Kamu pembelajar Balanced/Multimodal: skor keempat gaya belajarmu seimbang. Kamu fleksibel beradaptasi dengan berbagai situasi belajar.",
}

const MODE_COLORS := {
	"CE": Color(0.74, 0.22, 0.10),
	"RO": Color(0.10, 0.36, 0.64),
	"AC": Color(0.40, 0.18, 0.62),
	"AE": Color(0.12, 0.48, 0.22),
}

const MODE_NAMES := {
	"CE": "Concrete Experience",
	"RO": "Reflective Observation",
	"AC": "Abstract Conceptualization",
	"AE": "Active Experimentation",
}

@export var is_popup: bool = false
var _final_style: String = "Balanced"


static func show_evaluation_popup(parent: Node) -> CanvasLayer:
	if DisplayServer.get_name() == "headless":
		return null
	var layer := CanvasLayer.new()
	layer.name = "EvaluationPopupLayer"
	layer.layer = 110
	layer.process_mode = Node.PROCESS_MODE_ALWAYS

	var eval_scene = load("res://scenes/ui/EvaluationScreen.tscn")
	var eval_inst: Control
	if eval_scene:
		eval_inst = eval_scene.instantiate()
	else:
		eval_inst = load("res://scripts/ui/EvaluationScreen.gd").new()
	eval_inst.set("is_popup", true)
	eval_inst.process_mode = Node.PROCESS_MODE_ALWAYS
	eval_inst.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(eval_inst)

	parent.get_tree().paused = true
	GameManager.set_input_locked(true)

	parent.add_child(layer)
	return layer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = PixelTheme.get_theme()
	_final_style = KolbManager.get_final_style()
	_build()


func _mode_str(scores: Dictionary) -> String:
	return "CE %d   RO %d   AC %d   AE %d" % [
		int(scores.get("CE", 0)), int(scores.get("RO", 0)),
		int(scores.get("AC", 0)), int(scores.get("AE", 0)),
	]


func _build() -> void:
	# ---------------- Latar Belakang Stage 3 Blur & Gelap ----------------
	# Fallback latar belakang Stage 3 jika dibuka standalone (bukan popup)
	if not is_popup:
		var stage3_bg := TextureRect.new()
		stage3_bg.name = "Stage3FallbackBG"
		stage3_bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		if ResourceLoader.exists("res://assets/maps/user_map_stage3.png"):
			stage3_bg.texture = load("res://assets/maps/user_map_stage3.png")
		stage3_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stage3_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		stage3_bg.modulate = Color(0.75, 0.75, 0.80, 1.0)
		add_child(stage3_bg)

	# Overlay blur & gelap di atas game scene Stage 3
	var vig_node: ColorRect = get_node_or_null("Vignette") as ColorRect
	if vig_node == null:
		vig_node = ColorRect.new()
		vig_node.name = "Vignette"
		vig_node.set_anchors_preset(Control.PRESET_FULL_RECT)
		add_child(vig_node)

	if ResourceLoader.exists("res://assets/ui/screen_blur.gdshader"):
		var sm := ShaderMaterial.new()
		sm.shader = load("res://assets/ui/screen_blur.gdshader")
		vig_node.material = sm
	else:
		vig_node.color = Color(0.03, 0.04, 0.06, 0.68)

	var title_font := PixelTheme.get_title_font()
	var body_font := PixelTheme.get_body_font()

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# ---------------- Papan Kayu Clipboard Background ----------------
	var clipboard := TextureRect.new()
	clipboard.name = "WoodClipboard"
	clipboard.custom_minimum_size = Vector2(1240, 780)
	if ResourceLoader.exists("res://assets/ui/eval_wood_clipboard.png"):
		clipboard.texture = load("res://assets/ui/eval_wood_clipboard.png")
	clipboard.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	clipboard.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	clipboard.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	center.add_child(clipboard)

	# Animasi pop-up halus jika muncul di atas game
	if is_popup:
		clipboard.scale = Vector2(0.92, 0.92)
		clipboard.pivot_offset = clipboard.custom_minimum_size * 0.5
		clipboard.modulate = Color(1, 1, 1, 0)
		var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(clipboard, "scale", Vector2.ONE, 0.35)
		tw.tween_property(clipboard, "modulate:a", 1.0, 0.25)

	# ---------------- Lembar Kertas Raport Container ----------------
	var paper := Control.new()
	paper.name = "PaperRaportContent"
	paper.position = Vector2(80, 78)
	paper.size = Vector2(1080, 634)
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clipboard.add_child(paper)

	var vb := VBoxContainer.new()
	vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 8)
	paper.add_child(vb)

	# 1. KOP RAPORT RESMI (Hanya memakai 2 font utama game, outline_size = 0 agar tajam di kertas)
	var header_box := VBoxContainer.new()
	header_box.add_theme_constant_override("separation", 4)
	vb.add_child(header_box)

	var title := Label.new()
	title.text = "RAPORT HASIL EVALUASI DETEKTIF EKOSISTEM"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if title_font != null:
		title.add_theme_font_override("font", title_font)
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", Color(0.18, 0.11, 0.06))
	title.add_theme_constant_override("outline_size", 0)
	header_box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = "DIREKTORAT INVESTIGASI FORENSIK LINGKUNGAN - SIKLUS BELAJAR KOLB"
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if body_font != null:
		subtitle.add_theme_font_override("font", body_font)
	subtitle.add_theme_font_size_override("font_size", 23)
	subtitle.add_theme_color_override("font_color", Color(0.36, 0.25, 0.15))
	subtitle.add_theme_constant_override("outline_size", 0)
	header_box.add_child(subtitle)

	var meta_row := Label.new()
	meta_row.text = "DETEKTIF: TEDY   |   KASUS: RESTORASI EKOSISTEM GAMBUT   |   STATUS: SELESAI TUNTAS"
	meta_row.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if body_font != null:
		meta_row.add_theme_font_override("font", body_font)
	meta_row.add_theme_font_size_override("font_size", 21)
	meta_row.add_theme_color_override("font_color", Color(0.46, 0.35, 0.24))
	meta_row.add_theme_constant_override("outline_size", 0)
	header_box.add_child(meta_row)

	vb.add_child(_rule())

	# 2. BAGIAN I: TABEL CATATAN KEPUTUSAN PENYELIDIKAN (PER TAHAP)
	var sec1_title := Label.new()
	sec1_title.text = "I. CATATAN KEPUTUSAN PENYELIDIKAN PER STAGE"
	if title_font != null:
		sec1_title.add_theme_font_override("font", title_font)
	sec1_title.add_theme_font_size_override("font_size", 24)
	sec1_title.add_theme_color_override("font_color", Color(0.24, 0.15, 0.08))
	sec1_title.add_theme_constant_override("outline_size", 0)
	vb.add_child(sec1_title)

	var table_box := VBoxContainer.new()
	table_box.add_theme_constant_override("separation", 3)
	vb.add_child(table_box)

	# Table Header Row
	var th := PanelContainer.new()
	var th_sb := StyleBoxFlat.new()
	th_sb.bg_color = Color(0.86, 0.81, 0.72, 0.98)
	th_sb.border_color = Color(0.66, 0.58, 0.46)
	th_sb.set_border_width_all(1)
	th_sb.set_corner_radius_all(2)
	th_sb.content_margin_left = 12
	th_sb.content_margin_right = 12
	th_sb.content_margin_top = 5
	th_sb.content_margin_bottom = 5
	th.add_theme_stylebox_override("panel", th_sb)
	table_box.add_child(th)

	var th_row := HBoxContainer.new()
	th.add_child(th_row)
	_mk_col(th_row, "TAHAP INVESTIGASI", 360, true, Color(0.20, 0.12, 0.06))
	_mk_col(th_row, "PENDEKATAN GAYA", 220, true, Color(0.20, 0.12, 0.06))
	_mk_col(th_row, "SKOR PILAR ( CE / RO / AC / AE )", 0, true, Color(0.20, 0.12, 0.06), true)

	# 3 Stage Rows
	for stage_id in [1, 2, 3]:
		var style: String = KolbManager.get_stage_style(stage_id)
		var tr := PanelContainer.new()
		var tr_sb := StyleBoxFlat.new()
		tr_sb.bg_color = Color(0.97, 0.95, 0.91, 0.92) if stage_id % 2 == 1 else Color(0.93, 0.90, 0.84, 0.92)
		tr_sb.border_color = Color(0.78, 0.72, 0.62)
		tr_sb.set_border_width_all(1)
		tr_sb.content_margin_left = 12
		tr_sb.content_margin_right = 12
		tr_sb.content_margin_top = 5
		tr_sb.content_margin_bottom = 5
		tr.add_theme_stylebox_override("panel", tr_sb)
		table_box.add_child(tr)

		var tr_row := HBoxContainer.new()
		tr.add_child(tr_row)
		_mk_col(tr_row, str(STAGE_LABELS.get(stage_id, "Stage %d" % stage_id)), 360, false, Color(0.18, 0.12, 0.07))
		_mk_col(tr_row, style, 220, false, Color(0.10, 0.42, 0.20) if style != "Balanced" else Color(0.32, 0.24, 0.14))
		_mk_col(tr_row, _mode_str(KolbManager.get_stage_modes(stage_id)), 0, false, Color(0.24, 0.17, 0.10), true)

	vb.add_child(_rule())

	# 3. BAGIAN II: NILAI CAPAIAN 4 PILAR SIKLUS BELAJAR (KOLB)
	var sec2_title := Label.new()
	sec2_title.text = "II. CAPAIAN NILAI 4 PILAR SIKLUS BELAJAR (KOLB)"
	if title_font != null:
		sec2_title.add_theme_font_override("font", title_font)
	sec2_title.add_theme_font_size_override("font_size", 24)
	sec2_title.add_theme_color_override("font_color", Color(0.24, 0.15, 0.08))
	sec2_title.add_theme_constant_override("outline_size", 0)
	vb.add_child(sec2_title)

	var bars_box := VBoxContainer.new()
	bars_box.add_theme_constant_override("separation", 5)
	vb.add_child(bars_box)

	var totals: Dictionary = KolbManager.get_total_modes()
	var peak: int = 1
	for k in totals.keys():
		peak = max(peak, int(totals[k]))
	for mode in ["CE", "RO", "AC", "AE"]:
		bars_box.add_child(_mode_bar(mode, int(totals.get(mode, 0)), peak))

	vb.add_child(_rule())

	# 4. BAGIAN III: PREDIKAT KELULUSAN & PROFIL GAYA DOMINAN (Tanpa simbol bintang)
	var cert_box := PanelContainer.new()
	var cert_sb := StyleBoxFlat.new()
	cert_sb.bg_color = Color(0.92, 0.88, 0.80, 0.96)
	cert_sb.border_color = Color(0.68, 0.54, 0.36)
	cert_sb.set_border_width_all(2)
	cert_sb.set_corner_radius_all(3)
	cert_sb.content_margin_left = 18
	cert_sb.content_margin_right = 18
	cert_sb.content_margin_top = 10
	cert_sb.content_margin_bottom = 10
	cert_box.add_theme_stylebox_override("panel", cert_sb)
	vb.add_child(cert_box)

	var cert_vb := VBoxContainer.new()
	cert_vb.add_theme_constant_override("separation", 6)
	cert_box.add_child(cert_vb)

	var final_lbl := Label.new()
	final_lbl.name = "FinalStyle"
	final_lbl.text = "PREDIKAT GAYA BELAJAR DOMINAN: " + _final_style.to_upper()
	final_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if title_font != null:
		final_lbl.add_theme_font_override("font", title_font)
	final_lbl.add_theme_font_size_override("font_size", 28)
	final_lbl.add_theme_color_override("font_color", Color(0.10, 0.42, 0.20))
	final_lbl.add_theme_constant_override("outline_size", 0)
	cert_vb.add_child(final_lbl)

	var desc := Label.new()
	desc.name = "ProfileText"
	desc.text = PROFILES.get(_final_style, "")
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if body_font != null:
		desc.add_theme_font_override("font", body_font)
	desc.add_theme_font_size_override("font_size", 23)
	desc.add_theme_color_override("font_color", Color(0.20, 0.13, 0.08))
	desc.add_theme_constant_override("outline_size", 0)
	cert_vb.add_child(desc)

	# Spacer fleksibel agar barisan tombol rata penuh di bagian bawah panel kertas
	var bottom_spacer := Control.new()
	bottom_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(bottom_spacer)

	# 5. FOOTER BUTTONS DI BAGIAN BAWAH PANEL (Murni 2 font utama tanpa emoji sistem)
	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 28)
	vb.add_child(btn_row)

	var btn_n_tex := load("res://assets/ui/pause_btn_normal.png") if ResourceLoader.exists("res://assets/ui/pause_btn_normal.png") else null
	var btn_h_tex := load("res://assets/ui/pause_btn_hover.png") if ResourceLoader.exists("res://assets/ui/pause_btn_hover.png") else null
	var btn_p_tex := load("res://assets/ui/pause_btn_pressed.png") if ResourceLoader.exists("res://assets/ui/pause_btn_pressed.png") else null

	var btn := Button.new()
	btn.text = "MAIN LAGI"
	btn.custom_minimum_size = Vector2(240, 48)
	_style_btn(btn, btn_n_tex, btn_h_tex, btn_p_tex, title_font)
	btn.pressed.connect(_restart)
	btn_row.add_child(btn)

	var btn_menu := Button.new()
	btn_menu.text = "MENU UTAMA"
	btn_menu.custom_minimum_size = Vector2(240, 48)
	_style_btn(btn_menu, btn_n_tex, btn_h_tex, btn_p_tex, title_font)
	btn_menu.pressed.connect(_to_menu)
	btn_row.add_child(btn_menu)

	var btn_quit := Button.new()
	btn_quit.text = "KELUAR"
	btn_quit.custom_minimum_size = Vector2(210, 48)
	_style_btn(btn_quit, btn_n_tex, btn_h_tex, btn_p_tex, title_font)
	btn_quit.pressed.connect(_on_quit)
	btn_row.add_child(btn_quit)


func _mk_col(parent: Node, text: String, min_w: int, is_header: bool, col: Color, expand: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	if min_w > 0:
		l.custom_minimum_size = Vector2(min_w, 22)
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var font := PixelTheme.get_medium_font() if is_header else PixelTheme.get_body_font()
	if font:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 21 if is_header else 22)
	l.add_theme_color_override("font_color", col)
	l.add_theme_constant_override("outline_size", 0)
	parent.add_child(l)
	return l


func _style_btn(b: Button, n: Texture2D, h: Texture2D, p: Texture2D, font: Font) -> void:
	if n:
		var sbn := StyleBoxTexture.new(); sbn.texture = n; sbn.texture_margin_left = 10; sbn.texture_margin_right = 10; sbn.texture_margin_top = 8; sbn.texture_margin_bottom = 8
		var sbh := StyleBoxTexture.new(); sbh.texture = h; sbh.texture_margin_left = 10; sbh.texture_margin_right = 10; sbh.texture_margin_top = 8; sbh.texture_margin_bottom = 8
		var sbp := StyleBoxTexture.new(); sbp.texture = p; sbp.texture_margin_left = 10; sbp.texture_margin_right = 10; sbp.texture_margin_top = 8; sbp.texture_margin_bottom = 8
		b.add_theme_stylebox_override("normal", sbn)
		b.add_theme_stylebox_override("hover", sbh)
		b.add_theme_stylebox_override("pressed", sbp)
	if font:
		b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", Color(1.0, 0.95, 0.80))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.92))
	b.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04))
	b.add_theme_constant_override("outline_size", 4)


func _rule() -> Control:
	var r := ColorRect.new()
	r.color = Color(0.75, 0.66, 0.54, 0.75)
	r.custom_minimum_size = Vector2(0, 2)
	return r


func _mode_bar(mode: String, value: int, peak: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var body_font := PixelTheme.get_body_font()

	var name_lbl := Label.new()
	name_lbl.text = "%s  %s" % [mode, MODE_NAMES[mode]]
	name_lbl.custom_minimum_size = Vector2(330, 24)
	if body_font != null:
		name_lbl.add_theme_font_override("font", body_font)
	name_lbl.add_theme_font_size_override("font_size", 23)
	name_lbl.add_theme_color_override("font_color", MODE_COLORS.get(mode, Color.BLACK))
	name_lbl.add_theme_constant_override("outline_size", 0)
	row.add_child(name_lbl)

	# Raport score bar track
	var track := PanelContainer.new()
	track.custom_minimum_size = Vector2(620, 22)
	track.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var tsb := StyleBoxFlat.new()
	tsb.bg_color = Color(0.86, 0.82, 0.75)
	tsb.border_color = Color(0.68, 0.60, 0.48)
	tsb.set_border_width_all(1)
	tsb.set_corner_radius_all(2)
	track.add_theme_stylebox_override("panel", tsb)
	row.add_child(track)

	var fill := ColorRect.new()
	fill.color = MODE_COLORS.get(mode, Color.WHITE)
	var frac: float = float(value) / float(peak) if peak > 0 else 0.0
	fill.custom_minimum_size = Vector2(maxf(4.0, 614.0 * frac), 16)
	fill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	fill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	track.add_child(fill)

	var val := Label.new()
	val.text = "%d Poin" % value
	val.custom_minimum_size = Vector2(102, 24)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	if body_font != null:
		val.add_theme_font_override("font", body_font)
	val.add_theme_font_size_override("font_size", 23)
	val.add_theme_color_override("font_color", Color(0.20, 0.13, 0.08))
	val.add_theme_constant_override("outline_size", 0)
	row.add_child(val)

	return row


func _restart() -> void:
	get_tree().paused = false
	GameManager.set_input_locked(false)
	SaveManager.wipe_save()
	GameManager.reset_all()
	get_tree().change_scene_to_file("res://scenes/stages/Stage1.tscn")


func _to_menu() -> void:
	get_tree().paused = false
	GameManager.set_input_locked(false)
	GameManager.reset_all()
	get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")


func _on_quit() -> void:
	get_tree().paused = false
	GameManager.set_input_locked(false)
	get_tree().quit()
