extends Node2D

## AmbientOverlay: Pengatur Efek Visual Suasana (VFX) & Partikel Tiap Stage.
## Pengaturan ketebalan dan animasi kabut/asap dapat diubah langsung di variabel atas ini.

# ==============================================================================
# ⚙️ PENGATURAN KETEBALAN & KECEPATAN KABUT / ASAP / HUJAN (BISA DIATUR SENDIRI)
# ==============================================================================

## 1. KETEBALAN WARNA TINT LAYAR (HAZE OVERLAY)
## Skala 0-10:
## Stage 1: 2 - 3 (0.20 - 0.28) -> Kabut asap tipis terlihat jelas
## Stage 2: 3 - 5 (0.30 - 0.45) -> Asap kebakaran gambut pekat sedang
## Stage 3: 3 - 4 (0.30 - 0.38) di area kiri gosong, bertransisi hilang di desa
@export_range(0.0, 1.0, 0.01) var haze_opacity_stage1: float = 0.24  # Skala 2-3 (jelas terlihat)
@export_range(0.0, 1.0, 0.01) var haze_opacity_stage2: float = 0.22  # Kabut asap gambut proporsional (jalan & jejak tetap jelas terlihat)
@export_range(0.0, 1.0, 0.01) var haze_opacity_stage3: float = 0.34  # Skala 3-4 di area barat gosong

## 2. KETEBALAN / TRANSPARANSI PARTIKEL GUMPALAN KABUT & ASAP (0.0 s/d 1.0)
@export_range(0.0, 1.0, 0.01) var fog_cloud_opacity: float = 0.28   # Awan kabut besar melayang
@export_range(0.0, 1.0, 0.01) var smoke_puff_opacity: float = 0.32  # Gumpalan asap bergerak
@export_range(0.0, 1.0, 0.01) var ember_opacity: float = 0.60       # Percikan bara api menyala

## 3. JUMLAH PARTIKEL PER STAGE
@export var stage1_fog_count: int = 7
@export var stage1_smoke_count: int = 34
@export var stage1_ember_count: int = 24

@export var stage2_fog_count: int = 12
@export var stage2_smoke_count: int = 56
@export var stage2_ember_count: int = 42

@export var stage3_west_fog_count: int = 8
@export var stage3_west_smoke_count: int = 38
@export var stage3_west_ember_count: int = 25

## 4. KECEPATAN GERAK / ANIMASI KABUT & ASAP (Pixel per detik)
@export var fog_drift_speed: float = 26.0                     # Kecepatan arak-arakan awan kabut
@export var smoke_speed: Vector2 = Vector2(-38.0, -14.0)      # Hembusan asap (X negatif = ke kiri)
@export var ember_speed: Vector2 = Vector2(-28.0, -22.0)      # Bara api melayang ke atas-kiri

## 5. PENGATURAN HUJAN (STAGE 3)
@export var rain_drop_count: int = 320                        # Banyaknya tetesan air hujan di semua area
@export_range(0.0, 1.0, 0.01) var rain_opacity: float = 0.45 # Ketebalan visual air hujan
@export var rain_fall_speed: Vector2 = Vector2(130.0, 1150.0) # Kecepatan jatuh air hujan

# ==============================================================================

const EMBER_TEX := "res://assets/vfx/ember_glow.png"
const POLLEN_TEX := "res://assets/vfx/pollen_glow.png"
const DROP_TEX := "res://assets/vfx/raindrop.png"
const SMOKE_TEX := "res://assets/vfx/smoke_puff.png"
const FOG_TEX := "res://assets/vfx/fog_cloud.png"
const FIRE_SHEET_TEX := "res://assets/vfx/fire_flicker_sheet.png"

const SPREAD := Vector2(1100.0, 650.0)

var _stage := 1
var _camera: Camera2D

var _motes: Array = []
var _smoke: Array = []
var _fog_clouds: Array = []
var _drops: Array = []
var _flame_sprites: Array = []
var _fire_glows: Array = []
var _water_shimmers: Array = []
var _fire_frames: Array[AtlasTexture] = []

