extends Node2D

## WaypathTrail: Jejak kaki detektif (footsteps) dinamis di atas jalan menuju pintu keluar stage.
## - Menggunakan graf navigasi jalan dinamis (AStar2D) dari CollisionPolygon2D panggung.
## - 100% mengikuti jalan dan TIDAK PERNAH memotong rintangan (barrier/hutan/rumah).
## - Menempel di bawah kaki pemain (z_index = -2) sehingga tidak menutupi sprite detektif.
## - Jejak kaki yang sudah dilewati di belakang pemain langsung dihapus/disembunyikan.
## - Jika pemain menjauh/salah arah atau memutar lewat jalan/jembatan lain:
##   Jalur jejak baru otomatis dibuat dari kaki pemain mengarahkan ke rute jalan terdekat & benar!

const TEX_FOOT_L := "res://assets/props/common/footprint_l.png"
const TEX_FOOT_R := "res://assets/props/common/footprint_r.png"

@export var stage_id: int = 1
@export var step_distance: float = 26.0

var _footprint_data: Array = []
var _time: float = 0.0
var _recheck_timer: float = 0.0
var _is_active: bool = false
var _player_ref: Node2D = null
var _astar: AStar2D = null
var _exit_node_id: int = -1
var _exit_pos: Vector2 = Vector2.ZERO
var _last_built_player_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	z_index = -2
	visible = false

	if get_parent() and "stage_id" in get_parent():
		stage_id = int(get_parent().stage_id)
	else:
		var cur_scene = get_tree().current_scene
		if cur_scene and "stage_id" in cur_scene:
			stage_id = int(cur_scene.stage_id)

	_build_dynamic_navigation_graph()

	GameManager.gate_unlocked.connect(_on_gate_unlocked)
	if GameManager.is_bridge_unlocked(stage_id):
		_activate()


func _gather_polygons() -> Array[PackedVector2Array]:
	var polys: Array[PackedVector2Array] = []
	var parent_stage = get_parent()
	if parent_stage != null:
		var wc = parent_stage.get_node_or_null("WorldCollision")
		if wc != null:
			for child in wc.get_children():
				if child is CollisionPolygon2D and not child.disabled:
					polys.append(child.polygon)
	return polys


func _get_exit_pos() -> Vector2:
	var exits := get_tree().get_nodes_in_group("StageExit")
	if exits.size() > 0 and is_instance_valid(exits[0]):
		return (exits[0] as Node2D).global_position

	var parent = get_parent()
	if parent != null and parent.has_method("layout"):
		var l: Dictionary = parent.call("layout")
		if l.has("exit"):
			return l["exit"]

	match stage_id:
		1: return Vector2(1950, 1300)
		2: return Vector2(1945, 1210)
		3: return Vector2(1960, 380)
	return Vector2(1950, 1300)


func _build_dynamic_navigation_graph() -> void:
	_astar = AStar2D.new()
	var polys := _gather_polygons()
	var cell_size := 28.0
	var max_coord := 2048.0
	var grid_pts: Dictionary = {}
	var pt_id: int = 0

	# 1. Tambahkan titik-titik jalan yang tidak berada di dalam barrier polygon
	var y: float = cell_size * 0.5
	while y < max_coord:
		var x: float = cell_size * 0.5
		while x < max_coord:
			var pt := Vector2(x, y)
			var inside := false
			for poly in polys:
				if Geometry2D.is_point_in_polygon(pt, poly):
					inside = true
					break
			if not inside:
				_astar.add_point(pt_id, pt)
				var gx := int(floor(x / cell_size))
				var gy := int(floor(y / cell_size))
				grid_pts[Vector2i(gx, gy)] = pt_id
				pt_id += 1
			x += cell_size
		y += cell_size

	# 2. Hubungkan tetangga 8-arah dengan proteksi diagonal corner-cut
	var dirs := [
		Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
		Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)
	]
	for gpos in grid_pts:
		var curr_id: int = grid_pts[gpos]
		for d in dirs:
			var npos: Vector2i = gpos + d
			if grid_pts.has(npos):
				# Jangan potong sudut barrier diagonal
				if d.x != 0 and d.y != 0:
					if not grid_pts.has(Vector2i(gpos.x + d.x, gpos.y)) or not grid_pts.has(Vector2i(gpos.x, gpos.y + d.y)):
						continue
				var nid: int = grid_pts[npos]
				if not _astar.are_points_connected(curr_id, nid):
					_astar.connect_points(curr_id, nid)

	_exit_pos = _get_exit_pos()
	if pt_id > 0:
		_exit_node_id = _astar.get_closest_point(_exit_pos)


func _get_player_pos() -> Vector2:
	if _player_ref == null or not is_instance_valid(_player_ref):
		var p_nodes := get_tree().get_nodes_in_group("Player")
		if p_nodes.size() > 0:
			_player_ref = p_nodes[0] as Node2D
	if _player_ref != null and is_instance_valid(_player_ref):
		return _player_ref.global_position
	return Vector2.ZERO


func _activate() -> void:
	_is_active = true
	visible = true
	_build_path_from_player()


func _on_gate_unlocked(unlocked_stage_id: int) -> void:
	if unlocked_stage_id == stage_id:
		_activate()


func _simplify_path(raw: PackedVector2Array) -> Array[Vector2]:
	var res: Array[Vector2] = []
	if raw.size() <= 2:
		for p in raw:
			res.append(p)
		return res

	res.append(raw[0])
	for i in range(1, raw.size() - 1):
		var p_prev: Vector2 = res[res.size() - 1]
		var p_curr: Vector2 = raw[i]
		var p_next: Vector2 = raw[i + 1]
		var d1 := (p_curr - p_prev).normalized()
		var d2 := (p_next - p_curr).normalized()
		if d1.dot(d2) > 0.995:
			continue
		res.append(p_curr)
	res.append(raw[raw.size() - 1])
	return res


