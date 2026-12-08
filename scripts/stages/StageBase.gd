extends Node2D

## Base for all stages: builds the world from assets/maps/world_sN.json —
## BG quadrants, editable barriers/props (PropField), player, HUD, evidence,
## gate and exit. Layout data ALSO comes from the same JSON so world art and
## gameplay anchors never drift apart.
##
## Subclasses override get_evidence_data().

const EVIDENCE_SCRIPT := "res://scripts/objects/InteractiveArea.gd"
const EXIT_SCRIPT := "res://scripts/objects/StageExit.gd"
const PROPFIELD_SCRIPT := "res://scripts/objects/PropField.gd"
const HUD_SCENE := "res://scenes/ui/HUD.tscn"
const PLAYER_SCENE := "res://scenes/player/Player.tscn"
const VFX_SCRIPT := "res://scripts/vfx/AmbientOverlay.gd"

const WORLD_JSON := "res://assets/maps/world_s%d.json"

@export var stage_id: int = 1
@export var next_scene_path: String = ""

var hud: CanvasLayer
var map_size := 3072.0
var map_dimensions := Vector2(3072.0, 3072.0)
var _gate_body: StaticBody2D
var _gate_sprite: Sprite2D
var _beacon: Sprite2D
var _layout_json := {}
var _single_surf_img: Image = null

var _instinct_cooldown: float = 0.0
var _instinct_idle_timer: float = 0.0
var _pos_history: Array = []
var _pos_history_timer: float = 0.0
var _instinct_toast: PanelContainer = null


func get_evidence_data() -> Array:
	return []


func get_stage_title() -> String:
	return "Stage %d" % stage_id


func _load_world_json() -> void:
	if not _layout_json.is_empty():
		return
	if FileAccess.file_exists(ProjectSettings.globalize_path(WORLD_JSON % stage_id)):
		var f := FileAccess.open(WORLD_JSON % stage_id, FileAccess.READ)
		_layout_json = JSON.parse_string(f.get_as_text())


func layout() -> Dictionary:
	var l: Dictionary = {}
	var bg = get_node_or_null("MapBackground") as Sprite2D
	if bg != null and bg.texture != null:
		var sz: Vector2 = bg.texture.get_size() * bg.scale
		l["world_size"] = sz
		l["world"] = maxf(sz.x, sz.y)
		l["bg_texture"] = bg.texture
	else:
		_load_world_json()
		if _layout_json.has("world"):
			var w: float = float(_layout_json["world"])
			l["world_size"] = Vector2(w, w)
			l["world"] = w
		else:
			l["world_size"] = Vector2(3072, 3072)
			l["world"] = 3072.0

	var ysort = get_node_or_null("YSortWorld")

	# Player spawn
	var player = ysort.get_node_or_null("Player") if ysort != null else null
	if player != null:
		l["spawn"] = player.position
	elif _layout_json.has("layout") and _layout_json["layout"].has("spawn"):
		var sp = _layout_json["layout"]["spawn"]
		l["spawn"] = Vector2(sp[0], sp[1])
	else:
		l["spawn"] = Vector2(l["world_size"].x * 0.25, l["world_size"].y * 0.25)

	# Gates
	var gates_root = ysort.get_node_or_null("Gates") if ysort != null else null
	var gates_offset: Vector2 = gates_root.position if gates_root != null else Vector2.ZERO
	var gate = gates_root.get_node_or_null("BridgeBarrier") if gates_root != null else null
	if gate != null:
		l["gate"] = gates_offset + gate.position
	elif _layout_json.has("layout") and _layout_json["layout"].has("gate"):
		var gp = _layout_json["layout"]["gate"]
		l["gate"] = Vector2(gp[0], gp[1])
	else:
		l["gate"] = Vector2(l["world_size"].x * 0.8, l["world_size"].y * 0.8)

	var exit = gates_root.get_node_or_null("StageExit") if gates_root != null else null
	if exit != null:
		l["exit"] = gates_offset + exit.position
	elif _layout_json.has("layout") and _layout_json["layout"].has("exit"):
		var ep = _layout_json["layout"]["exit"]
		l["exit"] = Vector2(ep[0], ep[1])
	else:
		l["exit"] = l["gate"]

	# Evidence
	l["evidence"] = []
	var ev_root = ysort.get_node_or_null("Evidence") if ysort != null else null
	var ev_offset: Vector2 = ev_root.position if ev_root != null else Vector2.ZERO
	if ev_root != null and ev_root.get_child_count() > 0:
		for child in ev_root.get_children():
			if child is Node2D:
				l["evidence"].append(ev_offset + child.position)
	elif _layout_json.has("layout") and _layout_json["layout"].has("evidence"):
		for e in _layout_json["layout"]["evidence"]:
			l["evidence"].append(Vector2(e[0], e[1]))
	else:
		var half: Vector2 = l["world_size"] * 0.5
		l["evidence"] = [
			Vector2(half.x * 0.5, half.y * 0.5),
			Vector2(half.x * 1.5, half.y * 0.5),
			Vector2(half.x * 0.5, half.y * 1.5),
			Vector2(half.x * 1.5, half.y * 1.5)
		]

	l["stage"] = stage_id
	l["evidence_ids"] = []
	l["evidence_types"] = []
	for ed in get_evidence_data():
		var id_str: String = str(ed.get("id", ""))
		l["evidence_ids"].append(id_str)
		var is_npc: bool = ("npc" in id_str.to_lower()) or (str(ed.get("type", "")).to_lower() == "npc")
		l["evidence_types"].append("npc" if is_npc else "item")

	if stage_id == 3:
		var npd = ysort.get_node_or_null("NPC_NPD") if ysort != null else null
		if npd != null and npd is Node2D:
			l["npd_pos"] = npd.position
		else:
			l["npd_pos"] = Vector2(1800, 395)
	return l


