extends CanvasLayer

## HUD: stage label, clue progress, gate status, current Kolb style, and minimap.
## No modality (VAK/VARK) tracking — the game measures Kolb learning styles only.

const MinimapScript := preload("res://scripts/ui/Minimap.gd")
const PauseMenuScene := preload("res://scenes/ui/PauseMenu.tscn")

const STAGE_NAMES := {
	1: "Stage 1 — Investigasi Awal",
	2: "Stage 2 — Verifikasi Forensik",
	3: "Stage 3 — Restorasi",
}

const COL_GOLD := Color(1.0, 0.86, 0.45)
const COL_TEXT := Color(0.94, 0.92, 0.85)
const COL_DIM := Color(0.72, 0.70, 0.62)

var stage_id: int = 1
var _lbl_stage: Label
var _lbl_progress: Label
var _bar_fill: ColorRect
var _lbl_gate: Label
var _lbl_style: Label
var _minimap: Control
var _pause_menu: CanvasLayer
var _layout: Dictionary = {}
var _pips: Array = []
var _bar_segments: Array = []


func _ready() -> void:
	_build_ui()


func set_stage(id: int, stage_name: String = "", stage_layout: Dictionary = {}) -> void:
	stage_id = id
	_layout = stage_layout
	var sname: String = stage_name if stage_name != "" else str(STAGE_NAMES.get(id, "Stage %d" % id))
	_lbl_stage.text = sname.to_upper()
	if _minimap and _minimap.has_method("set_layout"):
		_minimap.set_layout(stage_layout)
	_refresh()


func _build_ui() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = PixelTheme.get_theme()
	add_child(root)

	# ---------------- top-left info card ----------------
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.11, 0.08, 0.05, 0.90)
	sb.border_color = Color(0.68, 0.48, 0.26)
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 18
	sb.content_margin_right = 22
	sb.content_margin_top = 12
	sb.content_margin_bottom = 12
	card.add_theme_stylebox_override("panel", sb)
	card.position = Vector2(14, 12)
	root.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	card.add_child(vb)

	_lbl_stage = _mk_label(vb, 30, COL_GOLD, 6, true)
	_lbl_progress = _mk_label(vb, 24, COL_TEXT, 5, false)

	# ---------------- Dual Segmented Evidence Bar (2 Bukti per Stage) ----------------
	var bar_row := HBoxContainer.new()
	bar_row.name = "ClueBarRow"
	bar_row.add_theme_constant_override("separation", 8)
	bar_row.custom_minimum_size = Vector2(0, 24)
	bar_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(bar_row)

	for i in GameManager.REQUIRED_PER_STAGE:
		var seg_panel := PanelContainer.new()
		seg_panel.name = "Segment_%d" % i
		seg_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		seg_panel.custom_minimum_size = Vector2(138, 24)
		seg_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var seg_bg := StyleBoxFlat.new()
		seg_bg.bg_color = Color(0.12, 0.10, 0.08, 0.95)
		seg_bg.border_color = Color(0.48, 0.38, 0.22)
		seg_bg.set_border_width_all(2)
		seg_bg.set_corner_radius_all(3)
		seg_bg.content_margin_left = 6
		seg_bg.content_margin_right = 6
		seg_bg.content_margin_top = 2
		seg_bg.content_margin_bottom = 2
		seg_panel.add_theme_stylebox_override("panel", seg_bg)
		bar_row.add_child(seg_panel)

		var fill_rect := ColorRect.new()
		fill_rect.name = "Fill"
		fill_rect.color = Color(0.18, 0.15, 0.12)
		fill_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fill_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		seg_panel.add_child(fill_rect)

		var seg_lbl := Label.new()
		seg_lbl.name = "Label"
		seg_lbl.text = "BUKTI %d" % (i + 1)
		seg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		seg_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		seg_lbl.set_anchors_preset(Control.PRESET_FULL_RECT)
		seg_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if PixelTheme.get_medium_font() != null:
			seg_lbl.add_theme_font_override("font", PixelTheme.get_medium_font())
		seg_lbl.add_theme_font_size_override("font_size", 18)
		seg_lbl.add_theme_color_override("font_color", Color(0.68, 0.65, 0.58))
		seg_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
		seg_lbl.add_theme_constant_override("outline_size", 3)
		seg_panel.add_child(seg_lbl)

		_bar_segments.append({
			"panel": seg_panel,
			"bg_style": seg_bg,
			"fill": fill_rect,
			"label": seg_lbl
		})

	_lbl_gate = _mk_label(vb, 23, Color(1.0, 0.9, 0.6), 5, false)

	# ---------------- bottom-left Kolb style ----------------
	_lbl_style = _mk_label(root, 23, Color(0.72, 1.0, 0.74), 5, false)
	_lbl_style.anchor_top = 1.0
	_lbl_style.anchor_bottom = 1.0
	_lbl_style.offset_left = 16.0
	_lbl_style.offset_top = -42.0
	_lbl_style.offset_right = 900.0
	_lbl_style.offset_bottom = -12.0

	# ---------------- minimap, top-right (262x262) ----------------
	_minimap = Control.new()
	_minimap.set_script(MinimapScript)
	_minimap.anchor_left = 1.0
	_minimap.anchor_right = 1.0
	_minimap.offset_left = -276.0
	_minimap.offset_top = 14.0
	_minimap.offset_right = -14.0
	_minimap.offset_bottom = 276.0
	root.add_child(_minimap)

	# ---------------- touch/mouse-friendly pause menu button ----------------
	var btn_menu := Button.new()
	btn_menu.text = "MENU (ESC)"
	btn_menu.custom_minimum_size = Vector2(175, 48)
	btn_menu.anchor_left = 1.0
	btn_menu.anchor_right = 1.0
	btn_menu.offset_left = -465.0
	btn_menu.offset_top = 14.0
	btn_menu.offset_right = -290.0
	btn_menu.offset_bottom = 62.0
	btn_menu.mouse_filter = Control.MOUSE_FILTER_STOP
	btn_menu.pressed.connect(_on_menu_pressed)
	if PixelTheme.get_medium_font() != null:
		btn_menu.add_theme_font_override("font", PixelTheme.get_medium_font())
	btn_menu.add_theme_font_size_override("font_size", 22)

	var sb_n := StyleBoxTexture.new()
	sb_n.texture = load("res://assets/ui/pause_btn_normal.png")
	sb_n.texture_margin_left = 8
	sb_n.texture_margin_right = 8
	sb_n.texture_margin_top = 6
	sb_n.texture_margin_bottom = 6
	var sb_h := StyleBoxTexture.new()
	sb_h.texture = load("res://assets/ui/pause_btn_hover.png")
	sb_h.texture_margin_left = 8
	sb_h.texture_margin_right = 8
	sb_h.texture_margin_top = 6
	sb_h.texture_margin_bottom = 6
	var sb_p := StyleBoxTexture.new()
	sb_p.texture = load("res://assets/ui/pause_btn_pressed.png")
	sb_p.texture_margin_left = 8
	sb_p.texture_margin_right = 8
	sb_p.texture_margin_top = 6
	sb_p.texture_margin_bottom = 6
	btn_menu.add_theme_stylebox_override("normal", sb_n)
	btn_menu.add_theme_stylebox_override("hover", sb_h)
	btn_menu.add_theme_stylebox_override("pressed", sb_p)
	btn_menu.add_theme_color_override("font_color", Color.WHITE)
	btn_menu.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.7))
	btn_menu.add_theme_color_override("font_outline_color", Color.BLACK)
	btn_menu.add_theme_constant_override("outline_size", 4)
	root.add_child(btn_menu)

	# ---------------- pause menu overlay ----------------
	_pause_menu = PauseMenuScene.instantiate()
	add_child(_pause_menu)

	GameManager.evidence_analyzed_changed.connect(_on_evidence)
	GameManager.gate_unlocked.connect(_on_gate)
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if _pause_menu != null:
				_pause_menu.toggle_menu()
				get_viewport().set_input_as_handled()