var _haze_layer: CanvasLayer = null
var _haze_rect: ColorRect = null


func setup(arg: Variant) -> void:
	var prev_stage := _stage
	if arg is int:
		_stage = arg
	elif str(arg) == "2" or str(arg) == "fire":
		_stage = 2
	elif str(arg) == "3" or str(arg) == "rain":
		_stage = 3
	else:
		_stage = 1
	if is_inside_tree() and (prev_stage != _stage or _fog_clouds.is_empty()):
		_clear_vfx()
		_seed()


func _clear_vfx() -> void:
	for c in _fog_clouds:
		if is_instance_valid(c): c.queue_free()
	_fog_clouds.clear()
	for s in _smoke:
		if is_instance_valid(s): s.queue_free()
	_smoke.clear()
	for m in _motes:
		if is_instance_valid(m): m.queue_free()
	_motes.clear()
	for d in _drops:
		if is_instance_valid(d): d.queue_free()
	_drops.clear()
	for f in _flame_sprites:
		if is_instance_valid(f): f.queue_free()
	_flame_sprites.clear()
	for g in _fire_glows:
		if is_instance_valid(g): g.queue_free()
	_fire_glows.clear()
	for w in _water_shimmers:
		if is_instance_valid(w): w.queue_free()
	_water_shimmers.clear()
	if _haze_layer != null and is_instance_valid(_haze_layer):
		_haze_layer.queue_free()
		_haze_layer = null
		_haze_rect = null


func _ready() -> void:
	z_index = 25
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_seed()


func _seed() -> void:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var origin := _cam_pos()

	match _stage:
		1:
			_seed_stage1(rng, origin)
		2:
			_seed_stage2(rng, origin)
		3:
			_seed_stage3(rng, origin)


## -----------------------------------------------------------------------------
## STAGE 1: Hutan Hijau & Desa Awal (Kabut asap tipis 2-3 dari timur)
## -----------------------------------------------------------------------------
func _seed_stage1(rng: RandomNumberGenerator, _origin: Vector2) -> void:
	_create_haze_overlay(Color(0.40, 0.32, 0.24, haze_opacity_stage1))

	# Awan kabut atmosferik
	_seed_fog_clouds(rng, stage1_fog_count, Color(0.48, 0.44, 0.40), fog_cloud_opacity, Vector2(18.0, 32.0), 2.6, 4.2)

	# Gumpalan asap berhembus dari timur
	_seed_smoke_puffs(rng, stage1_smoke_count, Color(0.42, 0.38, 0.35), smoke_puff_opacity, smoke_speed, 2.2, 3.5)

	# Percikan bara melayang dari timur
	_seed_embers(rng, stage1_ember_count, Color(1.0, 0.60, 0.20), ember_opacity, ember_speed)

	# Kilauan riak air desa
	_seed_water_shimmers(rng, 1)


## -----------------------------------------------------------------------------
## STAGE 2: Hutan Gambut Terbakar (Asap pekat 3-5, api HANYA di hutan terbakar)
## -----------------------------------------------------------------------------
func _seed_stage2(rng: RandomNumberGenerator, _origin: Vector2) -> void:
	# Layar asap gambut hangat skala 3-5
	_create_haze_overlay(Color(0.44, 0.33, 0.22, haze_opacity_stage2))
	GameAudio.set_loop_volume("fire_loop", -12.0)

	# Awan kabut asap tebal bergulung
	_seed_fog_clouds(rng, stage2_fog_count, Color(0.46, 0.40, 0.34), fog_cloud_opacity * 1.15, Vector2(22.0, 42.0), 3.2, 4.8)

	# Gumpalan asap tebal dari lahan gambut
	_seed_smoke_puffs(rng, stage2_smoke_count, Color(0.38, 0.33, 0.29), smoke_puff_opacity * 1.18, smoke_speed, 2.6, 4.4)

	# Percikan bara api dari tanah gambut
	_seed_embers(rng, stage2_ember_count, Color(1.0, 0.58, 0.16), ember_opacity, ember_speed)

	# Titik api menjalar KHUSUS di area hutan gambut terbakar (TIDAK MASUK DESA)
	_seed_spreading_fires(rng, 2)


