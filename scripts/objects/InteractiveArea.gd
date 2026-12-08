extends Area2D

## Interactive evidence object: shows prompt on player proximity,
## opens SciencePopup, records decision via signals.

const POPUP_SCENE := "res://scenes/ui/SciencePopup.tscn"

@export var object_id: String = ""
@export var display_name: String = ""
@export var stage_id: int = 1
@export var evidence_data: Dictionary = {}

var analyzed := false
var _closed := false
var _player_in := false
var _prompt: Label
var _status: Label
var _sprite: Sprite2D
var _glow: Sprite2D
var _t := 0.0
var _popup_open := false

var _smoke_wisp: CPUParticles2D = null
var _glint_sprite: Sprite2D = null
var _npc_badge: PanelContainer = null
var _instinct_beacon: Node2D = null

const GLOW_TEX := "res://assets/vfx/pollen_glow.png"
const SMOKE_TEX := "res://assets/vfx/smoke_puff.png"


func _is_npc() -> bool:
	var id_low := (object_id + " " + display_name).to_lower()
	return "npc" in id_low or "rt" in id_low or "damkar" in id_low or "peneliti" in id_low or "saksi" in id_low or "windah" in id_low or "kebakaran" in id_low


func _is_burnt_clue() -> bool:
	var s := (object_id + " " + display_name).to_lower()
	return ("abu" in s) or ("arang" in s) or ("bakar" in s) or ("fire" in s) or ("titik" in s)


func _ready() -> void:
	add_to_group("InteractiveArea")
	_sprite = $Sprite
	if _sprite and evidence_data.has("sprite_path"):
		_sprite.texture = load(str(evidence_data["sprite_path"]))
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if _is_npc():
			_sprite.position = Vector2(0, -14)
			_sprite.scale = Vector2(0.9, 0.9)
		else:
			_sprite.position = Vector2(0, -20)
			_sprite.scale = Vector2(0.85, 0.85)

	var spr_offset: Vector2 = _sprite.position if _sprite != null else Vector2.ZERO

	# soft pulsing halo so a clue is findable against the dense map art
	_glow = Sprite2D.new()
	_glow.name = "Glow"
	if ResourceLoader.exists(GLOW_TEX):
		_glow.texture = load(GLOW_TEX)
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_glow.position = spr_offset
		_glow.scale = Vector2(0.55, 0.55)
		_glow.modulate = Color(1.0, 0.92, 0.55, 0.55)
		_glow.z_index = -1
		add_child(_glow)

	var collision: CollisionShape2D = $Collision
	if collision:
		if collision.shape == null:
			var shape := CircleShape2D.new()
			shape.radius = 64.0
			collision.shape = shape
		elif collision.shape is CircleShape2D:
			collision.shape.radius = maxf(collision.shape.radius, 64.0)

	var pixel_font := PixelTheme.get_body_font()
	var prompt_y: float = spr_offset.y - (44.0 if _is_npc() else 38.0)

	_prompt = Label.new()
	if _is_npc():
		_prompt.text = "[E] Bicara: " + display_name
	else:
		_prompt.text = "[E] Analisis: " + display_name
	_prompt.position = Vector2(spr_offset.x - 130.0, prompt_y)
	_prompt.size = Vector2(260, 24)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.z_as_relative = false
	_prompt.z_index = 100
	if pixel_font:
		_prompt.add_theme_font_override("font", pixel_font)
	_prompt.add_theme_font_size_override("font_size", 18)
	_prompt.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 4)
	_prompt.visible = false
	add_child(_prompt)

	# persistent "done" label
	_status = Label.new()
	if _is_npc():
		_status.text = "[OK] Selesai Bicara"
	else:
		_status.text = "[OK] Sudah Dianalisis"
	_status.position = Vector2(spr_offset.x - 130.0, prompt_y)
	_status.size = Vector2(260, 24)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.z_as_relative = false
	_status.z_index = 100
	if pixel_font:
		_status.add_theme_font_override("font", pixel_font)
	_status.add_theme_font_size_override("font_size", 18)
	_status.add_theme_color_override("font_color", Color(0.45, 1.0, 0.55) if _is_npc() else Color(0.6, 1.0, 0.62))
	_status.add_theme_color_override("font_outline_color", Color.BLACK)
	_status.add_theme_constant_override("outline_size", 4)
	_status.visible = false
	add_child(_status)

	# ---------------- Natural Clue Indicators ----------------
	if _is_npc():
		_build_npc_badge(spr_offset)
	elif _is_burnt_clue():
		_build_smoke_wisp(spr_offset)
	else:
		_build_glint(spr_offset)

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	GameManager.evidence_analyzed_changed.connect(_on_stage_evidence)


