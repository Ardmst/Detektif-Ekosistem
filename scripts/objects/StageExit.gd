extends Area2D

## Stage exit road marker: cross the boundary to finish the stage.

@export var next_scene_path: String = ""
@export var stage_id: int = 1

var _hint: Label
var _unlocked_prompt: Label
var _sprite: Sprite2D
var _t := 0.0
var _transitioning: bool = false

const SIGNPOST_TEX := "res://assets/props/common/stage_exit_signpost.png"
const PORTAL_FALLBACK := "res://assets/props/common/stage_exit_portal.png"


func _ready() -> void:
	add_to_group("StageExit")
	var collision: CollisionShape2D = $Collision
	if collision and collision.shape == null:
		var shape := CircleShape2D.new()
		shape.radius = 72.0
		collision.shape = shape

	_sprite = $Sprite
	if _sprite:
		var tex_path := SIGNPOST_TEX if ResourceLoader.exists(SIGNPOST_TEX) else PORTAL_FALLBACK
		if ResourceLoader.exists(tex_path):
			_sprite.texture = load(tex_path)
			_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var pixel_font := PixelTheme.get_body_font()
	var title_font := PixelTheme.get_title_font()

	var cur_st: int = stage_id
	if get_tree().current_scene and "stage_id" in get_tree().current_scene:
		cur_st = int(get_tree().current_scene.stage_id)

	var prompt_pos := Vector2(-160, -78)
	var prompt_sz := Vector2(320, 28)

	match cur_st:
		1:
			# Pas di atas tengah jembatan kayu Stage 1
			prompt_pos = Vector2(-160, -78)
			prompt_sz = Vector2(320, 28)
		2:
			# Pas di atas plang kayu Stage 2 (aman dari tepi kanan layar 2048px)
			prompt_pos = Vector2(-285, -76)
			prompt_sz = Vector2(320, 28)
		3:
			# Pas di atas plang Stage 3 tanpa kepotong border kanan layar
			prompt_pos = Vector2(-280, -78)
			prompt_sz = Vector2(320, 28)

	_hint = Label.new()
	_hint.text = "Selesaikan minimal 2 bukti dulu!"
	_hint.position = prompt_pos - Vector2(10, 0)
	_hint.size = prompt_sz + Vector2(20, 0)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint.z_as_relative = false
	_hint.z_index = 100
	if pixel_font:
		_hint.add_theme_font_override("font", pixel_font)
	_hint.add_theme_font_size_override("font_size", 15)
	_hint.add_theme_color_override("font_color", Color(1, 0.55, 0.45))
	_hint.add_theme_color_override("font_outline_color", Color.BLACK)
	_hint.add_theme_constant_override("outline_size", 4)
	_hint.visible = false
	add_child(_hint)

	_unlocked_prompt = Label.new()
	_unlocked_prompt.text = ">> JALUR TERBUKA"
	_unlocked_prompt.position = prompt_pos
	_unlocked_prompt.size = prompt_sz
	_unlocked_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_unlocked_prompt.z_as_relative = false
	_unlocked_prompt.z_index = 100
	if title_font:
		_unlocked_prompt.add_theme_font_override("font", title_font)
	elif pixel_font:
		_unlocked_prompt.add_theme_font_override("font", pixel_font)
	_unlocked_prompt.add_theme_font_size_override("font_size", 18)
	_unlocked_prompt.add_theme_color_override("font_color", Color(1.0, 0.92, 0.45))
	_unlocked_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_unlocked_prompt.add_theme_constant_override("outline_size", 4)
	_unlocked_prompt.visible = false
	add_child(_unlocked_prompt)

	body_entered.connect(_on_body_entered)
	GameManager.gate_unlocked.connect(_on_gate_unlocked)
	if GameManager.is_bridge_unlocked(cur_st):
		_unlocked_prompt.visible = true


func _process(delta: float) -> void:
	_t += delta
	if _unlocked_prompt != null and _unlocked_prompt.visible:
		var k := 0.85 + 0.15 * sin(_t * 4.0)
		_unlocked_prompt.modulate = Color(1.0, 1.0, k, 1.0)


func _on_gate_unlocked(unlocked_stage_id: int) -> void:
	var cur_st: int = stage_id
	if get_tree().current_scene and "stage_id" in get_tree().current_scene:
		cur_st = int(get_tree().current_scene.stage_id)
	if unlocked_stage_id == cur_st:
		if _unlocked_prompt:
			_unlocked_prompt.visible = true
		if _hint:
			_hint.visible = false


func _on_body_entered(body: Node2D) -> void:
	if _transitioning or not body.is_in_group("Player"):
		return

	var cur_st: int = stage_id
	if get_tree().current_scene and "stage_id" in get_tree().current_scene:
		cur_st = int(get_tree().current_scene.stage_id)

	if not GameManager.is_bridge_unlocked(cur_st):
		_show_hint_briefly()
		return

	if next_scene_path.is_empty():
		return

	GameAudio.play_sfx("portal")

	if cur_st == 3 or next_scene_path.contains("EvaluationScreen"):
		_transitioning = true
		GameManager.set_input_locked(true)
		var eval_class = load("res://scripts/ui/EvaluationScreen.gd")
		if eval_class:
			eval_class.show_evaluation_popup(get_tree().current_scene)
		return

	_transitioning = true
	get_tree().change_scene_to_file(next_scene_path)


func _show_hint_briefly() -> void:
	if _hint == null or _hint.visible:
		return
	_hint.visible = true
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_callback(func() -> void:
		if _hint:
			_hint.visible = false
	)
