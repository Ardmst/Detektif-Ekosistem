extends Control

## SciencePopup — the clue analysis window.
##
## Flow:  BOTTOM RPG DIALOGUE (4 story pages, SPACE to advance)  ->
##        CENTERED ANALYSIS (infographic + data)  ->  A/B decision  ->
##        coloured Kolb point feedback.
##
## While the story plays, the analysis card is fully hidden and a wide
## dialogue box hugs the bottom of the screen, RPG style. There is NO
## VAK/VARK modality tracking: the game measures Kolb styles only.

signal decision_made(stage_id: int, option: String, weights: Dictionary)
signal style_chosen(stage_id: int, style: String)

const STYLE_FROM_PAIR := {
	"CE+RO": "Diverger",
	"AC+RO": "Assimilator",
	"AC+AE": "Converger",
	"CE+AE": "Accommodator",
}
const MODE_COLORS := {
	"CE": Color(1.0, 0.62, 0.45),
	"RO": Color(0.55, 0.78, 1.0),
	"AC": Color(0.72, 0.62, 1.0),
	"AE": Color(0.55, 1.0, 0.62),
}
const MODE_NAMES := {
	"CE": "Concrete Experience",
	"RO": "Reflective Observation",
	"AC": "Abstract Conceptualization",
	"AE": "Active Experimentation",
}

const FONT_UI_REG := "res://assets/ui/fonts/Jersey25-Regular.ttf"
const FONT_UI_MED := "res://assets/ui/fonts/Jersey20-Regular.ttf"
const FONT_UI_SEMI := "res://assets/ui/fonts/Jersey20-Regular.ttf"
const FONT_UI_BOLD := "res://assets/ui/fonts/Jersey10-Regular.ttf"
const FONT_UI_ITALIC := "res://assets/ui/fonts/Jersey25-Regular.ttf"

var data: Dictionary = {}
var stage_id: int = 1
var object_id: String = ""

# --- bottom story dialog ---
var _dialog_root: PanelContainer
var _speaker_lbl: Label
var _page_lbl: RichTextLabel
var _page_counter: Label
var _story_art: TextureRect

# --- centered analysis card ---
var _root: PanelContainer
var _header: Label
var _analysis_box: VBoxContainer
var _img_rect: TextureRect
var _analysis_text: RichTextLabel
var _options_row: HBoxContainer
var _btn_a: Button
var _btn_b: Button
var _feedback: RichTextLabel
var _close_btn: Button

var _answered := false
var _in_story := true
var _pages: PackedStringArray = []
var _page_idx := 0
var _typewriter_chars: float = 0.0
var _typewriter_speed: float = 50.0
var _last_blip_step: int = -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = PixelTheme.get_theme()
	_build_ui()
	if not data.is_empty():
		_fill()


func setup(evidence: Dictionary, p_stage_id: int, p_object_id: String) -> void:
	data = evidence
	stage_id = p_stage_id
	object_id = p_object_id
	if is_inside_tree():
		_fill()


# --------------------------------------------------------------------------- UI
func _frame_style(_inner := 24) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.09, 0.06, 0.97)
	sb.border_color = Color(0.68, 0.48, 0.26)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 24
	sb.content_margin_bottom = 22
	return sb


func _thin_frame(margin := 12) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.16, 0.12, 0.08, 0.96)
	sb.border_color = Color(0.48, 0.35, 0.20)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	return sb


func _btn_box(tex_path: String) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	if ResourceLoader.exists(tex_path):
		sb.texture = load(tex_path)
	sb.texture_margin_left = 6
	sb.texture_margin_right = 6
	sb.texture_margin_top = 6
	sb.texture_margin_bottom = 6
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 14
	sb.content_margin_bottom = 14
	return sb


func _load_font(path: String, fallback: Font = null) -> Font:
	return load(path) if ResourceLoader.exists(path) else fallback