func _ready() -> void:
	var bg = get_node_or_null("MapBackground") as Sprite2D
	if bg != null and bg.texture != null:
		map_dimensions = bg.texture.get_size() * bg.scale
		map_size = maxf(map_dimensions.x, map_dimensions.y)
	else:
		map_size = 3072.0
		_load_world_json()
		if _layout_json.has("world"):
			map_size = float(_layout_json["world"])
		map_dimensions = Vector2(map_size, map_size)
	_load_surface()
	GameManager.start_stage(stage_id)
	_spawn_background()
	_spawn_collision()
	_spawn_player()
	_spawn_hud()
	_spawn_evidence()
	_spawn_gate_and_exit()
	_spawn_ambient()
	_spawn_waypath()
	_connect_signals()
	# Play Stage BGM: Stage 1 & 2 use Warm Arpeggio; Stage 3 uses rich restorative Warm Arpeggio
	if stage_id == 3:
		GameAudio.play_music("bgm_warm_arpeggio_rich", -8.0)
	else:
		GameAudio.play_music("bgm_warm_arpeggio", -8.0)


## World art arrives pre-sliced into four quadrant textures or single MapBackground.
func _spawn_background() -> void:
	if get_node_or_null("MapBackground") != null:
		print("StageBase: using scene MapBackground")
		return
	var parent := get_node_or_null("BackgroundRoot")
	if parent == null:
		parent = self
	var half := map_size * 0.5
	var offs := {
		"tl": Vector2(0, 0), "tr": Vector2(half, 0),
		"bl": Vector2(0, half), "br": Vector2(half, half),
	}
	for k in offs:
		var path := "res://assets/maps/stage%d_bg_%s.png" % [stage_id, k]
		if not ResourceLoader.exists(path):
			path = "res://assets/maps/stage%d_bg.png" % stage_id
			var single := Sprite2D.new()
			single.name = "BG_" + k
			single.texture = load(path)
			single.centered = false
			single.z_index = -10
			parent.add_child(single)
			break
		var s := Sprite2D.new()
		s.name = "BG_" + k
		s.texture = load(path)
		s.centered = false
		s.position = offs[k]
		s.z_index = -10
		parent.add_child(s)


