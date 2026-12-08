extends Node2D

## Pacing Detective in Main Menu foreground
## Patrols smoothly back and forth between min_x and max_x.

@export var min_x: float = 240.0
@export var max_x: float = 480.0
@export var speed: float = 75.0
@export var idle_duration: float = 1.8

const TEX_WALK_RIGHT := preload("res://assets/characters/main character/MainC_Walk_Right.PNG")
const TEX_WALK_LEFT := preload("res://assets/characters/main character/MainC_Walk_Left.PNG")
const TEX_IDLE_RIGHT := preload("res://assets/characters/main character/MainC_Idle_Right.PNG")
const TEX_IDLE_LEFT := preload("res://assets/characters/main character/MainC_Idle_Left.PNG")
const TEX_SHADOW := preload("res://assets/characters/main character/player_shadow.png")

enum State { WALK_RIGHT, IDLE_RIGHT, WALK_LEFT, IDLE_LEFT }

var current_state: State = State.WALK_RIGHT
var state_timer: float = 0.0
var anim_timer: float = 0.0
var current_frame: int = 0

var sprite: Sprite2D
var shadow: Sprite2D


func _ready() -> void:
	#Contact shadow
	shadow = Sprite2D.new()
	shadow.texture = TEX_SHADOW
	shadow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shadow.position = Vector2(0, 36)
	shadow.scale = Vector2(2.4, 2.4)
	add_child(shadow)

	#Detective Sprite
	sprite = Sprite2D.new()
	sprite.texture = TEX_WALK_RIGHT
	sprite.hframes = 4
	sprite.vframes = 1
	sprite.frame = 0
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(2.5, 2.5)
	add_child(sprite)

	position.x = min_x


func _process(delta: float) -> void:
	match current_state:
		State.WALK_RIGHT:
			position.x += speed * delta
			_animate_walk(TEX_WALK_RIGHT, delta)
			if position.x >= max_x:
				position.x = max_x
				current_state = State.IDLE_RIGHT
				state_timer = idle_duration
				_set_idle(TEX_IDLE_RIGHT)

		State.IDLE_RIGHT:
			_animate_idle(TEX_IDLE_RIGHT, delta)
			state_timer -= delta
			if state_timer <= 0.0:
				current_state = State.WALK_LEFT

		State.WALK_LEFT:
			position.x -= speed * delta
			_animate_walk(TEX_WALK_LEFT, delta)
			if position.x <= min_x:
				position.x = min_x
				current_state = State.IDLE_LEFT
				state_timer = idle_duration
				_set_idle(TEX_IDLE_LEFT)

		State.IDLE_LEFT:
			_animate_idle(TEX_IDLE_LEFT, delta)
			state_timer -= delta
			if state_timer <= 0.0:
				current_state = State.WALK_RIGHT


func _animate_walk(tex: Texture2D, delta: float) -> void:
	if sprite.texture != tex:
		sprite.texture = tex
		sprite.hframes = 4
	anim_timer += delta
	if anim_timer >= 0.18:
		anim_timer = 0.0
		current_frame = (current_frame + 1) % 4
		sprite.frame = current_frame


func _set_idle(tex: Texture2D) -> void:
	sprite.texture = tex
	sprite.hframes = 4
	sprite.frame = 0
	current_frame = 0
	anim_timer = 0.0


func _animate_idle(tex: Texture2D, delta: float) -> void:
	if sprite.texture != tex:
		sprite.texture = tex
		sprite.hframes = 4
	anim_timer += delta
	if anim_timer >= 0.35:
		anim_timer = 0.0
		current_frame = (current_frame + 1) % 4
		sprite.frame = current_frame
