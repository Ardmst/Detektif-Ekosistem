extends TextureRect

## Animated pixel-art image sequence player for Main Menu background.
## Provides pristine, uncompressed pixel art clarity without video codec compression artifacts.

@export var frame_count: int = 120
@export var fps: float = 12.0
@export var frame_path_pattern: String = "res://assets/ui/menu_anim/frame_%03d.png"

var _textures: Array[Texture2D] = []
var _timer: float = 0.0
var _current_frame: int = 0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	
	_textures.resize(frame_count)
	for i in frame_count:
		var path := frame_path_pattern % i
		if ResourceLoader.exists(path):
			_textures[i] = load(path)
	
	if _textures.size() > 0 and _textures[0] != null:
		texture = _textures[0]


func _process(delta: float) -> void:
	if _textures.is_empty() or fps <= 0.0:
		return
	_timer += delta
	var frame_idx := int(_timer * fps) % frame_count
	if frame_idx != _current_frame:
		_current_frame = frame_idx
		if _textures[_current_frame] != null:
			texture = _textures[_current_frame]