## -----------------------------------------------------------------------------
## STAGE 3: Pemulihan Hutan (Kabut 3-4 di barat, transisi hilang di desa, hujan di semua area)
## -----------------------------------------------------------------------------
func _seed_stage3(rng: RandomNumberGenerator, origin: Vector2) -> void:
	# Base overlay (akan dimodulasi secara halus di _process mengikuti posisi kamera/pemain)
	_create_haze_overlay(Color(0.40, 0.32, 0.22, haze_opacity_stage3))
	GameAudio.set_loop_volume("amb_rain", -12.0)

	# 1. Kabut asap dan gumpalan asap di area hutan gosong barat (X < 900)
	_seed_fog_clouds(rng, stage3_west_fog_count, Color(0.44, 0.38, 0.32), fog_cloud_opacity * 1.1, Vector2(18.0, 36.0), 2.8, 4.4, Vector2(50.0, 850.0))
	_seed_smoke_puffs(rng, stage3_west_smoke_count, Color(0.40, 0.34, 0.30), smoke_puff_opacity * 1.12, smoke_speed, 2.4, 4.0, Vector2(50.0, 900.0))

	# 2. Bara api di tanah arang barat
	_seed_embers(rng, stage3_west_ember_count, Color(1.0, 0.58, 0.16), ember_opacity * 0.9, ember_speed, EMBER_TEX, Vector2(50.0, 800.0))

	# 3. Titik api di ujung kiri area hutan gosong
	_seed_spreading_fires(rng, 3)

	# 4. Hujan turun di SEMUA DAERAH (bergerak mulus mengikuti kamera)
	_seed_rain(rng, origin)

	# 5. Butiran embun pemulihan sejuk di area desa/timur
	_seed_embers(rng, 25, Color(0.70, 0.92, 1.0), 0.35, Vector2(-15.0, -18.0), POLLEN_TEX, Vector2(1000.0, 2050.0))

	# 6. Kilauan riak air sungai
	_seed_water_shimmers(rng, 3)


## -----------------------------------------------------------------------------
## Helper Builders
## -----------------------------------------------------------------------------

func _create_haze_overlay(color: Color) -> void:
	if _haze_layer != null and is_instance_valid(_haze_layer):
		_haze_layer.queue_free()
	_haze_layer = CanvasLayer.new()
	_haze_layer.layer = 2
	_haze_rect = ColorRect.new()
	_haze_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_haze_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_haze_rect.color = color
	_haze_layer.add_child(_haze_rect)
	add_child(_haze_layer)


func _seed_fog_clouds(
	rng: RandomNumberGenerator,
	count: int,
	base_color: Color,
	alpha_target: float,
	speed_range: Vector2,
	scale_min: float,
	scale_max: float,
	x_range: Vector2 = Vector2(50.0, 2000.0)
) -> void:
	if not ResourceLoader.exists(FOG_TEX):
		return
	var tex: Texture2D = load(FOG_TEX)
	for i in count:
		var c := Sprite2D.new()
		c.texture = tex
		c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var alpha: float = alpha_target * rng.randf_range(0.85, 1.15)
		c.modulate = Color(base_color.r, base_color.g, base_color.b, alpha)
		var sc: float = rng.randf_range(scale_min, scale_max)
		c.scale = Vector2(sc, sc)
		c.position = Vector2(rng.randf_range(x_range.x, x_range.y), rng.randf_range(50.0, 2000.0))
		var spd: float = rng.randf_range(speed_range.x, speed_range.y)
		c.set_meta("speed", spd)
		c.set_meta("base_a", alpha)
		c.set_meta("base_scale", Vector2(sc, sc))
		c.set_meta("phase", rng.randf_range(0.0, TAU))
		c.z_index = 24
		add_child(c)
		_fog_clouds.append(c)