func _build_ui() -> void:
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.visible = false
	add_child(dim)

	var pop_reg := _load_font(FONT_UI_REG, PixelTheme.get_body_font())
	var pop_med := _load_font(FONT_UI_MED, pop_reg)
	var pop_semi := _load_font(FONT_UI_SEMI, pop_med)
	var pop_bold := _load_font(FONT_UI_BOLD, PixelTheme.get_title_font())
	var pop_italic := _load_font(FONT_UI_ITALIC, pop_med)

	# ================= BOTTOM RPG DIALOGUE =================
	_dialog_root = PanelContainer.new()
	_dialog_root.anchor_top = 1.0
	_dialog_root.anchor_bottom = 1.0
	_dialog_root.anchor_left = 0.0
	_dialog_root.anchor_right = 1.0
	_dialog_root.offset_left = 36
	_dialog_root.offset_right = -36
	_dialog_root.offset_top = -238
	_dialog_root.offset_bottom = -20
	_dialog_root.add_theme_stylebox_override("panel", _frame_style())

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	_dialog_root.add_child(row)

	var art_frame := PanelContainer.new()
	art_frame.add_theme_stylebox_override("panel", _thin_frame(8))
	art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(art_frame)

	_story_art = TextureRect.new()
	_story_art.custom_minimum_size = Vector2(118, 118)
	_story_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_story_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_story_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art_frame.add_child(_story_art)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	row.add_child(col)

	_speaker_lbl = Label.new()
	if pop_bold != null:
		_speaker_lbl.add_theme_font_override("font", pop_bold)
	_speaker_lbl.add_theme_font_size_override("font_size", 30)
	_speaker_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	_speaker_lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	_speaker_lbl.add_theme_constant_override("outline_size", 3)
	col.add_child(_speaker_lbl)

	_page_lbl = RichTextLabel.new()
	_page_lbl.bbcode_enabled = true
	_page_lbl.fit_content = true
	_page_lbl.scroll_active = false
	_page_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if pop_reg != null:
		_page_lbl.add_theme_font_override("normal_font", pop_reg)
		_page_lbl.add_theme_font_override("italics_font", pop_italic if pop_italic else pop_reg)
		_page_lbl.add_theme_font_override("bold_font", pop_med if pop_med else pop_reg)
	_page_lbl.add_theme_font_size_override("normal_font_size", 28)
	_page_lbl.add_theme_font_size_override("italics_font_size", 28)
	_page_lbl.add_theme_font_size_override("bold_font_size", 28)
	_page_lbl.add_theme_constant_override("line_separation", 5)
	_page_lbl.add_theme_color_override("default_color", Color(0.96, 0.94, 0.89))
	col.add_child(_page_lbl)

	var hint_row := HBoxContainer.new()
	hint_row.add_theme_constant_override("separation", 12)
	col.add_child(hint_row)

	var hint := Label.new()
	hint.text = "[ SPASI ]  Lanjut"
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if pop_semi != null:
		hint.add_theme_font_override("font", pop_semi)
	hint.add_theme_font_size_override("font_size", 22)
	hint.add_theme_color_override("font_color", Color(0.98, 0.86, 0.45))
	hint.add_theme_color_override("font_outline_color", Color.BLACK)
	hint.add_theme_constant_override("outline_size", 2)
	hint_row.add_child(hint)

	_page_counter = Label.new()
	if pop_semi != null:
		_page_counter.add_theme_font_override("font", pop_semi)
	_page_counter.add_theme_font_size_override("font_size", 22)
	_page_counter.add_theme_color_override("font_color", Color(0.88, 0.84, 0.75))
	_page_counter.add_theme_color_override("font_outline_color", Color.BLACK)
	_page_counter.add_theme_constant_override("outline_size", 2)
	hint_row.add_child(_page_counter)

	add_child(_dialog_root)

	# ================= CENTERED ANALYSIS CARD =================
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_root = PanelContainer.new()
	_root.custom_minimum_size = Vector2(1280, 0)
	_root.add_theme_stylebox_override("panel", _frame_style())
	center.add_child(_root)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	_root.add_child(vb)

	_header = Label.new()
	_header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if pop_bold != null:
		_header.add_theme_font_override("font", pop_bold)
	_header.add_theme_font_size_override("font_size", 40)
	_header.add_theme_color_override("font_color", Color(1.0, 0.87, 0.45))
	_header.add_theme_color_override("font_outline_color", Color.BLACK)
	_header.add_theme_constant_override("outline_size", 3)
	vb.add_child(_header)

	var rule := ColorRect.new()
	rule.color = Color(0.62, 0.52, 0.30, 0.8)
	rule.custom_minimum_size = Vector2(0, 2)
	vb.add_child(rule)

	_analysis_box = VBoxContainer.new()
	_analysis_box.add_theme_constant_override("separation", 14)
	_analysis_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_analysis_box.visible = false
	vb.add_child(_analysis_box)

	var analysis_row := HBoxContainer.new()
	analysis_row.add_theme_constant_override("separation", 18)
	_analysis_box.add_child(analysis_row)

	var img_frame := PanelContainer.new()
	img_frame.add_theme_stylebox_override("panel", _thin_frame(8))
	img_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	analysis_row.add_child(img_frame)

	_img_rect = TextureRect.new()
	_img_rect.custom_minimum_size = Vector2(680, 425)
	_img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_img_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	img_frame.add_child(_img_rect)

	var text_frame := PanelContainer.new()
	text_frame.add_theme_stylebox_override("panel", _thin_frame(18))
	text_frame.custom_minimum_size = Vector2(440, 0)
	text_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	analysis_row.add_child(text_frame)

	_analysis_text = RichTextLabel.new()
	_analysis_text.bbcode_enabled = true
	_analysis_text.fit_content = true
	_analysis_text.scroll_active = false
	_analysis_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_analysis_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if pop_reg != null:
		_analysis_text.add_theme_font_override("normal_font", pop_reg)
		_analysis_text.add_theme_font_override("bold_font", pop_semi if pop_semi else pop_reg)
	_analysis_text.add_theme_font_size_override("normal_font_size", 27)
	_analysis_text.add_theme_font_size_override("bold_font_size", 27)
	_analysis_text.add_theme_constant_override("line_separation", 5)
	_analysis_text.add_theme_color_override("default_color", Color(0.96, 0.94, 0.88))
	text_frame.add_child(_analysis_text)

	_options_row = HBoxContainer.new()
	_options_row.add_theme_constant_override("separation", 18)
	_analysis_box.add_child(_options_row)

	_btn_a = _mk_option_button("A")
	_btn_b = _mk_option_button("B")

	_feedback = RichTextLabel.new()
	_feedback.bbcode_enabled = true
	_feedback.fit_content = true
	_feedback.custom_minimum_size = Vector2(0, 70)
	if pop_reg != null:
		_feedback.add_theme_font_override("normal_font", pop_reg)
		_feedback.add_theme_font_override("bold_font", pop_semi if pop_semi else pop_reg)
	_feedback.add_theme_font_size_override("normal_font_size", 25)
	_feedback.add_theme_font_size_override("bold_font_size", 25)
	_feedback.visible = false
	vb.add_child(_feedback)

	_close_btn = Button.new()
	_close_btn.text = "TUTUP"
	_close_btn.custom_minimum_size = Vector2(210, 52)
	if pop_semi != null:
		_close_btn.add_theme_font_override("font", pop_semi)
	_close_btn.add_theme_font_size_override("font_size", 25)
	_close_btn.add_theme_stylebox_override("normal", _btn_box(PixelTheme.BTN_PATH))
	_close_btn.add_theme_stylebox_override("hover", _btn_box(PixelTheme.BTN_HOVER_PATH))
	_close_btn.add_theme_stylebox_override("pressed", _btn_box(PixelTheme.BTN_HOVER_PATH))
	_close_btn.add_theme_color_override("font_color", Color.WHITE)
	_close_btn.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.7))
	_close_btn.add_theme_color_override("font_outline_color", Color.BLACK)
	_close_btn.add_theme_constant_override("outline_size", 2)
	_close_btn.pressed.connect(_on_close)
	var close_row := HBoxContainer.new()
	close_row.alignment = BoxContainer.ALIGNMENT_CENTER
	close_row.add_child(_close_btn)
	vb.add_child(close_row)