## ---- ground surface classification (footstep banks) ------------------------
const SURFACE_SCALE := 3
var _surf_imgs := {}
var _surf_half := 0.0


func _load_surface() -> void:
	var bg = get_node_or_null("MapBackground") as Sprite2D
	if bg != null and bg.texture != null:
		_single_surf_img = bg.texture.get_image()
		return
	for k in ["tl", "tr", "bl", "br"]:
		var p := "res://assets/maps/stage%d_bg_%s.png" % [stage_id, k]
		if not ResourceLoader.exists(p):
			continue
		var tex := load(p) as Texture2D
		if tex != null:
			_surf_imgs[k] = tex.get_image()
	if not _surf_imgs.is_empty():
		_surf_half = map_size * 0.5


## grass | dirt | stone | "" (unknown) from the background art under a point.
func surface_at(pos: Vector2) -> String:
	# 1. Spatial Stage-Specific Overrides
	if stage_id == 1:
		# Stage 1 Village Area: West zone (X < 1050, Y: 520..1800) is paved with stone blocks
		if pos.x < 1050.0 and pos.y >= 520.0 and pos.y <= 1800.0:
			if _single_surf_img != null:
				var bg = get_node_or_null("MapBackground") as Sprite2D
				var scale_v: Vector2 = bg.scale if bg != null else Vector2.ONE
				var lx := clampi(int(pos.x / scale_v.x), 0, _single_surf_img.get_width() - 1)
				var ly := clampi(int(pos.y / scale_v.y), 0, _single_surf_img.get_height() - 1)
				var c := _single_surf_img.get_pixel(lx, ly)
				if c.g > c.r * 1.15 and c.g > c.b * 1.20:
					return "grass"
			return "stone" # Crisp paving block footstep!
		# Stage 1 Bridge across River (X >= 1800, Y: 1220..1380)
		if pos.x >= 1800.0 and pos.y >= 1220.0 and pos.y <= 1380.0:
			return "stone"
	elif stage_id == 3:
		# Stage 3 River Bridge (X: 850..1100, Y: 1050..1350)
		if pos.x >= 850.0 and pos.x <= 1100.0 and pos.y >= 1050.0 and pos.y <= 1350.0:
			return "stone"
		# Stage 3 West burnt soil is predominantly dirt
		if pos.x < 850.0:
			return "dirt"

	# 2. General Texture RGB Analysis
	if _single_surf_img != null:
		var bg = get_node_or_null("MapBackground") as Sprite2D
		var scale_v: Vector2 = bg.scale if bg != null else Vector2.ONE
		var lx := clampi(int(pos.x / scale_v.x), 0, _single_surf_img.get_width() - 1)
		var ly := clampi(int(pos.y / scale_v.y), 0, _single_surf_img.get_height() - 1)
		var c := _single_surf_img.get_pixel(lx, ly)

		# Green foliage / lawn
		if c.g > c.r * 1.08 and c.g > c.b * 1.20:
			return "grass"
		# Neutral grey stone / paving / rock (balanced blue/red)
		if c.b > 0.35 and absf(c.r - c.b) < 0.20:
			return "stone"
		# Earthy brown soil / dirt road
		return "dirt"

	if _surf_imgs.is_empty():
		return ""
	var q := ("t" if pos.y < _surf_half else "b") \
		+ ("l" if pos.x < _surf_half else "r")
	var img: Image = _surf_imgs.get(q)
	if img == null:
		return ""
	var q_lx := clampi(int((fmod(pos.x, _surf_half) / _surf_half) * img.get_width()), 0,
		img.get_width() - 1)
	var q_ly := clampi(int((fmod(pos.y, _surf_half) / _surf_half) * img.get_height()), 0,
		img.get_height() - 1)
	var q_c := img.get_pixel(q_lx, q_ly)
	if q_c.g > q_c.r * 1.08 and q_c.g > q_c.b * 1.20:
		return "grass"
	if q_c.b > 0.35 and absf(q_c.r - q_c.b) < 0.20:
		return "stone"
	return "dirt"