func _seed_smoke_puffs(
	rng: RandomNumberGenerator,
	count: int,
	base_color: Color,
	alpha_target: float,
	vel_base: Vector2,
	sc_min: float,
	sc_max: float,
	x_range: Vector2 = Vector2(50.0, 2050.0)
) -> void:
	if not ResourceLoader.exists(SMOKE_TEX):
		return
	var stex: Texture2D = load(SMOKE_TEX)
	for i in count:
		var s := Sprite2D.new()
		s.texture = stex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var a: float = alpha_target * rng.randf_range(0.8, 1.2)
		s.modulate = Color(base_color.r, base_color.g, base_color.b, a)
		var sc: float = rng.randf_range(sc_min, sc_max)
		s.scale = Vector2(sc, sc)
		s.position = Vector2(rng.randf_range(x_range.x, x_range.y), rng.randf_range(50.0, 2050.0))
		s.set_meta("vel", Vector2(
			vel_base.x * rng.randf_range(0.8, 1.25),
			vel_base.y * rng.randf_range(0.7, 1.3)
		))
		s.set_meta("spin", rng.randf_range(-6.0, 6.0))
		s.set_meta("base_a", a)
		s.set_meta("base_scale", Vector2(sc, sc))
		s.set_meta("phase", rng.randf_range(0.0, TAU))
		s.z_index = 25
		add_child(s)
		_smoke.append(s)


func _seed_embers(
	rng: RandomNumberGenerator,
	count: int,
	tint: Color,
	alpha_target: float,
	vel_base: Vector2,
	tex_path: String = EMBER_TEX,
	x_range: Vector2 = Vector2(50.0, 2050.0)
) -> void:
	if not ResourceLoader.exists(tex_path):
		return
	var etex: Texture2D = load(tex_path)
	for i in count:
		var s := Sprite2D.new()
		s.texture = etex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var a: float = alpha_target * rng.randf_range(0.8, 1.2)
		s.modulate = Color(tint.r, tint.g, tint.b, a)
		var sc: float = rng.randf_range(0.14, 0.30)
		s.scale = Vector2(sc, sc)
		s.position = Vector2(rng.randf_range(x_range.x, x_range.y), rng.randf_range(50.0, 2050.0))
		s.set_meta("vel", Vector2(
			vel_base.x * rng.randf_range(0.7, 1.3),
			vel_base.y * rng.randf_range(0.7, 1.3)
		))
		s.set_meta("phase", rng.randf_range(0.0, TAU))
		s.set_meta("base_a", a)
		s.z_index = 26
		add_child(s)
		_motes.append(s)


