extends CanvasLayer

## IntroMonologue: Bottom RPG-style story monologue & dialogue sequence.
## CanvasLayer (layer 95) guarantees rendering above world and HUD.
## Supports multi-page dialogue sequences with page counter and advance buttons.
## Locks player input on display and safely restores input when dismissed.

signal closed

const CHAR_PORTRAIT := "res://assets/characters/main character/MainC_Idle_Front.PNG"
const FONT_TITLE := "res://assets/ui/fonts/Jersey10-Regular.ttf"
const FONT_BODY := "res://assets/ui/fonts/Jersey25-Regular.ttf"
const FONT_SEMI := "res://assets/ui/fonts/Jersey20-Regular.ttf"

var _speaker: String = "DETEKTIF TEDY"
var _pages: Array[String] = []
var _current_page: int = 0
var _custom_portrait: Texture2D = null

var _box: PanelContainer
var _body_lbl: Label
var _page_lbl: Label
var _btn_advance: Button
var _prompt_lbl: Label
var _closing: bool = false
var _page_timer: float = 0.0
var _min_page_duration: float = 0.20 ## Grace period per page before inputs register
var _typewriter_chars: float = 0.0
var _typewriter_speed: float = 48.0
var _last_blip_step: int = -1


static func show_dialogue(
	parent: Node,
	speaker: String,
	text: String,
	on_closed: Callable = Callable(),
	custom_portrait: Texture2D = null,
	lock_movement: bool = true
) -> CanvasLayer:
	return show_pages(parent, speaker, [text], on_closed, custom_portrait, lock_movement)


static func show_pages(
	parent: Node,
	speaker: String,
	pages: Array,
	on_closed: Callable = Callable(),
	custom_portrait: Texture2D = null,
	lock_movement: bool = true
) -> CanvasLayer:
	if DisplayServer.get_name() == "headless":
		if on_closed.is_valid():
			on_closed.call()
		return null

	var mono = load("res://scripts/ui/IntroMonologue.gd").new()
	mono.layer = 95
	var typed_pages: Array[String] = []
	for p in pages:
		typed_pages.append(str(p))

	# Attach to root or parent
	var target = parent
	if target == null or not is_instance_valid(target):
		target = Engine.get_main_loop().root

	target.add_child(mono)
	mono.setup(speaker, typed_pages, custom_portrait, lock_movement)
	if on_closed.is_valid():
		mono.closed.connect(on_closed)
	return mono


