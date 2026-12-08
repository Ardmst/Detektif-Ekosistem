extends Node

## Graphics settings autoload: resolution/fullscreen selection + persistence
## to user://settings.cfg. Viewport is authored at 1920x1080 (stretch
## canvas_items), so any window size keeps the UI proportionate.

const CFG_PATH := "user://settings.cfg"

const RESOLUTIONS: Array = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
]

var fullscreen := true
var resolution := Vector2i(1920, 1080)
var vol_master: float = 80.0
var vol_music: float = 80.0
var vol_sfx: float = 80.0


func _ready() -> void:
	load_settings()
	apply()


func set_volume_master(val: float) -> void:
	vol_master = clampf(val, 0.0, 100.0)
	var bus_idx := AudioServer.get_bus_index("Master")
	if bus_idx >= 0:
		var lin: float = maxf(vol_master / 100.0, 0.0001)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(lin) if vol_master > 0.0 else -80.0)
	save_settings()


func set_volume_music(val: float) -> void:
	vol_music = clampf(val, 0.0, 100.0)
	var bus_idx := AudioServer.get_bus_index("Music")
	if bus_idx >= 0:
		var lin: float = maxf(vol_music / 100.0, 0.0001)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(lin) if vol_music > 0.0 else -80.0)
	save_settings()


func set_volume_sfx(val: float) -> void:
	vol_sfx = clampf(val, 0.0, 100.0)
	var bus_idx := AudioServer.get_bus_index("SFX")
	if bus_idx >= 0:
		var lin: float = maxf(vol_sfx / 100.0, 0.0001)
		AudioServer.set_bus_volume_db(bus_idx, linear_to_db(lin) if vol_sfx > 0.0 else -80.0)
	save_settings()


func set_resolution(size: Vector2i) -> void:
	resolution = size
	fullscreen = false
	apply()
	save_settings()


func set_fullscreen(v: bool) -> void:
	fullscreen = v
	apply()
	save_settings()


func apply() -> void:
	var win := get_window()
	if fullscreen:
		win.mode = Window.MODE_FULLSCREEN
	else:
		win.mode = Window.MODE_WINDOWED
		# Window override from project.godot (1280x720) must not fight saved
		# settings: reassert the chosen size every apply.
		if win.size != resolution:
			win.size = resolution
		_center_window()


func _center_window() -> void:
	var win := get_window()
	var screen := DisplayServer.screen_get_usable_rect(win.current_screen)
	win.position = screen.position + (screen.size - win.size) / 2
	set_volume_master(vol_master)
	set_volume_music(vol_music)
	set_volume_sfx(vol_sfx)


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "resolution_x", resolution.x)
	cfg.set_value("video", "resolution_y", resolution.y)
	cfg.set_value("audio", "master", vol_master)
	cfg.set_value("audio", "music", vol_music)
	cfg.set_value("audio", "sfx", vol_sfx)
	cfg.save(CFG_PATH)


func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CFG_PATH) != OK:
		return
	fullscreen = bool(cfg.get_value("video", "fullscreen", true))
	var rx := int(cfg.get_value("video", "resolution_x", 1920))
	var ry := int(cfg.get_value("video", "resolution_y", 1080))
	resolution = Vector2i(rx, ry)
	vol_master = float(cfg.get_value("audio", "master", 80.0))
	vol_music = float(cfg.get_value("audio", "music", 80.0))
	vol_sfx = float(cfg.get_value("audio", "sfx", 80.0))