## Editable barrier/prop world. Adopts WorldCollision or editor-baked PropField if present.
func _spawn_collision() -> void:
	if get_node_or_null("WorldCollision") != null or get_node_or_null("Barriers") != null:
		print("StageBase: using scene WorldCollision (StaticBody2D)")
		return
	var baked := $YSortWorld.get_node_or_null("PropField")
	if baked != null:
		baked.set("stage_id", stage_id)
		if baked.has_method("adopt_baked"):
			baked.call("adopt_baked")
		return
	var pf := Node2D.new()
	pf.set_script(load(PROPFIELD_SCRIPT))
	$YSortWorld.add_child(pf)
	pf.call("build", stage_id, $YSortWorld)


func _spawn_player() -> void:
	var ysort = get_node_or_null("YSortWorld")
	if ysort != null and ysort.get_node_or_null("Player") != null:
		print("StageBase: adopted scene Player at ", ysort.get_node("Player").position)
		return
	var player_scene: PackedScene = load(PLAYER_SCENE)
	var player := player_scene.instantiate()
	player.name = "Player"
	player.position = layout()["spawn"]
	if ysort != null:
		ysort.add_child(player)
	else:
		add_child(player)


func _spawn_hud() -> void:
	var existing_hud := get_node_or_null("UILayer/HUD")
	if existing_hud == null:
		existing_hud = get_node_or_null("HUD")
	if existing_hud != null:
		hud = existing_hud as CanvasLayer
	else:
		var hud_scene: PackedScene = load(HUD_SCENE)
		hud = hud_scene.instantiate()
		var layer := get_node_or_null("UILayer")
		if layer != null:
			layer.add_child(hud)
		else:
			add_child(hud)
	hud.set_stage(stage_id, get_stage_title(), layout())


## The CanvasLayer that screen-space UI (popups, HUD) must be parented to.
func ui_layer() -> Node:
	var layer := get_node_or_null("UILayer")
	return layer if layer != null else self


func _spawn_evidence() -> void:
	var ysort: Node = get_node_or_null("YSortWorld")
	var ev_root: Node2D = ysort.get_node_or_null("Evidence") if ysort != null else null
	var entries: Array = get_evidence_data()
	if ev_root != null and ev_root.get_child_count() > 0:
		for i in ev_root.get_child_count():
			var area = ev_root.get_child(i)
			if i < entries.size():
				var data: Dictionary = entries[i]
				area.object_id = str(data.get("id", "obj_%d" % (i + 1)))
				area.display_name = str(data.get("title", "Bukti"))
				area.stage_id = stage_id
				area.evidence_data = data
				if area.get_node_or_null("Sprite") and data.has("sprite_path"):
					area.get_node("Sprite").texture = load(str(data["sprite_path"]))
		print("StageBase: adopted scene Evidence (%d)" % ev_root.get_child_count())
		return
	if ev_root == null:
		ev_root = Node2D.new()
		ev_root.name = "Evidence"
		if ysort != null:
			ysort.add_child(ev_root)
	var positions: Array = layout()["evidence"]
	for i in entries.size():
		var new_data: Dictionary = entries[i]
		var new_area := Area2D.new()
		new_area.set_script(load(EVIDENCE_SCRIPT))
		new_area.object_id = str(new_data.get("id", "obj_%d" % (i + 1)))
		new_area.display_name = str(new_data.get("title", "Bukti"))
		new_area.stage_id = stage_id
		new_area.evidence_data = new_data
		new_area.position = positions[i]
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		new_area.add_child(sprite)
		var col := CollisionShape2D.new()
		col.name = "Collision"
		new_area.add_child(col)
		ev_root.add_child(new_area)