func setup(
	speaker: String,
	pages: Array[String],
	custom_portrait: Texture2D = null,
	lock_movement: bool = true
) -> void:
	_speaker = speaker
	_pages = pages if not pages.is_empty() else ["..."]
	_current_page = 0
	_custom_portrait = custom_portrait
	_page_timer = 0.0
	_closing = false

	if lock_movement:
		GameManager.set_input_locked(true)

	var title_font: Font = load(FONT_TITLE) if ResourceLoader.exists(FONT_TITLE) else null
	var body_font: Font = load(FONT_BODY) if ResourceLoader.exists(FONT_BODY) else null
	var semi_font: Font = load(FONT_SEMI) if ResourceLoader.exists(FONT_SEMI) else body_font

	# Fullscreen overlay Control
	var root_ctrl := Control.new()
	root_ctrl.name = "RootOverlay"
	root_ctrl.set_anchors_preset(Control.PRESET_FULL_RECT)
	root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root_ctrl)

	# Soft dark vignette at bottom of screen
	var dim := ColorRect.new()
	dim.name = "BottomVignette"
	dim.anchor_left = 0.0
	dim.anchor_right = 1.0
	dim.anchor_top = 1.0
	dim.anchor_bottom = 1.0
	dim.offset_left = 0.0
	dim.offset_right = 0.0
	dim.offset_top = -280.0
	dim.offset_bottom = 0.0
	dim.color = Color(0.04, 0.02, 0.01, 0.65)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_ctrl.add_child(dim)

	# Main Dialogue Box (Anchored to screen bottom)
	_box = PanelContainer.new()
	_box.name = "DialogueBox"
	_box.custom_minimum_size = Vector2(1160, 210)
	_box.anchor_left = 0.0
	_box.anchor_right = 1.0
	_box.anchor_top = 1.0
	_box.anchor_bottom = 1.0
	_box.offset_left = 48.0
	_box.offset_right = -48.0
	_box.offset_top = -246.0
	_box.offset_bottom = -22.0
	_box.mouse_filter = Control.MOUSE_FILTER_STOP

	# Wooden RPG frame style
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.08, 0.05, 0.96)
	sb.border_color = Color(0.85, 0.65, 0.3)
	sb.set_border_width_all(4)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 24
	sb.content_margin_right = 24
	sb.content_margin_top = 22
	sb.content_margin_bottom = 16
	_box.add_theme_stylebox_override("panel", sb)
	root_ctrl.add_child(_box)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 22)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	_box.add_child(row)

	# Avatar Portrait Frame
	var art_frame := PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(110, 110)
	art_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var art_sb := StyleBoxFlat.new()
	art_sb.bg_color = Color(0.08, 0.05, 0.03, 0.98)
	art_sb.border_color = Color(0.65, 0.48, 0.22)
	art_sb.set_border_width_all(2)
	art_sb.set_corner_radius_all(2)
	art_frame.add_theme_stylebox_override("panel", art_sb)
	row.add_child(art_frame)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(96, 96)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _custom_portrait != null:
		portrait.texture = _custom_portrait
	elif ResourceLoader.exists(CHAR_PORTRAIT):
		var raw_tex: Texture2D = load(CHAR_PORTRAIT)
		var atlas := AtlasTexture.new()
		atlas.atlas = raw_tex
		atlas.region = Rect2(0, 0, 32, 33)
		portrait.texture = atlas
	art_frame.add_child(portrait)

	# Text Column
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 10)
	row.add_child(col)

	# Speaker Badge
	var spk := Label.new()
	spk.text = _speaker.to_upper()
	if title_font:
		spk.add_theme_font_override("font", title_font)
	spk.add_theme_font_size_override("font_size", 30)
	spk.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	spk.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.04))
	spk.add_theme_constant_override("outline_size", 3)
	col.add_child(spk)

	# Body Text
	_body_lbl = Label.new()
	_body_lbl.text = _pages[_current_page]
	_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if body_font:
		_body_lbl.add_theme_font_override("font", body_font)
	_body_lbl.add_theme_font_size_override("font_size", 28)
	_body_lbl.add_theme_constant_override("line_spacing", 5)
	_body_lbl.add_theme_color_override("font_color", Color(0.96, 0.94, 0.90))
	_body_lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02))
	_body_lbl.add_theme_constant_override("outline_size", 2)
	_body_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_body_lbl)

	# Bottom Footer Bar (Page indicator on left, Advance button on right)
	var footer := HBoxContainer.new()
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(footer)

	_page_lbl = Label.new()
	if semi_font:
		_page_lbl.add_theme_font_override("font", semi_font)
	_page_lbl.add_theme_font_size_override("font_size", 22)
	_page_lbl.add_theme_color_override("font_color", Color(0.85, 0.72, 0.42))
	_page_lbl.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02))
	_page_lbl.add_theme_constant_override("outline_size", 2)
	footer.add_child(_page_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_btn_advance = Button.new()
	_btn_advance.custom_minimum_size = Vector2(280, 42)
	if semi_font:
		_btn_advance.add_theme_font_override("font", semi_font)
	_btn_advance.add_theme_font_size_override("font_size", 22)
	_btn_advance.add_theme_color_override("font_color", Color(1.0, 0.94, 0.75))
	_btn_advance.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.9))
	_btn_advance.add_theme_color_override("font_outline_color", Color(0.1, 0.06, 0.02))
	_btn_advance.add_theme_constant_override("outline_size", 2)

	var btn_sb := StyleBoxFlat.new()
	btn_sb.bg_color = Color(0.24, 0.16, 0.08, 0.95)
	btn_sb.border_color = Color(0.82, 0.65, 0.32)
	btn_sb.set_border_width_all(2)
	btn_sb.set_corner_radius_all(3)
	btn_sb.content_margin_left = 12
	btn_sb.content_margin_right = 12
	_btn_advance.add_theme_stylebox_override("normal", btn_sb)

	var btn_sb_h := btn_sb.duplicate() as StyleBoxFlat
	btn_sb_h.bg_color = Color(0.36, 0.24, 0.12, 0.98)
	btn_sb_h.border_color = Color(1.0, 0.85, 0.45)
	_btn_advance.add_theme_stylebox_override("hover", btn_sb_h)

	_btn_advance.pressed.connect(_on_btn_advance_pressed)
	footer.add_child(_btn_advance)

	_update_page_display()

	# Anchor-safe entrance slide & fade (animates offsets, never raw position:y)
	_box.offset_top = -226.0
	_box.offset_bottom = -2.0
	_box.modulate.a = 0.0
	var enter_tw := create_tween()
	enter_tw.set_parallel(true)
	enter_tw.tween_property(_box, "modulate:a", 1.0, 0.22)
	enter_tw.tween_property(_box, "offset_top", -246.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	enter_tw.tween_property(_box, "offset_bottom", -22.0, 0.22).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	_page_timer += delta
	if _body_lbl and _body_lbl.visible_characters >= 0 and _body_lbl.visible_characters < _body_lbl.text.length():
		_typewriter_chars += delta * _typewriter_speed
		var current_chars := int(_typewriter_chars)
		if current_chars > _body_lbl.visible_characters:
			_body_lbl.visible_characters = current_chars
			var step := current_chars / 3
			if step != _last_blip_step:
				_last_blip_step = step
				var ch: String = _body_lbl.text.substr(mini(current_chars - 1, _body_lbl.text.length() - 1), 1)
				if ch.strip_edges() != "" and not ch in [".", ",", "!", "?", " ", "-", ":", ";", "(", ")"]:
					var is_npc: bool = _speaker.to_upper().contains("NPD") or _speaker.to_upper().contains("WARGA") or _speaker.to_upper().contains("SAWIT") or _speaker.to_upper().contains("RT") or _speaker.to_upper().contains("WINDAH") or _speaker.to_upper().contains("KEBAKARAN") or _speaker.to_upper().contains("DAMKAR")
					if is_instance_valid(GameAudio):
						GameAudio.voice_blip(is_npc, 0.06)


func _input(event: InputEvent) -> void:
	if _page_timer < _min_page_duration or _closing:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		# If clicked outside the button, still advance
		get_viewport().set_input_as_handled()
		_advance()
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_ENTER, KEY_E]:
			get_viewport().set_input_as_handled()
			_advance()