func _build_npc_badge(spr_offset: Vector2) -> void:
	_npc_badge = PanelContainer.new()
	_npc_badge.name = "NpcBadge"
	_npc_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.12, 0.18, 0.92)
	sb.border_color = Color("c3e4f3")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 6
	sb.content_margin_right = 6
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	_npc_badge.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = "[ ? ] SAKSI"
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if PixelTheme.get_medium_font() != null:
		lbl.add_theme_font_override("font", PixelTheme.get_medium_font())
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", Color("c3e4f3"))
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 3)
	_npc_badge.add_child(lbl)

	_npc_badge.position = Vector2(spr_offset.x - 42.0, spr_offset.y - 50.0)
	_npc_badge.z_as_relative = false
	_npc_badge.z_index = 100
	add_child(_npc_badge)


func _build_smoke_wisp(spr_offset: Vector2) -> void:
	if not ResourceLoader.exists(SMOKE_TEX):
		return
	_smoke_wisp = CPUParticles2D.new()
	_smoke_wisp.name = "SmokeWisp"
	_smoke_wisp.texture = load(SMOKE_TEX)
	_smoke_wisp.amount = 5
	_smoke_wisp.lifetime = 2.4
	_smoke_wisp.preprocess = 1.2
	_smoke_wisp.speed_scale = 0.85
	_smoke_wisp.direction = Vector2(0.12, -1.0)
	_smoke_wisp.spread = 22.0
	_smoke_wisp.gravity = Vector2(0.0, -12.0)
	_smoke_wisp.initial_velocity_min = 10.0
	_smoke_wisp.initial_velocity_max = 22.0
	_smoke_wisp.scale_amount_min = 0.22
	_smoke_wisp.scale_amount_max = 0.42
	_smoke_wisp.color = Color(0.92, 0.90, 0.88, 0.30)
	_smoke_wisp.position = spr_offset + Vector2(0, 10)
	_smoke_wisp.z_index = 30
	add_child(_smoke_wisp)


func _build_glint(spr_offset: Vector2) -> void:
	_glint_sprite = Sprite2D.new()
	_glint_sprite.name = "SpecularGlint"
	_glint_sprite.texture = _make_glint_texture()
	_glint_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_glint_sprite.position = spr_offset + Vector2(10, -12)
	_glint_sprite.scale = Vector2.ZERO
	_glint_sprite.z_index = 10
	add_child(_glint_sprite)


func _make_glint_texture() -> ImageTexture:
	var w := 9
	var h := 9
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col_core := Color(1.0, 1.0, 1.0, 1.0)
	var col_mid := Color(1.0, 0.95, 0.70, 0.85)
	var col_edge := Color(1.0, 0.85, 0.40, 0.45)
	img.set_pixel(4, 4, col_core)
	for d in [1, 2, 3]:
		var c := col_mid if d == 1 else col_edge
		img.set_pixel(4 + d, 4, c)
		img.set_pixel(4 - d, 4, c)
		img.set_pixel(4, 4 + d, c)
		img.set_pixel(4, 4 - d, c)
	img.set_pixel(3, 3, col_edge)
	img.set_pixel(5, 3, col_edge)
	img.set_pixel(3, 5, col_edge)
	img.set_pixel(5, 5, col_edge)
	return ImageTexture.create_from_image(img)


func _on_stage_evidence(stage: int, count: int) -> void:
	if stage == stage_id and not analyzed \
			and count >= GameManager.REQUIRED_PER_STAGE:
		_mark_closed()