func _spawn_gate_and_exit() -> void:
	var ysort: Node = get_node_or_null("YSortWorld")
	var gates_root: Node2D = ysort.get_node_or_null("Gates") if ysort != null else null
	if gates_root != null and gates_root.get_child_count() > 0:
		var baked_gate: Node = gates_root.get_node_or_null("BridgeBarrier")
		var baked_exit: Node = gates_root.get_node_or_null("StageExit")
		if baked_gate != null:
			_gate_body = baked_gate
		if baked_exit != null:
			_exit_area = baked_exit
			baked_exit.set("stage_id", stage_id)
			baked_exit.set("next_scene_path", next_scene_path)
		print("StageBase: adopted scene Gates (gate=%s exit=%s, stage_id=%d)"
				% [_gate_body != null, _exit_area != null, stage_id])
		if GameManager.is_bridge_unlocked(stage_id):
			call_deferred("_on_bridge_unlocked", stage_id)
		return
	if gates_root == null:
		gates_root = Node2D.new()
		gates_root.name = "Gates"
		if ysort != null:
			ysort.add_child(gates_root)
	var gate_pos: Vector2 = layout()["gate"]

	# locked gate: solid body that gets disabled once 2 clues are analysed
	var gate_root := StaticBody2D.new()
	gate_root.name = "BridgeBarrier"
	gate_root.position = gate_pos
	var gate_col := CollisionShape2D.new()
	gate_col.name = "BridgeGate"
	var shape := RectangleShape2D.new()
	shape.size = Vector2(450, 450)
	gate_col.shape = shape
	gate_root.add_child(gate_col)
	gates_root.add_child(gate_root)
	_gate_body = gate_root

	_gate_sprite = Sprite2D.new()
	_gate_sprite.name = "GateLockedSprite"
	_gate_sprite.position = gate_pos
	_gate_sprite.z_index = 2
	_gate_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if ResourceLoader.exists("res://assets/props/common/bridge_locked.png"):
		_gate_sprite.texture = load("res://assets/props/common/bridge_locked.png")
	add_child(_gate_sprite)

	var exit_pos: Vector2 = layout()["exit"]
	var exit := Area2D.new()
	exit.name = "StageExit"
	exit.set_script(load(EXIT_SCRIPT))
	exit.next_scene_path = next_scene_path
	exit.stage_id = stage_id
	exit.position = exit_pos
	var exit_sprite := Sprite2D.new()
	exit_sprite.name = "Sprite"
	exit_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	exit.add_child(exit_sprite)
	var exit_col := CollisionShape2D.new()
	exit_col.name = "Collision"
	var eshape := CircleShape2D.new()
	eshape.radius = 180.0
	exit_col.shape = eshape
	gates_root.add_child(exit)
	_exit_area = exit


var _exit_area: Node = null


func _connect_signals() -> void:
	GameManager.gate_unlocked.connect(_on_bridge_unlocked)
	GameManager.evidence_analyzed_changed.connect(_on_evidence_analyzed_instinct_reset)


func _on_evidence_analyzed_instinct_reset(_stage: int, _cnt: int) -> void:
	_instinct_idle_timer = 0.0
	_pos_history.clear()


func _on_bridge_unlocked(unlocked_stage: int) -> void:
	if unlocked_stage != stage_id:
		return
	if _gate_body and is_instance_valid(_gate_body):
		for child in _gate_body.get_children():
			if child is CollisionShape2D or child is CollisionPolygon2D:
				child.set_deferred("disabled", true)
	if _gate_sprite and is_instance_valid(_gate_sprite):
		var tween := create_tween()
		tween.tween_property(_gate_sprite, "modulate:a", 0.0, 0.8)
		tween.tween_callback(_gate_sprite.queue_free)
	_spawn_exit_beacon()


## When 2 clues are analysed, the road opens naturally.
func _spawn_exit_beacon() -> void:
	# Sci-fi teleport beacon removed in favor of natural wooden signpost in StageExit.gd
	pass


## Soft VFX live on their own overlay layer (LINEAR); pixel sprites stay NEAREST.
func _spawn_ambient() -> void:
	var fx = get_node_or_null("AmbientOverlay")
	if fx != null and fx.get_script() == null:
		fx.free()
		fx = null
	if fx == null:
		fx = Node2D.new()
		fx.name = "AmbientOverlay"
		fx.z_index = 25
		fx.set_script(load(VFX_SCRIPT))
		add_child(fx)
	if fx.has_method("setup"):
		fx.setup(stage_id)