func _on_btn_advance_pressed() -> void:
	if _page_timer < _min_page_duration or _closing:
		return
	_advance()


func _advance() -> void:
	if _closing:
		return

	# If typewriter is still revealing, complete current page instantly on first click
	if _body_lbl and _body_lbl.visible_characters >= 0 and _body_lbl.visible_characters < _body_lbl.text.length():
		_body_lbl.visible_characters = -1
		_typewriter_chars = 9999.0
		return

	if _current_page < _pages.size() - 1:
		_current_page += 1
		_page_timer = 0.0
		GameAudio.page_next()
		_update_page_display()
	else:
		_close_monologue()


func _update_page_display() -> void:
	if _body_lbl:
		_body_lbl.text = _pages[_current_page]
		_body_lbl.visible_characters = 0
		_typewriter_chars = 0.0
		_last_blip_step = -1
	if _page_lbl:
		if _pages.size() > 1:
			_page_lbl.text = "HALAMAN %d / %d" % [_current_page + 1, _pages.size()]
		else:
			_page_lbl.text = ""
	if _btn_advance:
		if _current_page < _pages.size() - 1:
			_btn_advance.text = "LANJUT >> [SPASI]"
		else:
			_btn_advance.text = "MULAI INVESTIGASI >> [SPASI]"


func _close_monologue() -> void:
	if _closing:
		return
	_closing = true
	GameManager.set_input_locked(false)
	GameAudio.page_next()

	var tw := create_tween()
	tw.tween_property(_box, "modulate:a", 0.0, 0.18)
	tw.tween_callback(func() -> void:
		closed.emit()
		queue_free()
	)


func _exit_tree() -> void:
	# Guarantee player input is never left locked
	GameManager.set_input_locked(false)
