extends CharacterBody2D

const SPEED: float = 140.0
const IDLE_FRAME_TIME: float = 0.3
const WALK_FRAME_TIME: float = 0.19
const FRAME_SIZE: int = 32
const FRAME_HEIGHT: int = 33

const TEXTURE_BASE: String = "res://assets/characters/main character/"

const DIRECTIONS: Array = [
	"front", "front_right", "right", "back_right",
	"back", "back_left", "left", "front_left"
]

const IDLE_LOAD_MAP: Dictionary = {
	"front": "Front",
	"back": "Back",
	"right": "Right",
	"left": "Right",
	"front_right": "FrontRight",
	"front_left": "FrontRight",
	"back_right": "BackRight",
	"back_left": "BackRight",
}

const WALK_LOAD_MAP: Dictionary = {
	"front": "Front",
	"back": "Back",
	"right": "Right",
	"left": "Left",
	"front_right": "FrontRight",
	"front_left": "FrontLeft",
	"back_right": "BackRight",
	"back_left": "BackLeft",
}

const IDLE_FLIP: Dictionary = {
	"front": false,
	"back": false,
	"right": false,
	"left": true,
	"front_right": false,
	"front_left": true,
	"back_right": false,
	"back_left": true,
}

const WALK_FLIP: Dictionary = {
	"front": false,
	"back": false,
	"right": false,
	"left": false,
	"front_right": false,
	"front_left": false,
	"back_right": false,
	"back_left": false,
}

const IDLE_FRAME_COUNT: int = 9
const WALK_FRAME_COUNT: int = 4

var idle_textures: Dictionary = {}
var walk_textures: Dictionary = {}
var current_direction: String = "front"
var current_frame: int = 0
var anim_timer: float = 0.0
var is_moving: bool = false
var textures_loaded: bool = false

@onready var sprite: Sprite2D = $PlayerSprite
@onready var placeholder: ColorRect = $Placeholder
@onready var shadow: Sprite2D = $PlayerShadow


func _create_shadow() -> void:
	var custom_tex = load("res://assets/characters/main character/player_shadow.png")
	if custom_tex != null:
		shadow.texture = custom_tex
		return
	var w: int = 32
	var h: int = 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var center_x: float = w / 2.0
	var center_y: float = h / 2.0
	var rx: float = w / 2.0 - 1
	var ry: float = h / 2.0 - 1
	for y in h:
		for x in w:
			var dx: float = (x - center_x) / rx
			var dy: float = (y - center_y) / ry
			if dx * dx + dy * dy <= 1.0:
				var dist: float = sqrt(dx * dx + dy * dy)
				img.set_pixel(x, y, Color(0.05, 0.05, 0.15, 0.65 * (1.0 - dist)))
	var tex := ImageTexture.create_from_image(img)
	shadow.texture = tex


func _ready() -> void:
	add_to_group("Player")
	_create_shadow()
	_load_textures()
	if textures_loaded:
		placeholder.hide()
		_apply_frame(idle_textures[current_direction], 0, IDLE_FLIP[current_direction])


func _load_textures() -> void:
	var loaded_idle: Dictionary = {}
	var loaded_walk: Dictionary = {}
	for dir in DIRECTIONS:
		var idle_suffix: String = IDLE_LOAD_MAP[dir]
		var walk_suffix: String = WALK_LOAD_MAP[dir]
		if not loaded_idle.has(idle_suffix):
			var itex = load(TEXTURE_BASE + "MainC_Idle_%s.PNG" % idle_suffix)
			if itex != null:
				loaded_idle[idle_suffix] = itex
		if loaded_idle.has(idle_suffix):
			idle_textures[dir] = loaded_idle[idle_suffix]
		if not loaded_walk.has(walk_suffix):
			var wtex = load(TEXTURE_BASE + "MainC_Walk_%s.PNG" % walk_suffix)
			if wtex != null:
				loaded_walk[walk_suffix] = wtex
		if loaded_walk.has(walk_suffix):
			walk_textures[dir] = loaded_walk[walk_suffix]
	textures_loaded = idle_textures.size() == 8 and walk_textures.size() == 8


