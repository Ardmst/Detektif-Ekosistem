@tool
extends Node2D

## PropField — builds the editable obstacle world from assets/maps/world_sN.json.
##
## Everything becomes REAL scene nodes under YSortWorld parents:
##   TerrainBarriers/<Poly_i>   StaticBody2D + CollisionPolygon2D (forest/water)
##   Props/<name>               StaticBody2D + Sprite2D + CollisionPolygon2D
##   Decor/<name>               Sprite2D only (flowers, tufts…)
## Moving/deleting a node in the editor moves/breaks its collider with it.
##
## EDITOR BAKE: with the stage scene open, tick `rebake` on the PropField node
## (Inspector) — the JSON world is instantiated as owned scene nodes so they
## PERSIST in the .tscn. Tick `unbake` to clear them again. At runtime a stage
## with baked nodes adopts them as-is (your manual edits survive), and only
## the dynamic bits (fires/lamps anim lists) are attached.
##
## Sprites use NEAREST (crisp pixel art). The editor draws CollisionPolygon2D
## outlines in its own overlay colour, so barriers are visible while editing.

const WORLD_JSON := "res://assets/maps/world_s%d.json"

@export var rebake := false : set = _set_rebake
@export var unbake := false : set = _set_unbake

var stage_id := 1
var _root_terrain: Node2D
var _root_props: Node2D
var _root_decor: Node2D
var _root_canopy: Node2D

## Prop kinds whose upper sprite region is drawn on the Canopy layer
## (canopy/roof covers the player walking underneath).
const CANOPY_KINDS: Array[String] = [
	"tree_big", "tree_med", "tree_round", "tree_acacia",
	"tree_small", "tree_small2", "bush_big", "house", "house_burnt"
]


func _ready() -> void:
	if Engine.is_editor_hint():
		return
	var ysort := get_parent()
	if ysort == null:
		return
	_root_props = ysort.get_node_or_null("Props")
	_root_decor = ysort.get_node_or_null("Decor")
	# baked world: re-attach fire/lamp overlays from the stage JSON
	if _root_props != null:
		adopt_baked()


## Called by StageBase when the scene already ships baked prop nodes.
func adopt_baked() -> void:
	if stage_id <= 0:
		return
	var path := WORLD_JSON % stage_id
	if not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		return
	var data: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string(path))
	var ysort := get_parent()
	if ysort == null:
		return
	_root_terrain = ysort.get_node_or_null("TerrainBarriers")
	if _root_terrain == null:
		_root_terrain = Node2D.new()
		_root_terrain.name = "TerrainBarriers"
		_root_terrain.y_sort_enabled = true
		ysort.add_child(_root_terrain)
	if _root_terrain.get_child_count() == 0:
		for i in data.get("terrain_polys", []).size():
			var pts: Array = data["terrain_polys"][i]
			_add_static_poly("Poly%d" % i, _to_vec2(pts), 1)
		for i in data.get("border", []).size():
			_add_static_poly("Border%d" % i, _to_vec2(data["border"][i]), 1)
	_attach_dynamic(data, ysort)


func _set_rebake(v: bool) -> void:
	rebake = false                                    # stays a momentary toggle
	if not v:
		return
	# works both in editor AND headless diag: bake for whichever scene root owns us
	if Engine.is_editor_hint():
		var ysort: Node2D = get_parent()
		if ysort != null:
			build(get_stub_stage(), ysort, true)
	else:
		var ysort2: Node2D = get_parent()
		if ysort2 != null:
			build(stage_id, ysort2, false)


func _set_unbake(v: bool) -> void:
	unbake = false
	if not Engine.is_editor_hint() or v == false:
		return
	var ysort := get_parent()
	if ysort == null:
		return
	for nm in ["TerrainBarriers", "Props", "Decor"]:
		var n := ysort.get_node_or_null(nm)
		if n != null:
			ysort.remove_child(n)
			n.free()


func get_stub_stage() -> int:
	# Stage1..3 scripts expose stage_id; fall back to parsing this scene path
	var st := owner if owner != null else get_tree().edited_scene_root
	if st != null and "stage_id" in st:
		return st.stage_id
	return 1