func _spawn_waypath() -> void:
	var wp = get_node_or_null("WaypathTrail")
	if wp == null:
		wp = Node2D.new()
		wp.name = "WaypathTrail"
		wp.z_index = -2
		wp.set_script(load("res://scripts/objects/WaypathTrail.gd"))
		wp.stage_id = stage_id
		add_child(wp)


# ==============================================================================
# DETECTIVE INSTINCT & 30-SECOND IDLE/LOST GUIDANCE SYSTEM
# ==============================================================================

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_SPACE, KEY_SHIFT, KEY_Q]:
			if not GameManager.is_input_locked() and _instinct_cooldown <= 0.0:
				trigger_detective_instinct(false)
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _instinct_cooldown > 0.0:
		_instinct_cooldown -= delta

	# Track player exploration only while stage clues are still needed
	var count: int = int(GameManager.evidence_analyzed.get(stage_id, 0))
	if count >= GameManager.REQUIRED_PER_STAGE or GameManager.is_input_locked():
		_instinct_idle_timer = 0.0
		return

	var p := _get_player()
	if p == null:
		return

	_pos_history_timer += delta
	if _pos_history_timer >= 1.0:
		_pos_history_timer = 0.0
		_pos_history.append(p.global_position)
		if _pos_history.size() > 30:
			_pos_history.pop_front()

	# Idle or wandering in circles detection (30 seconds)
	_instinct_idle_timer += delta
	if _instinct_idle_timer >= 30.0 and _instinct_cooldown <= 0.0:
		var is_wandering_or_idle: bool = false
		if _pos_history.size() >= 15:
			var min_x: float = _pos_history[0].x
			var max_x: float = _pos_history[0].x
			var min_y: float = _pos_history[0].y
			var max_y: float = _pos_history[0].y
			for pt in _pos_history:
				min_x = minf(min_x, pt.x)
				max_x = maxf(max_x, pt.x)
				min_y = minf(min_y, pt.y)
				max_y = maxf(max_y, pt.y)
			var spread: float = maxf(max_x - min_x, max_y - min_y)
			# Area radius/bounding under 420px over 20-30s means player is lost or stuck
			if spread < 420.0:
				is_wandering_or_idle = true
		else:
			is_wandering_or_idle = true

		if is_wandering_or_idle:
			trigger_detective_instinct(true)
			_instinct_idle_timer = 0.0
			_instinct_cooldown = 35.0


func trigger_detective_instinct(is_auto: bool) -> void:
	var p := _get_player()
	if p == null:
		return

	_instinct_cooldown = 4.0 if not is_auto else 35.0

	var ev_nodes := get_tree().get_nodes_in_group("InteractiveArea")
	var candidates: Array = []
	for ev in ev_nodes:
		if ev is Node2D and not ev.get("analyzed") and not ev.get("_closed"):
			var st: int = int(ev.get("stage_id"))
			if st == stage_id:
				candidates.append(ev)

	if candidates.is_empty():
		if GameManager.is_bridge_unlocked(stage_id):
			_show_instinct_toast("🔍 Insting Detektif: Bukti lengkap! Pergilah ke pintu keluar stage.", Color(0.55, 1.0, 0.65))
		return

	# Sort candidates by distance to player -> find CLOSEST unanalyzed clue!
	var closest_ev: Node2D = null
	var min_dist: float = 999999.0
	for ev in candidates:
		var d: float = p.global_position.distance_to(ev.global_position)
		if d < min_dist:
			min_dist = d
			closest_ev = ev

	if closest_ev == null:
		return

	# 1. Acoustic radar wave ring from player
	_spawn_radar_wave(p.global_position)

	# 2. Highlight closest evidence with beacon arrow
	if closest_ev.has_method("ping_highlight"):
		closest_ev.call("ping_highlight", 4.5)

	# 3. Minimap pin pulse
	if hud != null and hud.get("_minimap") != null:
		var mm = hud.get("_minimap")
		if mm.has_method("ping_evidence"):
			mm.call("ping_evidence", closest_ev.global_position)

	# 4. Detective chime sound
	GameAudio.popup_open()

	# 5. Show directional toast banner
	var diff: Vector2 = closest_ev.global_position - p.global_position
	var cardinal: String = _get_cardinal_direction(diff)
	var dist_m: int = maxi(10, int(diff.length() / 15.0))

	var msg: String = ""
	if is_auto:
		msg = "🔍 Insting Detektif (Petunjuk): Terasa jejak mencurigakan di arah %s (~%dm)!" % [cardinal, dist_m]
	else:
		msg = "🔍 Insting Detektif: Tercium jejak petunjuk di arah %s (~%dm)!" % [cardinal, dist_m]

	_show_instinct_toast(msg, Color(1.0, 0.90, 0.45))


