extends Node2D

## NPC NPD (Easter Egg Character near Stage 3 Exit)
## Sized to match Detective MC and other NPCs.
## When approached by the player, dances the iconic 8-frame joget loop,
## triggers "Oke Gas Oke Gas" audio, and displays lyrics.
## Can also be spoken to with [E] for custom dialogue.

const NPD_SHEET := "res://assets/characters/npc_npd_sheet.png"
const SOUND_OKE_GAS := "res://assets/audio/okegas.wav"
const FONT_TITLE := "res://assets/ui/fonts/Jersey10-Regular.ttf"
const FONT_BODY := "res://assets/ui/fonts/Jersey20-Regular.ttf"

@export var proximity_radius: float = 160.0
@export var interact_radius: float = 65.0:
	set(val):
		interact_radius = val
		_apply_shape_radius()

var _sprite: Sprite2D
var _audio: AudioStreamPlayer2D
var _name_label: Label
var _lyric_bubble: Label
var _prompt_label: Label
var _shadow: Sprite2D

var _frame_timer: float = 0.0
var _anim_speed: float = 0.11 ## ~9 FPS dance cycle
var _hop_timer: float = 0.0
var _hop_duration: float = 0.44
var _hop_count: int = 0
var _dance_flip: bool = false
const HOPS_PER_FLIP: int = 2
var _player_ref: Node2D = null
var _in_proximity: bool = false
var _in_interact: bool = false
var _time: float = 0.0
var _dialogue_active: bool = false
var _audio_cooldown: float = 0.0


func _ready() -> void:
	z_index = 0
	_sync_shapes()
	_build_visuals()
	_build_audio()
	_build_labels()


func _apply_shape_radius() -> void:
	if has_node("InteractArea/CollisionShape2D"):
		var col := get_node("InteractArea/CollisionShape2D") as CollisionShape2D
		if col and col.shape is CircleShape2D:
			(col.shape as CircleShape2D).radius = interact_radius


func _sync_shapes() -> void:
	if has_node("InteractArea/CollisionShape2D"):
		var col := get_node("InteractArea/CollisionShape2D") as CollisionShape2D
		if col and col.shape is CircleShape2D:
			interact_radius = (col.shape as CircleShape2D).radius


func _build_visuals() -> void:
	if has_node("Shadow"):
		_shadow = get_node("Shadow") as Sprite2D
	else:
		_shadow = Sprite2D.new()
		_shadow.name = "Shadow"
		_shadow.position = Vector2(0, 1)
		_shadow.scale = Vector2(0.28, 0.14)
		_shadow.modulate = Color(0.0, 0.0, 0.0, 0.38)
		if ResourceLoader.exists("res://assets/vfx/pollen_glow.png"):
			_shadow.texture = load("res://assets/vfx/pollen_glow.png")
		add_child(_shadow)

	if has_node("NpdSprite"):
		_sprite = get_node("NpdSprite") as Sprite2D
	elif has_node("Sprite"):
		_sprite = get_node("Sprite") as Sprite2D
	else:
		_sprite = Sprite2D.new()
		_sprite.name = "NpdSprite"
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		if ResourceLoader.exists(NPD_SHEET):
			_sprite.texture = load(NPD_SHEET)
			_sprite.hframes = 8
			_sprite.vframes = 1
			_sprite.frame = 0
		_sprite.position = Vector2(0, -17)
		_sprite.scale = Vector2(0.14, 0.14)
		add_child(_sprite)

	if not has_node("FootObstacle"):
		var obstacle := StaticBody2D.new()
		obstacle.name = "FootObstacle"
		var col_shape := CollisionShape2D.new()
		var circ := CircleShape2D.new()
		circ.radius = 8.0
		col_shape.shape = circ
		col_shape.position = Vector2(0, -1)
		obstacle.add_child(col_shape)
		add_child(obstacle)


func _build_audio() -> void:
	if has_node("AudioOkeGas"):
		_audio = get_node("AudioOkeGas") as AudioStreamPlayer2D
	else:
		_audio = AudioStreamPlayer2D.new()
		_audio.name = "AudioOkeGas"
		_audio.bus = &"SFX"
		_audio.max_distance = 1000.0
		_audio.attenuation = 0.5
		if ResourceLoader.exists(SOUND_OKE_GAS):
			_audio.stream = load(SOUND_OKE_GAS)
		add_child(_audio)