## Titik api menyala & bara api (Stage 2: HANYA di hutan gambut terbakar; Stage 3: di area gosong barat)
func _seed_spreading_fires(rng: RandomNumberGenerator, stage_num: int) -> void:
	if not ResourceLoader.exists(FIRE_SHEET_TEX):
		return
	var base_tex: Texture2D = load(FIRE_SHEET_TEX)
	if _fire_frames.is_empty():
		for f in 4:
			var at := AtlasTexture.new()
			at.atlas = base_tex
			at.region = Rect2(f * 64, 0, 64, 64)
			_fire_frames.append(at)

	var fire_coords: Array[Vector2] = []
	if stage_num == 2:
		# Titik api HANYA di area hutan terbakar (selatan jalan & bukaan gambut barat)
		# Bebas total dari pemukiman, pekarangan, dan jalan batu desa!
		fire_coords = [
			Vector2(260, 1420), Vector2(340, 1580), Vector2(440, 1500), Vector2(520, 1680),
			Vector2(660, 1540), Vector2(760, 1660), Vector2(860, 1520), Vector2(960, 1700),
			Vector2(1100, 1580), Vector2(1220, 1500), Vector2(1340, 1680), Vector2(1460, 1600),
			Vector2(1600, 1520), Vector2(1720, 1660), Vector2(1820, 1580), Vector2(1540, 1780),
			Vector2(220, 1360), Vector2(300, 640), Vector2(380, 700)
		]
	elif stage_num == 3:
		# Titik api di ujung kiri area hutan gambut gosong barat (sebelum sungai)
		fire_coords = [
			Vector2(160, 520), Vector2(240, 640), Vector2(200, 860), Vector2(300, 940),
			Vector2(170, 1160), Vector2(260, 1300), Vector2(340, 1420), Vector2(460, 1500),
			Vector2(420, 1200), Vector2(500, 960)
		]

	for i in fire_coords.size():
		var pt: Vector2 = fire_coords[i] + Vector2(rng.randf_range(-10.0, 10.0), rng.randf_range(-6.0, 6.0))
		var spr := Sprite2D.new()
		spr.name = "Fire_%d_%d" % [stage_num, i]
		spr.texture = _fire_frames[i % 4]
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var base_s := rng.randf_range(0.95, 1.30)
		spr.scale = Vector2(base_s, base_s)
		spr.position = pt
		spr.z_index = 8
		spr.set_meta("frame_i", rng.randi() % 4)
		spr.set_meta("timer", rng.randf_range(0.0, 0.10))
		spr.set_meta("phase", rng.randf_range(0.0, TAU))
		spr.set_meta("base_scale", Vector2(base_s, base_s))
		add_child(spr)
		_flame_sprites.append(spr)

		var glow := Sprite2D.new()
		glow.name = "FireGlow_%d_%d" % [stage_num, i]
		glow.texture = load(EMBER_TEX)
		glow.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var glow_s := base_s * rng.randf_range(1.6, 2.3)
		glow.scale = Vector2(glow_s, glow_s * 0.75)
		glow.modulate = Color(1.0, 0.52, 0.12, rng.randf_range(0.38, 0.55))
		glow.position = pt + Vector2(0, 8)
		glow.z_index = 7
		glow.set_meta("phase", rng.randf_range(0.0, TAU))
		add_child(glow)
		_fire_glows.append(glow)


func _seed_water_shimmers(rng: RandomNumberGenerator, stage_num: int) -> void:
	if not ResourceLoader.exists(POLLEN_TEX):
		return
	var wtex: Texture2D = load(POLLEN_TEX)
	var coords: Array[Vector2] = []
	if stage_num == 3:
		for i in 30:
			coords.append(Vector2(rng.randf_range(720.0, 1060.0), rng.randf_range(100.0, 1950.0)))
	elif stage_num == 1:
		for i in 15:
			coords.append(Vector2(rng.randf_range(320.0, 580.0), rng.randf_range(1150.0, 1480.0)))

	for pt in coords:
		var s := Sprite2D.new()
		s.texture = wtex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		s.modulate = Color(0.65, 0.88, 1.0, 0.40)
		var sc := rng.randf_range(0.12, 0.25)
		s.scale = Vector2(sc * 1.8, sc * 0.7)
		s.position = pt
		s.z_index = 4
		s.set_meta("phase", rng.randf_range(0.0, TAU))
		s.set_meta("base_pos", pt)
		add_child(s)
		_water_shimmers.append(s)


## Stage 3 Hujan: Dibuat menyelimuti seluruh layar relatif terhadap kamera sehingga selalu turun di semua daerah
func _seed_rain(rng: RandomNumberGenerator, origin: Vector2) -> void:
	if not ResourceLoader.exists(DROP_TEX):
		return
	var dtex: Texture2D = load(DROP_TEX)
	for i in rain_drop_count:
		var s := Sprite2D.new()
		s.texture = dtex
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var base_a: float = rng.randf_range(rain_opacity * 0.75, rain_opacity * 1.25)
		s.modulate = Color(0.70, 0.85, 1.0, base_a)
		var sc: float = rng.randf_range(0.85, 1.4)
		s.scale = Vector2(sc, sc * rng.randf_range(3.2, 4.8))
		s.rotation_degrees = -6.0
		s.position = origin + Vector2(
			rng.randf_range(-SPREAD.x, SPREAD.x),
			rng.randf_range(-SPREAD.y, SPREAD.y)
		)
		s.set_meta("vel", Vector2(
			rain_fall_speed.x * rng.randf_range(0.85, 1.15),
			rain_fall_speed.y * rng.randf_range(0.85, 1.20)
		))
		s.set_meta("base_a", base_a)
		s.z_index = 27
		add_child(s)
		_drops.append(s)