func _on_menu_pressed() -> void:
	if _pause_menu != null:
		_pause_menu.toggle_menu()


func _mk_label(parent: Node, size: int, color: Color, outline: int, is_title: bool = false) -> Label:
	var l := Label.new()
	var font := PixelTheme.get_title_font() if is_title else PixelTheme.get_body_font()
	if font != null:
		l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", outline)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _on_evidence(_stage: int, _count: int) -> void:
	_refresh()


func _on_gate(_stage: int) -> void:
	_refresh()


func _refresh() -> void:
	var count: int = int(GameManager.evidence_analyzed.get(stage_id, 0))
	var is_complete: bool = GameManager.is_bridge_unlocked(stage_id) or count >= GameManager.REQUIRED_PER_STAGE

	if is_complete:
		_lbl_progress.text = "Bukti lengkap (2/2) — pergilah ke pintu keluar!"
		_lbl_progress.add_theme_color_override("font_color", Color(0.55, 1.0, 0.65))
	else:
		_lbl_progress.text = "Bukti dianalisis: %d / %d" % [count, GameManager.REQUIRED_PER_STAGE]
		_lbl_progress.add_theme_color_override("font_color", COL_TEXT)

	# Update dual progress segments
	for i in _bar_segments.size():
		var seg: Dictionary = _bar_segments[i]
		var seg_fill: ColorRect = seg["fill"]
		var seg_lbl: Label = seg["label"]
		var seg_style: StyleBoxFlat = seg["bg_style"]

		if i < count:
			# Bukti ini sudah selesai dianalisis
			if is_complete:
				# Ketika kedua bukti selesai (2/2) -> Hijau emerald penuh 100%!
				seg_fill.color = Color(0.20, 0.68, 0.38, 0.95)
				seg_style.border_color = Color(0.45, 1.0, 0.60)
				seg_lbl.text = "[OK] BUKTI %d" % (i + 1)
				seg_lbl.add_theme_color_override("font_color", Color(0.95, 1.0, 0.95))
			else:
				# Baru bukti 1 (1/2) -> Emas investigasi cerah!
				seg_fill.color = Color(0.72, 0.52, 0.12, 0.95)
				seg_style.border_color = Color(1.0, 0.85, 0.40)
				seg_lbl.text = "[OK] BUKTI %d" % (i + 1)
				seg_lbl.add_theme_color_override("font_color", Color(1.0, 0.98, 0.82))
		else:
			# Belum dianalisis
			seg_fill.color = Color(0.14, 0.11, 0.08, 0.70)
			seg_style.border_color = Color(0.40, 0.32, 0.20)
			seg_lbl.text = "BUKTI %d (0/1)" % (i + 1)
			seg_lbl.add_theme_color_override("font_color", Color(0.60, 0.56, 0.48))

	if is_complete:
		_lbl_gate.text = "Jalur keluar: TERBUKA"
		_lbl_gate.add_theme_color_override("font_color", Color(0.6, 1.0, 0.62))
	else:
		_lbl_gate.text = "Jalur keluar: TERKUNCI (perlu %d bukti)" % GameManager.REQUIRED_PER_STAGE
		_lbl_gate.add_theme_color_override("font_color", Color(1.0, 0.9, 0.6))
	# Kolb style stays hidden during gameplay (revealed at the final
	# evaluation screen); keep the label as a subtle reminder only.
	_lbl_style.text = "Kumpulkan gaya belajar dari setiap keputusan"