func _build_path_from_player() -> void:
	if _astar == null or _exit_node_id < 0:
		return

	var player_pos := _get_player_pos()
	if player_pos == Vector2.ZERO:
		return

	_last_built_player_pos = player_pos

	var start_id := _astar.get_closest_point(player_pos)
	var raw_path := _astar.get_point_path(start_id, _exit_node_id)
	if raw_path.size() < 1:
		return

	var waypoints := _simplify_path(raw_path)

	# Mulai tepat di depan posisi pemain jika dekat
	if waypoints.size() > 0 and player_pos.distance_to(waypoints[0]) > 8.0:
		waypoints.insert(0, player_pos)

	_spawn_footprint_sprites(waypoints)


func _spawn_footprint_sprites(waypoints: Array[Vector2]) -> void:
	for item in _footprint_data:
		var n = item.get("node")
		if n and is_instance_valid(n):
			n.queue_free()
	_footprint_data.clear()

	if waypoints.size() < 2:
		return

	if not ResourceLoader.exists(TEX_FOOT_L) or not ResourceLoader.exists(TEX_FOOT_R):
		return

	var tex_l: Texture2D = load(TEX_FOOT_L)
	var tex_r: Texture2D = load(TEX_FOOT_R)
	var step_idx: int = 0

	for seg in range(waypoints.size() - 1):
		var p_start: Vector2 = waypoints[seg]
		var p_end: Vector2 = waypoints[seg + 1]
		var dist := p_start.distance_to(p_end)
		if dist < 1.0:
			continue
		var dir := (p_end - p_start).normalized()
		var perp := Vector2(-dir.y, dir.x)
		var angle := dir.angle() + PI * 0.5 ## Rotasi mengikuti arah jalan
		var num_steps := int(floor(dist / step_distance))

		for i in num_steps:
			var is_right := (step_idx % 2 == 1)
			var side_offset: float = 3.5 if is_right else -3.5
			var pos := p_start + dir * (float(i + 0.5) * step_distance) + perp * side_offset

			var spr := Sprite2D.new()
			spr.texture = tex_r if is_right else tex_l
			spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			spr.position = pos
			spr.rotation = angle
			spr.scale = Vector2(0.85, 0.85)
			spr.modulate = Color(1.0, 0.92, 0.55, 0.70)
			spr.z_index = -2 # Di bawah kaki karakter MC
			add_child(spr)

			_footprint_data.append({
				"node": spr,
				"pos": pos,
				"dir": dir,
				"idx": step_idx,
				"passed": false
			})

			step_idx += 1


func _process(delta: float) -> void:
	if not _is_active:
		return

	_time += delta
	_recheck_timer += delta

	var player_pos := _get_player_pos()
	if player_pos == Vector2.ZERO:
		return

	var min_dist_to_unpassed: float = 99999.0
	var unpassed_count: int = 0

	for item in _footprint_data:
		var spr: Sprite2D = item["node"]
		if not is_instance_valid(spr):
			continue

		if item["passed"]:
			if spr.visible:
				spr.visible = false
			continue

		var s_pos: Vector2 = item["pos"]
		var s_dir: Vector2 = item["dir"]
		var to_player: Vector2 = player_pos - s_pos
		var dist_to_player: float = to_player.length()

		# Cek apakah pemain sudah melewati jejak kaki ini
		var forward_dot: float = to_player.dot(s_dir)
		if (forward_dot > 8.0 and dist_to_player < 50.0) or dist_to_player < 18.0:
			item["passed"] = true
			spr.visible = false # Hapus jejak kaki di belakang pemain!
			continue

		unpassed_count += 1
		if dist_to_player < min_dist_to_unpassed:
			min_dist_to_unpassed = dist_to_player

		# Animasi gelombang kilau mengalir ke arah tujuan
		var idx: int = item["idx"]
		var wave := 0.42 + 0.45 * sin(_time * 4.2 - float(idx) * 0.35)
		var alpha := clampf(wave, 0.22, 0.95)

		# Jejak di depan pemain menyala sedikit lebih terang
		if dist_to_player < 260.0:
			alpha = lerpf(alpha, 1.0, (260.0 - dist_to_player) / 260.0 * 0.45)

		spr.modulate = Color(1.0, 0.95, 0.55, clampf(alpha * 1.15, 0.35, 1.0))
		spr.visible = true

	# DETEKSI DINAMIS: Pemain menjauh, salah arah, atau memutar lewat jalan lain
	# Jika jejak di depan habis, ATAU pemain menjauh dari jejak kaki (> 65px),
	# ATAU pemain sudah bergerak cukup jauh dari titik hitung terakhir (> 75px):
	if _recheck_timer > 0.35:
		_recheck_timer = 0.0
		var needs_rebuild := false

		if unpassed_count == 0:
			# Jejak habis tapi belum sampai pintu keluar
			if player_pos.distance_to(_exit_pos) > 90.0:
				needs_rebuild = true
		elif min_dist_to_unpassed > 65.0:
			# Pemain menjauh dari jejak kaki (salah arah / balik badan)
			needs_rebuild = true
		elif player_pos.distance_to(_last_built_player_pos) > 90.0:
			# Pemain memutar atau mengambil jalan alternatif lain
			needs_rebuild = true

		if needs_rebuild:
			_build_path_from_player()