func _mark_closed() -> void:
	if _closed:
		return
	_closed = true
	_prompt.visible = false
	if _glow != null and is_instance_valid(_glow):
		_glow.visible = false
	if _npc_badge != null and is_instance_valid(_npc_badge):
		_npc_badge.visible = false
	if _smoke_wisp != null and is_instance_valid(_smoke_wisp):
		_smoke_wisp.emitting = false
		_smoke_wisp.visible = false
	if _glint_sprite != null and is_instance_valid(_glint_sprite):
		_glint_sprite.visible = false
	if _instinct_beacon != null and is_instance_valid(_instinct_beacon):
		_instinct_beacon.queue_free()
		_instinct_beacon = null
	if _status != null:
		_status.visible = true
	if _sprite != null and not _is_npc():
		_sprite.modulate = Color(0.65, 0.65, 0.65)


func _process(delta: float) -> void:
	_poll_interact()
	if analyzed or _closed:
		if _glow: _glow.visible = false
		if _npc_badge: _npc_badge.visible = false
		if _smoke_wisp: _smoke_wisp.emitting = false; _smoke_wisp.visible = false
		if _glint_sprite: _glint_sprite.visible = false
		return

	_t += delta

	# 1. Gentle bob + pulse halo
	if _glow != null:
		var pulse: float = 0.5 + 0.5 * sin(_t * 2.2)
		_glow.modulate.a = 0.30 + 0.28 * pulse
		_glow.scale = Vector2(0.50, 0.50) + Vector2(0.07, 0.07) * pulse

	# 2. NPC badge bobbing
	if _npc_badge != null and _npc_badge.visible:
		var spr_offset: Vector2 = _sprite.position if _sprite != null else Vector2.ZERO
		_npc_badge.position.y = (spr_offset.y - 50.0) + sin(_t * 3.2) * 2.5

	# 3. Specular glint twinkle every 3.5s
	if _glint_sprite != null:
		var cycle: float = fmod(_t, 3.5)
		if cycle < 0.6:
			var p: float = sin((cycle / 0.6) * PI)
			_glint_sprite.visible = true
			_glint_sprite.scale = Vector2.ONE * (0.3 + 0.9 * p)
			_glint_sprite.modulate.a = p
			_glint_sprite.rotation = _t * 2.0
		else:
			_glint_sprite.visible = false

	# 4. Clue sprite slight lift
	if not _is_npc() and _sprite != null:
		if _player_in and not analyzed and not _closed:
			var t := Time.get_ticks_msec() * 0.001
			_sprite.position.y = -20.0 - 2.5 * abs(sin(t * 3.0))
		else:
			_sprite.position.y = -20.0


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("Player") and not analyzed and not _closed:
		_player_in = true
		_prompt.visible = true
		if _npc_badge != null:
			_npc_badge.visible = false
		if _glow != null:
			_glow.modulate = Color(1.0, 0.98, 0.72, 0.85)
			_glow.scale = Vector2(0.72, 0.72)
		if _sprite != null:
			_sprite.scale = Vector2(1.05, 1.05) if _is_npc() else Vector2(0.92, 0.92)


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("Player"):
		_player_in = false
		_prompt.visible = false
		if _npc_badge != null and not analyzed and not _closed:
			_npc_badge.visible = true
		if _glow != null:
			_glow.modulate = Color(1.0, 0.92, 0.55, 0.55)
			_glow.scale = Vector2(0.55, 0.55)
		if _sprite != null:
			_sprite.scale = Vector2(1.0, 1.0) if _is_npc() else Vector2(0.85, 0.85)


func _unhandled_input(event: InputEvent) -> void:
	if _player_in and not analyzed and not _closed and event.is_action_pressed("interact"):
		_open_popup()
		get_viewport().set_input_as_handled()


## Also poll the action. A proximity prompt should never depend on the event
## being unhandled by some other Control, so this guarantees [E] works.
func _poll_interact() -> void:
	if _popup_open or analyzed or _closed or not _player_in:
		return
	if Input.is_action_just_pressed("interact"):
		_open_popup()


