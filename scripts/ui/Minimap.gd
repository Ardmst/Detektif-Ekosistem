extends Control

## Minimap: stage thumbnail with the walkable corridor network.
## Markers use clean diamond pins for evidence, gate, and exit.
## The player is drawn as the detective's head centered on their true position.

const MAP_SIZE := 9216.0
const WIDGET_SIZE := 262.0
const PAD := 5.0

const COLOR_EVIDENCE := Color(1.0, 0.92, 0.45)        # Kuning Emas untuk bukti barang/alat/dokumen
const COLOR_NPC := Color(1.0, 0.52, 0.20)             # Oranye cerah untuk saksi/NPC
const COLOR_NPD := Color("c3e4f3")                    # Biru muda #C3E4F3 khusus titik NPD
const COLOR_EVIDENCE_DONE := Color(0.55, 0.55, 0.48)
const COLOR_GATE := Color(1.0, 0.42, 0.78)
const COLOR_GATE_OPEN := Color(0.48, 1.0, 0.50)
const COLOR_EXIT := Color(0.42, 1.0, 0.58)

const HEAD_SHEET := "res://assets/characters/main character/MainC_Idle_Front.PNG"

var _inner: Control
var _dots: Array = []
var _npd_pin: Control = null
var _gate_pin: Control
var _exit_pin: Control
var _exit_pulse: Control
var _pulse_t := 0.0
var _player_head: Control
var _player: Node2D
var _layout: Dictionary = {}


func _ready() -> void:
	custom_minimum_size = Vector2(WIDGET_SIZE, WIDGET_SIZE)
	size = Vector2(WIDGET_SIZE, WIDGET_SIZE)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.06, 0.06, 0.05, 0.94)
	sb.border_color = Color(0.62, 0.52, 0.30)
	sb.set_border_width_all(3)
	sb.content_margin_left = PAD
	sb.content_margin_right = PAD
	sb.content_margin_top = PAD
	sb.content_margin_bottom = PAD
	panel.add_theme_stylebox_override("panel", sb)
	add_child(panel)

	_inner = Control.new()
	_inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_inner.clip_contents = true
	_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_inner)


func set_layout(layout: Dictionary) -> void:
	_layout = layout
	_rebuild()