func build(p_stage: int, ysort: Node2D, editor_bake: bool = false) -> void:
	stage_id = p_stage
	var path := WORLD_JSON % stage_id
	if not FileAccess.file_exists(ProjectSettings.globalize_path(path)):
		push_warning("PropField: %s not found" % path)
		return
	var f := FileAccess.open(path, FileAccess.READ)
	var data: Dictionary = JSON.parse_string(f.get_as_text())

	name = "PropField"
	# adopt existing baked roots (kept from the editor) or create fresh ones
	_root_terrain = ysort.get_node_or_null("TerrainBarriers")
	_root_props = ysort.get_node_or_null("Props")
	_root_decor = ysort.get_node_or_null("Decor")
	var baked := _root_props != null
	_root_canopy = ysort.get_node_or_null("Canopy")
	if not baked:
		_root_terrain = Node2D.new(); _root_terrain.name = "TerrainBarriers"
		_root_props = Node2D.new(); _root_props.name = "Props"
		_root_decor = Node2D.new(); _root_decor.name = "Decor"
		_root_canopy = Node2D.new(); _root_canopy.name = "Canopy"
		for r in [_root_terrain, _root_props, _root_decor]:
			r.y_sort_enabled = true
			ysort.add_child(r)
		# canopy floats ABOVE everything y-sorted (z_index takes it out of sort)
		_root_canopy.z_index = 10
		ysort.add_child(_root_canopy)

	if baked:
		# stage ships with editor-baked nodes: keep the author's layout, only
		# refresh the transient stuff (lamp/fire halos are rebuilt below)
		_attach_dynamic(data, ysort)
		print("PropField s%d: adopted baked props (%d)" % [stage_id, _root_props.get_child_count()])
		return

	var n_terr := 0
	for i in data.get("terrain_polys", []).size():
		var pts: Array = data["terrain_polys"][i]
		_add_static_poly("Poly%d" % i, _to_vec2(pts), 1)
		n_terr += 1
	for i in data.get("border", []).size():
		_add_static_poly("Border%d" % i, _to_vec2(data["border"][i]), 1)

	var n_props := 0
	for i in data.get("props", []).size():
		var p: Dictionary = data["props"][i]
		var pos := Vector2(p["pos"][0], p["pos"][1])
		var tex_path := "res://assets/maps/props/" + str(p["tex"])
		if not ResourceLoader.exists(tex_path):
			continue
		var spr := Sprite2D.new()
		spr.texture = load(tex_path)
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		## Sprite TOP-LEFT at body origin — collider polys in world_s*.json are
		## authored in this convention (house rect starts at sprite origin,
		## tree base sits at pos.y + tex height area). Do NOT re-anchor.
		spr.position = Vector2.ZERO
		spr.centered = false
		# pivot placed at the sprite TOP-LEFT so the collider poly (authored in
		# world space) is converted to child-space by SUBTRACTING the body pos
		if p.get("poly", []).size() >= 3:
			var body := StaticBody2D.new()
			body.name = "P%d_%s" % [i, p["kind"]]
			body.position = pos
			var cp := CollisionPolygon2D.new()
			cp.polygon = _to_vec2_shift(p["poly"], pos)   # world -> child space
			body.add_child(cp)
			body.add_child(spr)
			_root_props.add_child(body)
			# 2-layer canopy: the upper ~62% of tall props is mirrored onto the
			# Canopy layer (z above player) so walking underneath gets covered.
			if str(p["kind"]) in CANOPY_KINDS:				_add_canopy_half(p, pos, spr.texture)
		else:
			var deco := Node2D.new()
			deco.name = "D%d_%s" % [i, p["kind"]]
			deco.position = pos
			deco.add_child(spr)
			_root_decor.add_child(deco)
		n_props += 1

	_attach_dynamic(data, ysort)
	if editor_bake:
		var er := get_tree().edited_scene_root
		for r in [_root_terrain, _root_props, _root_decor]:
			_own_deep(r, er)
	print("PropField s%d: %d terrain, %d props%s" % [stage_id, n_terr, n_props,
			" (baked)" if editor_bake else ""])


## Mirror the upper part of a prop sprite onto the Canopy layer. The atlas
## region (top 62% of the texture) is drawn at the same world position on a
## layer with z_index=10 so it covers the player. Trunk/lower part stays on
## the y-sorted Props layer.
func _add_canopy_half(p: Dictionary, pos: Vector2, tex: Texture2D) -> void:
	var size: Vector2 = tex.get_size()
	var cut := int(size.y * 0.62)
	if cut < 8:
		return
	var region := AtlasTexture.new()
	region.atlas = tex
	region.region = Rect2(0, 0, size.x, cut)
	var top := Sprite2D.new()
	top.name = "Canopy_%d_%s" % [int(pos.x), str(p["kind"])]
	top.texture = region
	top.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top.centered = false
	top.position = pos
	# slightly translucent so the player under it stays readable
	top.modulate = Color(1, 1, 1, 0.85)
	_root_canopy.add_child(top)