func _get_direction_from_input(input: Vector2) -> String:
	if input == Vector2.ZERO:
		return current_direction

	var angle: float = input.angle()
	var angle_deg: float = rad_to_deg(angle)
	if angle_deg < 0.0:
		angle_deg += 360.0

	if angle_deg < 22.5 or angle_deg >= 337.5:
		return "right"
	elif angle_deg < 67.5:
		return "front_right"
	elif angle_deg < 112.5:
		return "front"
	elif angle_deg < 157.5:
		return "front_left"
	elif angle_deg < 202.5:
		return "left"
	elif angle_deg < 247.5:
		return "back_left"
	elif angle_deg < 292.5:
		return "back"
	else:
		return "back_right"


func _apply_frame(texture: Texture2D, frame_index: int, flip: bool) -> void:
	if texture == null or sprite == null:
		return
	var atlas := AtlasTexture.new()
	atlas.atlas = texture
	atlas.region = Rect2(frame_index * FRAME_SIZE, 0, FRAME_SIZE, FRAME_HEIGHT)
	sprite.texture = atlas
	sprite.flip_h = flip


func _physics_process(delta: float) -> void:
	var input_direction := Vector2.ZERO
	if not GameManager.is_input_locked():
		input_direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")

	if input_direction == Vector2.ZERO:
		_handle_idle(delta)
		velocity = Vector2.ZERO
	else:
		_handle_walk(input_direction, delta)

	move_and_slide()
	_update_dusts(delta)


func _handle_idle(delta: float) -> void:
	if is_moving:
		is_moving = false
		current_frame = 0
		anim_timer = 0.0

	if not textures_loaded:
		return

	anim_timer += delta
	if anim_timer >= IDLE_FRAME_TIME:
		anim_timer -= IDLE_FRAME_TIME
		current_frame = (current_frame + 1) % IDLE_FRAME_COUNT

	_apply_frame(idle_textures[current_direction], current_frame, IDLE_FLIP[current_direction])


var _dusts: Array = []


func _handle_walk(input_direction: Vector2, delta: float) -> void:
	is_moving = true
	current_direction = _get_direction_from_input(input_direction)
	velocity = input_direction * SPEED

	if not textures_loaded:
		return

	anim_timer += delta
	if anim_timer >= WALK_FRAME_TIME:
		anim_timer -= WALK_FRAME_TIME
		current_frame = (current_frame + 1) % WALK_FRAME_COUNT
		if current_frame % 2 == 0:
			var st := get_tree().current_scene
			var surf := ""
			if st != null and st.has_method("surface_at"):
				surf = str(st.call("surface_at", global_position))
			GameAudio.footstep(surf)
			_spawn_dust(surf)

	_apply_frame(walk_textures[current_direction], current_frame, WALK_FLIP[current_direction])


## Tiny dust puff on each footstep; colour follows the ground surface.
func _spawn_dust(surf: String) -> void:
	var puff := Sprite2D.new()
	if ResourceLoader.exists("res://assets/vfx/pollen_glow.png"):
		puff.texture = load("res://assets/vfx/pollen_glow.png")
	puff.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	puff.position = Vector2(0, 10)
	puff.scale = Vector2(0.12, 0.12)
	puff.z_index = -1
	match surf:
		"stone":
			puff.modulate = Color(0.82, 0.80, 0.76, 0.5)
		"dirt":
			puff.modulate = Color(0.72, 0.60, 0.45, 0.55)
		_:
			puff.modulate = Color(0.62, 0.66, 0.42, 0.45)
	add_child(puff)
	_dusts.append({"node": puff, "life": 0.0})


## Fade + rise + shrink the dust puffs; free when dead.
func _update_dusts(delta: float) -> void:
	for i in range(_dusts.size() - 1, -1, -1):
		var d: Dictionary = _dusts[i]
		var n: Sprite2D = d["node"]
		d["life"] += delta
		var t: float = d["life"] / 0.45
		if t >= 1.0 or not is_instance_valid(n):
			if is_instance_valid(n):
				n.queue_free()
			_dusts.remove_at(i)
			continue
		n.position.y -= 12.0 * delta
		n.scale = Vector2(0.12, 0.12) * (1.0 + t * 1.2)
		n.modulate.a *= 1.0 - delta * 2.4