func _rebuild() -> void:
	for c in _inner.get_children():
		c.queue_free()
	_dots.clear()
	_gate_pin = null
	_exit_pin = null
	_exit_pulse = null
	_npd_pin = null
	_player_head = null

	var stage_id: int = int(_layout.get("stage", 1))
	var tex_path := "res://assets/maps/stage%d_mini.png" % stage_id
	if not ResourceLoader.exists(tex_path):
		tex_path = "res://assets/maps/stage%d_bg.png" % stage_id

	var thumb := TextureRect.new()
	thumb.set_anchors_preset(Control.PRESET_FULL_RECT)
	thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	thumb.stretch_mode = TextureRect.STRETCH_SCALE
	thumb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var cur_scene = get_tree().current_scene if get_tree() else null
	var bg_node = cur_scene.get_node_or_null("MapBackground") if cur_scene else null
	if _layout.has("bg_texture") and _layout["bg_texture"] != null:
		thumb.texture = _layout["bg_texture"]
	elif bg_node != null and bg_node is Sprite2D and bg_node.texture != null:
		thumb.texture = bg_node.texture
	elif ResourceLoader.exists(tex_path):
		thumb.texture = load(tex_path)
	_inner.add_child(thumb)

	# Gate pin
	var gate = _layout.get("gate", null)
	if gate != null:
		_gate_pin = _mk_pin(COLOR_GATE, 14)
		_gate_pin.position = _map(gate)
		_gate_pin.z_index = 5
		_inner.add_child(_gate_pin)

	# Exit pin (zona stage berikutnya)
	var ex = _layout.get("exit", null)
	if ex != null:
		_exit_pin = _mk_pin(COLOR_EXIT, 14)
		_exit_pin.position = _map(ex)
		_exit_pin.z_index = 6
		var pr := Panel.new()
		pr.show_behind_parent = true
		var psb := StyleBoxFlat.new()
		psb.bg_color = Color(0.2, 1.0, 0.5, 0.25)
		psb.border_color = Color(0.2, 1.0, 0.5, 0.9)
		psb.set_border_width_all(2)
		psb.set_corner_radius_all(14)
		pr.add_theme_stylebox_override("panel", psb)
		pr.size = Vector2(28, 28)
		pr.position = Vector2(-14, -14)
		pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pr.name = "Pulse"
		_exit_pin.add_child(pr)
		_exit_pulse = pr
		_inner.add_child(_exit_pin)

	# Evidence pins (diamond pins: NPC = Oranye, Item = Emas)
	var ev: Array = _layout.get("evidence", [])
	var ev_types: Array = _layout.get("evidence_types", [])
	var ev_ids: Array = _layout.get("evidence_ids", [])
	for i in ev.size():
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.z_index = 4

		var is_npc: bool = false
		if i < ev_types.size():
			is_npc = (str(ev_types[i]).to_lower() == "npc")
		elif i < ev_ids.size():
			is_npc = ("npc" in str(ev_ids[i]).to_lower())

		var base_color: Color = COLOR_NPC if is_npc else COLOR_EVIDENCE

		# Dark outline
		var outline := ColorRect.new()
		outline.color = Color(0.1, 0.08, 0.05, 0.95)
		outline.size = Vector2(12, 12)
		outline.position = Vector2(-6, -6)
		outline.rotation_degrees = 45.0
		outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(outline)

		# Diamond core
		var core := ColorRect.new()
		core.name = "Core"
		core.color = base_color
		core.size = Vector2(8, 8)
		core.position = Vector2(-4, -4)
		core.rotation_degrees = 45.0
		core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(core)

		holder.position = _map(ev[i])
		_inner.add_child(holder)
		_dots.append({"holder": holder, "core": core, "index": i, "is_npc": is_npc, "base_color": base_color})

	# Titik NPD Easter Egg (Warna khusus #C3E4F3 di Stage 3)
	if _layout.has("npd_pos") or stage_id == 3:
		var npd_pos: Vector2 = _layout.get("npd_pos", Vector2(1800, 395))
		var npd_pin := Control.new()
		npd_pin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		npd_pin.z_index = 5

		var npd_outline := ColorRect.new()
		npd_outline.color = Color(0.08, 0.12, 0.16, 0.95)
		npd_outline.size = Vector2(12, 12)
		npd_outline.position = Vector2(-6, -6)
		npd_outline.rotation_degrees = 45.0
		npd_outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
		npd_pin.add_child(npd_outline)

		var npd_core := ColorRect.new()
		npd_core.name = "Core"
		npd_core.color = COLOR_NPD
		npd_core.size = Vector2(8, 8)
		npd_core.position = Vector2(-4, -4)
		npd_core.rotation_degrees = 45.0
		npd_core.mouse_filter = Control.MOUSE_FILTER_IGNORE
		npd_pin.add_child(npd_core)

		npd_pin.position = _map(npd_pos)
		_inner.add_child(npd_pin)
		_npd_pin = npd_pin

	# Player head
	_player_head = _mk_player_head()
	_player_head.position = Vector2(-100, -100)
	_inner.add_child(_player_head)


func _mk_player_head() -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists(HEAD_SHEET):
		var tex: Texture2D = load(HEAD_SHEET)
		var frame := AtlasTexture.new()
		frame.atlas = tex
		frame.region = Rect2(6, 2, 20, 16)
		var head := TextureRect.new()
		head.texture = frame
		head.custom_minimum_size = Vector2(18, 15)
		head.size = Vector2(18, 15)
		head.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		head.stretch_mode = TextureRect.STRETCH_SCALE
		head.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(head)

		var ring := Panel.new()
		ring.show_behind_parent = true
		var rsb := StyleBoxFlat.new()
		rsb.bg_color = Color(1.0, 0.85, 0.3, 0.35)
		rsb.border_color = Color(1.0, 0.9, 0.45, 0.95)
		rsb.set_border_width_all(2)
		rsb.set_corner_radius_all(9)
		ring.add_theme_stylebox_override("panel", rsb)
		ring.size = Vector2(20, 18)
		ring.position = Vector2(-1, -1.5)
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(ring)
	else:
		var dot := ColorRect.new()
		dot.color = Color(0.4, 0.92, 1.0)
		dot.size = Vector2(9, 9)
		dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.add_child(dot)
	return holder