func _mk_option_button(letter: String) -> Button:
	var b := Button.new()
	b.name = "Btn" + letter
	b.custom_minimum_size = Vector2(0, 114)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var pop_semi := _load_font(FONT_UI_SEMI, PixelTheme.get_body_font())
	if pop_semi != null:
		b.add_theme_font_override("font", pop_semi)
	b.add_theme_font_size_override("font_size", 23)
	b.add_theme_stylebox_override("normal", _btn_box(PixelTheme.BTN_PATH))
	b.add_theme_stylebox_override("hover", _btn_box(PixelTheme.BTN_HOVER_PATH))
	b.add_theme_stylebox_override("pressed", _btn_box(PixelTheme.BTN_HOVER_PATH))
	b.add_theme_stylebox_override("focus", _btn_box(PixelTheme.BTN_HOVER_PATH))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.7))
	b.add_theme_color_override("font_outline_color", Color.BLACK)
	b.add_theme_constant_override("outline_size", 2)
	b.pressed.connect(_decide.bind(letter))
	_options_row.add_child(b)
	return b


# ------------------------------------------------------------------------ filling
func _fill() -> void:
	if data.is_empty():
		return
	GameManager.set_input_locked(true)
	_header.text = str(data.get("title", "BUKTI")).to_upper()
	_btn_a.text = "A.  " + str(data.get("option_a", {}).get("label", ""))
	_btn_b.text = "B.  " + str(data.get("option_b", {}).get("label", ""))
	_answered = false
	_in_story = true
	_analysis_box.visible = false
	_root.visible = false
	_feedback.visible = false
	_options_row.visible = true
	_close_btn.disabled = true

	# story pages: 4-page RPG dialogue, falling back to the legacy single
	# "story"/"description" text so the flow survives any data gap
	_pages = PackedStringArray()
	var sp: Variant = data.get("story_pages", [])
	if sp is Array:
		for p in sp:
			_pages.append(str(p))
	if _pages.is_empty():
		var story := str(data.get("story", ""))
		if story == "":
			story = str(data.get("description", ""))
		if story != "":
			_pages.append(story)
	_page_idx = 0

	# show the clue artwork beside the dialogue
	var art := str(data.get("sprite_path", ""))
	if art != "" and ResourceLoader.exists(art):
		_story_art.texture = load(art)
		_story_art.visible = true
	else:
		_story_art.visible = false

	_render_page()
	_load_analysis()