func _build_labels() -> void:
	var title_font: Font = load(FONT_TITLE) if ResourceLoader.exists(FONT_TITLE) else null
	var body_font: Font = load(FONT_BODY) if ResourceLoader.exists(FONT_BODY) else null

	if has_node("NameLabel"):
		_name_label = get_node("NameLabel") as Label
	else:
		_name_label = Label.new()
		_name_label.name = "NameLabel"
		_name_label.text = "NPD"
		_name_label.position = Vector2(-40, -42)
		_name_label.size = Vector2(80, 16)
		_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_name_label.z_index = 10
		if title_font:
			_name_label.add_theme_font_override("font", title_font)
		_name_label.add_theme_font_size_override("font_size", 15)
		_name_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.35))
		_name_label.add_theme_color_override("font_outline_color", Color(0.12, 0.08, 0.02))
		_name_label.add_theme_constant_override("outline_size", 3)
		add_child(_name_label)

	if has_node("LyricBubble"):
		_lyric_bubble = get_node("LyricBubble") as Label
	else:
		_lyric_bubble = Label.new()
		_lyric_bubble.name = "LyricBubble"
		_lyric_bubble.text = "~ OKE GAS OKE GAS! ~"
		_lyric_bubble.position = Vector2(-100, -60)
		_lyric_bubble.size = Vector2(200, 18)
		_lyric_bubble.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_lyric_bubble.z_index = 12
		if body_font:
			_lyric_bubble.add_theme_font_override("font", body_font)
		_lyric_bubble.add_theme_font_size_override("font_size", 16)
		_lyric_bubble.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6))
		_lyric_bubble.add_theme_color_override("font_outline_color", Color(0.04, 0.12, 0.05))
		_lyric_bubble.add_theme_constant_override("outline_size", 3)
		_lyric_bubble.visible = false
		add_child(_lyric_bubble)

	if has_node("PromptLabel"):
		_prompt_label = get_node("PromptLabel") as Label
	else:
		_prompt_label = Label.new()
		_prompt_label.name = "PromptLabel"
		_prompt_label.text = "[E] Bicara: NPD"
		_prompt_label.position = Vector2(-70, -58)
		_prompt_label.size = Vector2(140, 18)
		_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_prompt_label.z_index = 12
		if body_font:
			_prompt_label.add_theme_font_override("font", body_font)
		_prompt_label.add_theme_font_size_override("font_size", 16)
		_prompt_label.add_theme_color_override("font_color", Color(1.0, 0.94, 0.62))
		_prompt_label.add_theme_color_override("font_outline_color", Color.BLACK)
		_prompt_label.add_theme_constant_override("outline_size", 3)
		_prompt_label.visible = false
		add_child(_prompt_label)