func _mk_pin(color: Color, sz: int) -> Control:
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var diamond := ColorRect.new()
	diamond.color = color
	diamond.size = Vector2(sz, sz)
	diamond.rotation_degrees = 45.0
	diamond.position = Vector2(-sz / 2.0, -sz / 2.0)
	diamond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(diamond)

	var outline := ColorRect.new()
	outline.color = Color(0.1, 0.08, 0.05, 0.9)
	outline.size = Vector2(sz + 3, sz + 3)
	outline.rotation_degrees = 45.0
	outline.position = Vector2(-(sz + 3) / 2.0, -(sz + 3) / 2.0)
	outline.show_behind_parent = true
	outline.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(outline)
	return holder


func _map(world_pos) -> Vector2:
	var p: Vector2 = world_pos if world_pos is Vector2 else Vector2(world_pos[0], world_pos[1])
	var inner := WIDGET_SIZE - PAD * 2.0
	var sz: Vector2 = _layout.get("world_size", Vector2.ZERO)
	if sz == Vector2.ZERO:
		var w: float = float(_layout.get("world", 3072.0))
		sz = Vector2(w, w)
	var nx := clampf(p.x / maxf(1.0, sz.x), 0.0, 1.0)
	var ny := clampf(p.y / maxf(1.0, sz.y), 0.0, 1.0)
	return Vector2(PAD + nx * inner, PAD + ny * inner)


func _process(delta: float) -> void:
	if _player_head == null:
		return
	if _player == null or not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("Player")
		if players.size() == 0:
			return
		_player = players[0]
	_player_head.position = _map(_player.global_position) - Vector2(10, 9)

	var sid := int(_layout.get("stage", 1))
	var done: int = int(GameManager.evidence_analyzed.get(sid, 0))
	_pulse_t += delta

	for d in _dots:
		var is_done: bool = d["index"] < done
		var core: ColorRect = d.get("core")
		var holder: Control = d.get("holder")
		var base_col: Color = d.get("base_color", COLOR_EVIDENCE)
		if core != null:
			core.color = COLOR_EVIDENCE_DONE if is_done else base_col
		if holder != null:
			if is_done:
				holder.modulate = Color(0.65, 0.65, 0.65, 0.70)
			else:
				var pulse: float = 0.82 + 0.18 * sin(_pulse_t * 3.0 + d["index"])
				holder.modulate = Color(1.0, 1.0, 1.0, pulse)

	if _npd_pin != null and is_instance_valid(_npd_pin):
		var npd_pulse: float = 0.85 + 0.15 * sin(_pulse_t * 3.5)
		_npd_pin.modulate = Color(1.0, 1.0, 1.0, npd_pulse)

	if _gate_pin != null:
		_set_pin_color(_gate_pin,
			COLOR_GATE_OPEN if GameManager.is_bridge_unlocked(sid) else COLOR_GATE)

	if _exit_pulse != null and is_instance_valid(_exit_pulse):
		var k := 0.5 + 0.5 * sin(_pulse_t * 3.2)
		_exit_pulse.modulate = Color(1, 1, 1, 0.35 + 0.55 * k)
		_exit_pulse.scale = Vector2.ONE * (0.85 + 0.3 * k)


func _set_pin_color(pin: Control, col: Color) -> void:
	for c in pin.get_children():
		if c is ColorRect:
			var rect := c as ColorRect
			if rect.size.x <= 14.0:
				rect.color = col


## Pings the closest evidence pin on the minimap during Detective Instinct
func ping_evidence(world_pos: Vector2) -> void:
	var target_map_pos := _map(world_pos)
	var closest_dot: Dictionary = {}
	var min_d := 99999.0
	for d in _dots:
		var h: Control = d.get("holder", null)
		if h != null and is_instance_valid(h):
			var dist := h.position.distance_to(target_map_pos)
			if dist < min_d:
				min_d = dist
				closest_dot = d

	if not closest_dot.is_empty():
		var h: Control = closest_dot["holder"]
		var core: ColorRect = closest_dot["core"]
		var orig_col: Color = closest_dot["base_color"]

		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(h, "scale", Vector2(1.9, 1.9), 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(core, "color", Color(1.0, 1.0, 1.0), 0.35)
		tw.chain().tween_property(h, "scale", Vector2(1.0, 1.0), 0.35).set_trans(Tween.TRANS_SINE)
		tw.tween_property(core, "color", orig_col, 0.35)
		tw.set_loops(4)