func _get_cardinal_direction(v: Vector2) -> String:
	var angle_deg := rad_to_deg(v.angle())
	if angle_deg < 0.0:
		angle_deg += 360.0

	if angle_deg >= 337.5 or angle_deg < 22.5:
		return "Timur"
	elif angle_deg < 67.5:
		return "Tenggara"
	elif angle_deg < 112.5:
		return "Selatan"
	elif angle_deg < 157.5:
		return "Barat Daya"
	elif angle_deg < 202.5:
		return "Barat"
	elif angle_deg < 247.5:
		return "Barat Laut"
	elif angle_deg < 292.5:
		return "Utara"
	else:
		return "Timur Laut"


func _spawn_radar_wave(origin: Vector2) -> void:
	var ring := Sprite2D.new()
	ring.name = "RadarPulse"
	ring.position = origin
	ring.z_index = 80
	if ResourceLoader.exists("res://assets/vfx/pollen_glow.png"):
		ring.texture = load("res://assets/vfx/pollen_glow.png")
	ring.modulate = Color(1.0, 0.85, 0.35, 0.85)
	ring.scale = Vector2(0.1, 0.1)
	add_child(ring)

	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2(1.8, 1.8), 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring, "modulate:a", 0.0, 1.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.chain().tween_callback(ring.queue_free)


func _show_instinct_toast(text: String, col: Color) -> void:
	var host: Node = ui_layer()
	if host == null:
		return

	if _instinct_toast != null and is_instance_valid(_instinct_toast):
		_instinct_toast.queue_free()

	_instinct_toast = PanelContainer.new()
	_instinct_toast.name = "InstinctToast"
	_instinct_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.06, 0.04, 0.94)
	sb.border_color = Color(0.72, 0.55, 0.25)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	_instinct_toast.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if PixelTheme.get_body_font() != null:
		lbl.add_theme_font_override("font", PixelTheme.get_body_font())
	lbl.add_theme_font_size_override("font_size", 21)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	_instinct_toast.add_child(lbl)

	_instinct_toast.anchor_left = 0.5
	_instinct_toast.anchor_right = 0.5
	_instinct_toast.anchor_top = 1.0
	_instinct_toast.anchor_bottom = 1.0
	_instinct_toast.offset_left = -300.0
	_instinct_toast.offset_right = 300.0
	_instinct_toast.offset_top = -68.0
	_instinct_toast.offset_bottom = -28.0
	_instinct_toast.modulate.a = 0.0

	host.add_child(_instinct_toast)

	var tw := create_tween()
	tw.tween_property(_instinct_toast, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.2)
	tw.tween_property(_instinct_toast, "modulate:a", 0.0, 0.5)
	tw.tween_callback(func():
		if _instinct_toast and is_instance_valid(_instinct_toast):
			_instinct_toast.queue_free()
			_instinct_toast = null
	)


func _get_player() -> Node2D:
	var ysort = get_node_or_null("YSortWorld")
	if ysort != null and ysort.get_node_or_null("Player") != null:
		return ysort.get_node("Player") as Node2D
	var p_nodes := get_tree().get_nodes_in_group("Player")
	if p_nodes.size() > 0:
		return p_nodes[0] as Node2D
	return null