func _process(delta: float) -> void:
	_time += delta
	if _audio_cooldown > 0.0:
		_audio_cooldown -= delta
	_sync_shapes()

	# Track Player Distance
	if _player_ref == null or not is_instance_valid(_player_ref):
		var p_nodes := get_tree().get_nodes_in_group("Player")
		if p_nodes.size() > 0:
			_player_ref = p_nodes[0] as Node2D

	var dist := 9999.0
	if _player_ref != null and is_instance_valid(_player_ref):
		dist = global_position.distance_to(_player_ref.global_position)

	# Proximity detection
	if dist <= proximity_radius:
		if not _in_proximity:
			_in_proximity = true
			_on_enter_proximity()

		# DANCE ANIMATION: Only active when player approaches!
		_frame_timer += delta
		if _frame_timer >= _anim_speed:
			_frame_timer = 0.0
			if _sprite and _sprite.hframes > 1:
				_sprite.frame = (_sprite.frame + 1) % _sprite.hframes

		_hop_timer += delta
		if _hop_timer >= _hop_duration:
			_hop_timer -= _hop_duration
			_hop_count += 1
			if _hop_count >= HOPS_PER_FLIP:
				_hop_count = 0
				_dance_flip = not _dance_flip

		# Mirror/Flip horizontal every 2 hops
		if _sprite != null:
			_sprite.flip_h = _dance_flip

		var hop_phase: float = sin((_hop_timer / _hop_duration) * PI)
		if _sprite != null:
			_sprite.position.y = -17.0 - hop_phase * 6.0
		if _shadow != null:
			_shadow.scale = Vector2(0.28, 0.14) * lerpf(1.0, 0.75, hop_phase)

		# Bobbing lyric bubble
		if _lyric_bubble and _lyric_bubble.visible:
			_lyric_bubble.position.y = -60.0 + sin(_time * 6.0) * 3.0
	else:
		if _in_proximity:
			_in_proximity = false
			_hop_count = 0
			_hop_timer = 0.0
			_dance_flip = false
			_on_exit_proximity()

		# IDLE POSE: Standing still with subtle breathing
		if _sprite != null:
			_sprite.frame = 0
			_sprite.flip_h = false
			_sprite.position.y = -17.0 + sin(_time * 2.2) * 0.8
		if _shadow != null:
			_shadow.scale = Vector2(0.28, 0.14)

	# Close Interact Range
	if dist <= interact_radius and not _dialogue_active:
		_in_interact = true
		_prompt_label.visible = true
		_lyric_bubble.visible = false
	else:
		_in_interact = false
		_prompt_label.visible = false
		if _in_proximity and not _dialogue_active:
			_lyric_bubble.visible = true


func _unhandled_input(event: InputEvent) -> void:
	if not _in_interact or _dialogue_active:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		_open_dialogue()


func _on_enter_proximity() -> void:
	if _lyric_bubble:
		_lyric_bubble.visible = true

	# Duck ambient rain so Oke Gas is crystal clear
	if is_instance_valid(GameAudio):
		GameAudio.set_loop_volume("amb_rain", -42.0)

	# Play "Oke Gas" SFX
	if _audio and _audio.stream != null and _audio_cooldown <= 0.0:
		_audio.volume_db = 0.0
		_audio.play()
		_audio_cooldown = 1.0


func _on_exit_proximity() -> void:
	if _lyric_bubble:
		_lyric_bubble.visible = false
	if _prompt_label:
		_prompt_label.visible = false

	# Restore ambient rain volume
	if is_instance_valid(GameAudio):
		GameAudio.set_loop_volume("amb_rain", -12.0)

	# Smooth fade out when player walks away
	if _audio and _audio.playing:
		var tw := create_tween()
		tw.tween_property(_audio, "volume_db", -36.0, 0.8)
		tw.tween_callback(func() -> void:
			if not _in_proximity and _audio:
				_audio.stop()
		)


func _open_dialogue() -> void:
	_dialogue_active = true
	_prompt_label.visible = false
	_lyric_bubble.visible = false

	if _audio and not _audio.playing:
		_audio.volume_db = 0.0
		_audio.play()

	var portrait_atlas: AtlasTexture = null
	if ResourceLoader.exists(NPD_SHEET):
		var full_tex: Texture2D = load(NPD_SHEET)
		portrait_atlas = AtlasTexture.new()
		portrait_atlas.atlas = full_tex
		portrait_atlas.region = Rect2(16, 40, 96, 110)

	var stage_node := get_tree().current_scene
	var ui_parent: Node = stage_node
	if stage_node.has_method("ui_layer"):
		ui_parent = stage_node.call("ui_layer")

	var intro_script = load("res://scripts/ui/IntroMonologue.gd")
	if intro_script:
		intro_script.show_dialogue(
			ui_parent,
			"NPD (DUTA SAWIT)",
			"Mantap masbro! Sedikit lagi restorasi ekosistem kita berhasil tuntas! Kerja kerasmu luar biasa untuk memulihkan bumi kita. Ingat selalu pesan saya: OKE GAS, OKE GAS, GASPOL RESTORASI!",
			func() -> void:
				_dialogue_active = false
				if _in_interact:
					_prompt_label.visible = true
				elif _in_proximity:
					_lyric_bubble.visible = true,
			portrait_atlas
		)