func _process(delta: float) -> void:
	if _in_story and _page_lbl and _page_lbl.visible_characters >= 0:
		var raw_len: int = _page_lbl.get_total_character_count()
		if _page_lbl.visible_characters < raw_len:
			_typewriter_chars += delta * _typewriter_speed
			var current_chars := int(_typewriter_chars)
			if current_chars > _page_lbl.visible_characters:
				_page_lbl.visible_characters = current_chars
				var step := current_chars / 3
				if step != _last_blip_step:
					_last_blip_step = step
					var is_npc: bool = _speaker_lbl != null and (_speaker_lbl.text.contains("NPD") or _speaker_lbl.text.contains("WARGA") or _speaker_lbl.text.contains("SAWIT") or _speaker_lbl.text.contains("RT") or _speaker_lbl.text.contains("WINDAH") or _speaker_lbl.text.contains("KEBAKARAN") or _speaker_lbl.text.contains("DAMKAR"))
					if is_instance_valid(GameAudio):
						GameAudio.voice_blip(is_npc, 0.06)


func _render_page() -> void:
	if _pages.is_empty():
		_show_analysis()
		return
	_page_idx = clampi(_page_idx, 0, _pages.size() - 1)
	_speaker_lbl.text = str(data.get("speaker", "Detektif Tedy")).to_upper()
	_page_lbl.text = "[i]%s[/i]" % _pages[_page_idx]
	_page_lbl.visible_characters = 0
	_typewriter_chars = 0.0
	_last_blip_step = -1
	_page_counter.text = "%d/%d" % [_page_idx + 1, _pages.size()]
	var is_last := _page_idx >= _pages.size() - 1
	_page_counter.get_parent().get_child(0).text = \
		"[ SPASI ]  Mulai analisis" if is_last else "[ SPASI ]  Lanjut"