func _open_popup() -> void:
	if _popup_open:
		return
	_popup_open = true
	GameAudio.popup_open()
	var popup_scene: PackedScene = load(POPUP_SCENE)
	if popup_scene == null:
		push_error("SciencePopup.tscn not found")
		return
	var popup := popup_scene.instantiate()
	# Mount on the stage's CanvasLayer. Adding a Control to a Node2D would put it
	# in world space, where it scrolls away with the camera.
	var host: Node = _ui_host()
	if host == null:
		host = get_tree().current_scene
	if host == null:
		push_error("InteractiveArea: no UI host found for the popup")
		return
	host.add_child(popup)
	var merged := evidence_data.duplicate()
	var entry: Variant = GameManager.story_pages.get(object_id, null)
	if entry is Dictionary:
		merged["speaker"] = entry.get("speaker", "Detektif Tedy")
		merged["story_pages"] = entry.get("pages", [])
	popup.setup(merged, stage_id, object_id)
	popup.decision_made.connect(_on_decision)
	popup.style_chosen.connect(_on_style)
	popup.tree_exited.connect(func(): _popup_open = false)
	_prompt.visible = false


## Walk up the tree to the stage node, then use its CanvasLayer.
func _ui_host() -> Node:
	var n: Node = get_parent()
	while n != null:
		if n.has_method("ui_layer"):
			var layer: Node = n.ui_layer()
			if layer != null:
				return layer
		n = n.get_parent()
	return null


func _on_decision(p_stage_id: int, option: String, weights: Dictionary) -> void:
	analyzed = true
	_player_in = false
	_prompt.visible = false
	if _glow != null and is_instance_valid(_glow):
		_glow.visible = false
	if _npc_badge != null and is_instance_valid(_npc_badge):
		_npc_badge.visible = false
	if _smoke_wisp != null and is_instance_valid(_smoke_wisp):
		_smoke_wisp.emitting = false
		_smoke_wisp.visible = false
	if _glint_sprite != null and is_instance_valid(_glint_sprite):
		_glint_sprite.visible = false
	if _instinct_beacon != null and is_instance_valid(_instinct_beacon):
		_instinct_beacon.queue_free()
		_instinct_beacon = null
	if _status != null:
		_status.visible = true
	if not _is_npc():
		modulate = Color(0.65, 0.65, 0.65)
	set_deferred("monitorable", false)
	KolbManager.record_decision(p_stage_id, option, weights)
	GameManager.report_evidence_analyzed(stage_id)


## Detective Instinct Beacon: Highlight nearest unanalyzed clue with glowing arrow & pulse ring
func ping_highlight(duration: float = 4.5) -> void:
	if analyzed or _closed:
		return
	if _instinct_beacon != null and is_instance_valid(_instinct_beacon):
		_instinct_beacon.queue_free()

	_instinct_beacon = Node2D.new()
	_instinct_beacon.name = "InstinctBeacon"
	_instinct_beacon.z_index = 105
	add_child(_instinct_beacon)

	var spr_off: Vector2 = _sprite.position if _sprite != null else Vector2.ZERO

	# Downward glowing indicator
	var lbl := Label.new()
	lbl.text = ">> BUKTI TERDEKAT <<"
	lbl.position = Vector2(spr_off.x - 120.0, spr_off.y - 64.0)
	lbl.size = Vector2(240, 20)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if PixelTheme.get_medium_font() != null:
		lbl.add_theme_font_override("font", PixelTheme.get_medium_font())
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	_instinct_beacon.add_child(lbl)

	# Pulse ring sprite at ground level
	var ring := Sprite2D.new()
	if ResourceLoader.exists(GLOW_TEX):
		ring.texture = load(GLOW_TEX)
	ring.position = spr_off
	ring.modulate = Color(1.0, 0.85, 0.30, 0.75)
	ring.scale = Vector2(0.5, 0.5)
	ring.z_index = -1
	_instinct_beacon.add_child(ring)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(lbl, "position:y", spr_off.y - 72.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "scale", Vector2(1.1, 1.1), 0.6)
	tw.chain().tween_property(lbl, "position:y", spr_off.y - 64.0, 0.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	tw.tween_property(ring, "scale", Vector2(0.65, 0.65), 0.6)
	tw.set_loops(int(duration / 1.2))

	var exit_tw := create_tween()
	exit_tw.tween_interval(maxf(0.1, duration - 0.6))
	exit_tw.tween_property(_instinct_beacon, "modulate:a", 0.0, 0.6)
	exit_tw.tween_callback(func():
		if _instinct_beacon and is_instance_valid(_instinct_beacon):
			_instinct_beacon.queue_free()
			_instinct_beacon = null
	)


func _on_style(stage_id: int, style: String) -> void:
	KolbManager.record_style_points(stage_id, style)