func _cam_pos() -> Vector2:
	if _camera == null or not is_instance_valid(_camera):
		var players := get_tree().get_nodes_in_group("Player")
		if players.size() > 0:
			_camera = players[0].get_node_or_null("FollowCamera")
	if _camera != null and is_instance_valid(_camera):
		return _camera.get_screen_center_position()
	return Vector2(1024, 1024)


func _player_pos() -> Vector2:
	var players := get_tree().get_nodes_in_group("Player")
	if players.size() > 0 and is_instance_valid(players[0]):
		return (players[0] as Node2D).global_position
	return _cam_pos()


func _exit_tree() -> void:
	if is_instance_valid(GameAudio):
		if _stage == 2:
			GameAudio.set_loop_volume("fire_loop", -60.0)
		elif _stage == 3:
			GameAudio.set_loop_volume("amb_rain", -60.0)


func _process(delta: float) -> void:
	var center := _cam_pos()
	var t_sec := Time.get_ticks_msec() * 0.001

	# 1. Gerak & Animasi Awan Kabut (Fog Clouds)
	for c in _fog_clouds:
		if not is_instance_valid(c):
			continue
		var spd: float = c.get_meta("speed", fog_drift_speed)
		c.position.x -= spd * delta
		c.position.y += sin(t_sec * 0.5 + c.position.x * 0.01) * 3.0 * delta
		var ph_c: float = c.get_meta("phase", 0.0) + t_sec * 0.7
		var bc: Vector2 = c.get_meta("base_scale", Vector2(1.0, 1.0))
		c.scale = bc * (1.0 + 0.06 * sin(ph_c))
		var base_fa: float = c.get_meta("base_a", fog_cloud_opacity)

		if _stage == 3:
			# Transisi kabut di Stage 3: tebal di barat (gosong), menghilang saat masuk desa (X > 1100)
			var smoke_mask: float = clampf((1100.0 - c.position.x) / 450.0, 0.0, 1.0)
			c.modulate.a = base_fa * smoke_mask
			if c.position.x < -200.0:
				c.position.x = randf_range(500.0, 850.0)
				c.position.y = randf_range(50.0, 1950.0)
		else:
			if c.position.x < -300.0:
				c.position.x = 2300.0
				c.position.y = randf_range(50.0, 2000.0)

	# 2. Gerak & Animasi Gumpalan Asap (Smoke Puffs)
	for s in _smoke:
		if not is_instance_valid(s):
			continue
		var vel: Vector2 = s.get_meta("vel", smoke_speed)
		s.position += vel * delta
		s.rotation_degrees += s.get_meta("spin", 0.0) * delta
		var ph_s: float = s.get_meta("phase", 0.0) + t_sec * 1.5
		var bs_s: Vector2 = s.get_meta("base_scale", Vector2(1.0, 1.0))
		s.scale = bs_s * (1.0 + 0.08 * sin(ph_s))
		s.position.y += sin(ph_s * 1.2) * 3.5 * delta
		var base_sa: float = s.get_meta("base_a", smoke_puff_opacity)

		if _stage == 3:
			# Transisi asap gumpalan Stage 3: memudar mulus dari barat ke desa timur
			var smoke_mask: float = clampf((1050.0 - s.position.x) / 450.0, 0.0, 1.0)
			s.modulate.a = base_sa * smoke_mask
			if s.position.x < -150.0:
				s.position.x = randf_range(450.0, 850.0)
				s.position.y = randf_range(50.0, 2000.0)
		else:
			if s.position.x < -200.0:
				s.position.x = 2250.0
				s.position.y = randf_range(50.0, 2050.0)
		if s.position.y < -200.0:
			s.position.y = 2250.0

	# 3. Gerak Percikan Bara / Partikel Melayang
	for m in _motes:
		if not is_instance_valid(m):
			continue
		var vel_m: Vector2 = m.get_meta("vel", ember_speed)
		m.position += vel_m * delta
		var ph: float = m.get_meta("phase", 0.0)
		var base_a: float = m.get_meta("base_a", ember_opacity)
		var pulse: float = 0.75 + 0.25 * sin(ph + t_sec * 3.0)
		m.modulate.a = base_a * pulse
		if m.position.x < -100.0:
			m.position.x = 2200.0
			m.position.y = randf_range(50.0, 2050.0)
		if m.position.y < -100.0:
			m.position.y = 2200.0

	# 4. Animasi Kobaran Api & Cahaya Glow (Stage 2 & 3)
	for spr in _flame_sprites:
		if not is_instance_valid(spr):
			continue
		var tm: float = spr.get_meta("timer") + delta
		if tm >= 0.09:
			tm = 0.0
			var fi: int = (spr.get_meta("frame_i") + 1) % _fire_frames.size()
			spr.set_meta("frame_i", fi)
			spr.texture = _fire_frames[fi]
		spr.set_meta("timer", tm)
		var ph_f: float = spr.get_meta("phase", 0.0) + t_sec * 5.0
		var bs_f: Vector2 = spr.get_meta("base_scale", Vector2(1.1, 1.1))
		spr.scale = bs_f * (1.0 + 0.08 * sin(ph_f))

	for glow in _fire_glows:
		if not is_instance_valid(glow):
			continue
		var ph_g: float = glow.get_meta("phase", 0.0) + t_sec * 4.0
		glow.modulate.a = 0.38 + 0.16 * sin(ph_g)

	# 5. Animasi Riak Air
	for w in _water_shimmers:
		if not is_instance_valid(w):
			continue
		var ph_w: float = w.get_meta("phase", 0.0) + t_sec * 2.5
		var bp: Vector2 = w.get_meta("base_pos")
		w.position.x = bp.x + sin(ph_w * 0.7) * 4.0
		w.position.y = bp.y + cos(ph_w) * 2.5
		w.modulate.a = clampf(0.12 + 0.32 * sin(ph_w), 0.0, 0.55)

	# 6. Transisi Tint Layar Stage 3 (Kabut 3-4 di barat -> hilang di desa timur)
	if _stage == 3 and _haze_rect != null:
		var p_pos := _player_pos()
		var west_factor: float = clampf((1150.0 - p_pos.x) / 550.0, 0.0, 1.0)
		var west_smoke := Color(0.40, 0.32, 0.22, haze_opacity_stage3)
		var east_clear := Color(0.12, 0.20, 0.30, 0.04)
		_haze_rect.color = west_smoke.lerp(east_clear, 1.0 - west_factor)

	# 7. Animasi Jatuh Air Hujan (Stage 3) - Bergerak mulus dan wrap di seluruh area
	if not _drops.is_empty():
		for s in _drops:
			var dp: Vector2 = s.position + (s.get_meta("vel") as Vector2) * delta
			var diff := dp - center
			if diff.y > SPREAD.y:
				dp.y -= SPREAD.y * 2.0
				dp.x = center.x + randf_range(-SPREAD.x, SPREAD.x)
			elif diff.y < -SPREAD.y:
				dp.y += SPREAD.y * 2.0

			if diff.x > SPREAD.x:
				dp.x -= SPREAD.x * 2.0
			elif diff.x < -SPREAD.x:
				dp.x += SPREAD.x * 2.0

			s.position = dp