func _load_analysis() -> void:
	var p := str(data.get("infographic_path", ""))
	if p != "" and ResourceLoader.exists(p):
		_img_rect.texture = load(p)
		_img_rect.visible = true
	else:
		_img_rect.visible = false
	_analysis_text.text = str(data.get("description", ""))


func _show_analysis() -> void:
	_in_story = false
	_dialog_root.visible = false
	_root.visible = true
	_analysis_box.visible = true
	_close_btn.disabled = false


# ------------------------------------------------------------------------- input
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	if event.keycode == KEY_SPACE and _in_story:
		_advance_page()
		get_viewport().set_input_as_handled()
	elif event.keycode == KEY_ESCAPE:
		if _in_story:
			_page_idx = _pages.size() - 1
			_advance_page()
		else:
			_on_close()
		get_viewport().set_input_as_handled()


func _advance_page() -> void:
	var raw_len: int = _page_lbl.get_total_character_count() if _page_lbl else 0
	if _page_lbl and _page_lbl.visible_characters >= 0 and _page_lbl.visible_characters < raw_len:
		_page_lbl.visible_characters = -1
		_typewriter_chars = 9999.0
		return

	GameAudio.page_next()
	if _page_idx >= _pages.size() - 1:
		_show_analysis()
		return
	_page_idx += 1
	_render_page()


func _on_close() -> void:
	if _in_story:
		_show_analysis()
		return
	GameManager.set_input_locked(false)
	queue_free()


func _exit_tree() -> void:
	# safety: never leave the world frozen if the popup dies unexpectedly
	GameManager.set_input_locked(false)


# ---------------------------------------------------------------------- decision
func _decide(option: String) -> void:
	if _answered:
		return
	_answered = true
	GameManager.set_input_locked(false)  # world unfreezes once a choice is made
	var key := "option_a" if option == "A" else "option_b"
	var opt: Dictionary = data.get(key, {})
	var weights: Dictionary = opt.get("weights", {})
	decision_made.emit(stage_id, option, weights)
	GameAudio.click()
	GameAudio.play_sfx("collect", -4.0)
	style_chosen.emit(stage_id, _dominant_style(weights))
	_options_row.visible = false
	# Kolb feedback is PRIVATE during play (hidden until the final evaluation
	# screen). Show a neutral confirmation instead.
	_feedback.text = "[center][color=#ffe066]Jawaban dicatat. Lanjutkan investigasi![/color][/center]"
	_feedback.visible = true
	# Tutup popup seketika setelah memilih tanpa perlu klik Tutup manual
	call_deferred("queue_free")


func _show_feedback(weights: Dictionary) -> void:
	var bits: Array[String] = []
	for mode in ["CE", "RO", "AC", "AE"]:
		var w := int(weights.get(mode, 0))
		if w > 0:
			bits.append("[color=#%s]%s +%d[/color]" % [MODE_COLORS[mode].to_html(false), mode, w])
	var total := 0
	for m in weights.keys():
		total += int(weights[m])
	var style := _dominant_style(weights)
	var lines: Array[String] = []
	lines.append("[center][b]Poin gaya belajar didapat:[/b]  " + "   ".join(bits) + "[/center]")
	lines.append("[center][color=#ffe066]Kecenderungan: %s  (+%d poin)[/color][/center]" % [style, total])
	_feedback.text = "\n".join(lines)
	_feedback.visible = true


func _dominant_style(weights: Dictionary) -> String:
	var style_scores := {"Diverger": 0, "Assimilator": 0, "Converger": 0, "Accommodator": 0}
	for pair in STYLE_FROM_PAIR.keys():
		var parts: PackedStringArray = pair.split("+")
		style_scores[STYLE_FROM_PAIR[pair]] = int(weights.get(parts[0], 0)) + int(weights.get(parts[1], 0))
	var best := "Balanced"
	var best_v := -1
	for s in style_scores.keys():
		if style_scores[s] > best_v:
			best_v = style_scores[s]
			best = s
	return best if best_v > 0 else "Balanced"