## fires + lamps are lightweight animated overlays; rebuilt every run.
func _attach_dynamic(data: Dictionary, ysort: Node2D) -> void:
	var dyn := ysort.get_node_or_null("DynamicFx")
	if dyn == null:
		dyn = Node2D.new()
		dyn.name = "DynamicFx"
		dyn.y_sort_enabled = true
		ysort.add_child(dyn)
	for c in dyn.get_children():
		c.queue_free()
	for i in data.get("fires", []).size():
		var fr: Dictionary = data["fires"][i]
		var glow := Node2D.new()
		glow.name = "Fire%d" % i
		glow.position = Vector2(fr["x"], fr["y"])
		glow.set_meta("phase", i * 1.7)
		var s := Sprite2D.new()
		s.name = "Glow"
		s.texture = load("res://assets/vfx/ember_glow.png")
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.scale = Vector2(0.9, 0.9)
		s.modulate = Color(1.0, 0.55, 0.25, 0.5)
		glow.add_child(s)
		for k in 3:
			var sp := Sprite2D.new()
			sp.name = "Spark%d" % k
			sp.texture = load("res://assets/vfx/ember_glow.png")
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			sp.scale = Vector2(0.16, 0.16)
			sp.modulate = Color(1.0, 0.72, 0.32, 0.65)
			sp.set_meta("speed", 26.0 + k * 11.0)
			sp.position = Vector2(randf_range(-9, 9), randf_range(-6, 4))
			glow.add_child(sp)
		_fires.append(glow)
		dyn.add_child(glow)

	for i in range(data.get("lamps", []).size()):
		var lm: Dictionary = data["lamps"][i]
		var lg := Node2D.new()
		lg.name = "Lamp%d" % i
		lg.position = Vector2(lm["x"], lm["y"])
		lg.set_meta("phase", i * 2.3)
		var ls := Sprite2D.new()
		ls.name = "Halo"
		ls.texture = load("res://assets/vfx/ember_glow.png")
		ls.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ls.scale = Vector2(1.35, 1.35)
		ls.modulate = Color(1.0, 0.78, 0.38, 0.30)
		lg.add_child(ls)
		_lamps.append(lg)
		dyn.add_child(lg)


func _own_deep(n: Node, er: Node) -> void:
	n.owner = er
	for c in n.get_children():
		_own_deep(c, er)


var _fires: Array = []
var _lamps: Array = []


func _process(delta: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for lg in _lamps:
		if not is_instance_valid(lg):
			continue
		var ph2: float = lg.get_meta("phase")
		var halo: Sprite2D = lg.get_node_or_null("Halo")
		if halo != null:
			halo.modulate.a = 0.26 + 0.09 * (0.5 + 0.5 * sin(t * 2.4 + ph2))
	for g in _fires:
		if not is_instance_valid(g):
			continue
		var ph: float = g.get_meta("phase")
		var core: Sprite2D = g.get_node_or_null("Glow")
		if core != null:
			var fl := 0.34 + 0.24 * (0.5 + 0.5 * sin(t * 5.1 + ph)) \
				* (0.6 + 0.4 * sin(t * 11.3 + ph * 2.0))
			core.modulate.a = fl
			core.scale = Vector2(0.9, 0.9) * (0.92 + 0.10 * sin(t * 3.7 + ph))
		for k in range(1, 4):
			var sp: Sprite2D = g.get_node_or_null("Spark%d" % (k - 1))
			if sp == null:
				continue
			var speed: float = sp.get_meta("speed")
			var y := fposmod(sp.position.y - speed * delta, -46.0)
			sp.position.y = y
			sp.position.x += sin(t * 2.2 + k) * 6.0 * delta
			sp.modulate.a = 0.65 * clamp(-y / 46.0, 0.0, 1.0)


func _add_static_poly(pname: String, pts: PackedVector2Array, layer: int) -> void:
	var body := StaticBody2D.new()
	body.name = pname
	body.collision_layer = layer
	body.collision_mask = 0
	var cp := CollisionPolygon2D.new()
	cp.polygon = pts
	body.add_child(cp)
	_root_terrain.add_child(body)


func _to_vec2(arr: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for pt in arr:
		out.append(Vector2(pt[0], pt[1]))
	return out


func _to_vec2_shift(arr: Array, origin: Vector2) -> PackedVector2Array:
	## world-space poly -> child-space of a body sitting at `origin`
	var out := PackedVector2Array()
	for pt in arr:
		out.append(Vector2(pt[0], pt[1]) - origin)
	return out
