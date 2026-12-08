extends CanvasLayer

## PauseMenu: Ingame pause, settings, saving, and navigation.
## Process mode is set to PROCESS_MODE_ALWAYS so it operates when tree is paused.

signal resume_requested

@onready var dim: ColorRect = $Dim
@onready var panel: TextureRect = $CenterContainer/Panel
@onready var main_menu_box: VBoxContainer = $CenterContainer/Panel/Margin/ContentBox/MainMenuBox
@onready var btn_resume: Button = $CenterContainer/Panel/Margin/ContentBox/MainMenuBox/BtnResume
@onready var btn_settings: Button = $CenterContainer/Panel/Margin/ContentBox/MainMenuBox/BtnSettings
@onready var btn_main_menu: Button = $CenterContainer/Panel/Margin/ContentBox/MainMenuBox/BtnMainMenu
@onready var btn_exit: Button = $CenterContainer/Panel/Margin/ContentBox/MainMenuBox/BtnExit
@onready var lbl_status: Label = $CenterContainer/Panel/Margin/ContentBox/MainMenuBox/LblStatus

@onready var settings_box: VBoxContainer = $CenterContainer/Panel/Margin/ContentBox/SettingsBox
@onready var chk_fullscreen: CheckButton = $CenterContainer/Panel/Margin/ContentBox/SettingsBox/ChkFullscreen
@onready var sld_volume: HSlider = $CenterContainer/Panel/Margin/ContentBox/SettingsBox/HBoxVolMaster/SldVolume
@onready var sld_music: HSlider = $CenterContainer/Panel/Margin/ContentBox/SettingsBox/HBoxVolMusic/SldMusic
@onready var sld_sfx: HSlider = $CenterContainer/Panel/Margin/ContentBox/SettingsBox/HBoxVolSFX/SldSFX
@onready var btn_back_settings: Button = $CenterContainer/Panel/Margin/ContentBox/SettingsBox/BtnBackSettings

@onready var saving_overlay: Control = get_node_or_null("SavingOverlay") as Control
@onready var pixel_panel: PanelContainer = get_node_or_null("SavingOverlay/Center/PixelPanel") as PanelContainer
@onready var save_icon: TextureRect = get_node_or_null("SavingOverlay/Center/PixelPanel/Card/IconContainer/SaveIcon") as TextureRect
@onready var save_title: Label = get_node_or_null("SavingOverlay/Center/PixelPanel/Card/SaveTitle") as Label
@onready var save_bar_fill: ColorRect = get_node_or_null("SavingOverlay/Center/PixelPanel/Card/BarContainer/BarBg/BarFill") as ColorRect
@onready var save_status: Label = get_node_or_null("SavingOverlay/Center/PixelPanel/Card/SaveStatus") as Label
@onready var fade_curtain: ColorRect = get_node_or_null("SavingOverlay/FadeCurtain") as ColorRect

var is_open: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 100
	visible = false
	
	btn_resume.pressed.connect(resume_game)
	btn_settings.pressed.connect(_open_settings)
	btn_back_settings.pressed.connect(_close_settings)
	btn_main_menu.pressed.connect(_on_main_menu_pressed)
	btn_exit.pressed.connect(_on_exit_pressed)
	
	if chk_fullscreen:
		var gs := _get_settings()
		if gs:
			chk_fullscreen.button_pressed = gs.fullscreen
			chk_fullscreen.toggled.connect(func(v: bool): gs.set_fullscreen(v))
		else:
			chk_fullscreen.button_pressed = (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
			chk_fullscreen.toggled.connect(_on_fullscreen_toggled)
	
	if sld_volume:
		sld_volume.value = GameSettings.vol_master if is_instance_valid(GameSettings) else 80.0
		sld_volume.value_changed.connect(_on_volume_changed)

	if sld_music:
		sld_music.value = GameSettings.vol_music if is_instance_valid(GameSettings) else 80.0
		sld_music.value_changed.connect(_on_music_volume_changed)

	if sld_sfx:
		sld_sfx.value = GameSettings.vol_sfx if is_instance_valid(GameSettings) else 80.0
		sld_sfx.value_changed.connect(_on_sfx_volume_changed)

	# Style Pixel Panel for Saving Overlay
	if pixel_panel != null:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.12, 0.09, 0.06, 0.98)
		sb.border_color = Color(0.85, 0.65, 0.30)
		sb.set_border_width_all(4)
		sb.set_corner_radius_all(0) # Crisp pixel corners
		sb.content_margin_left = 30
		sb.content_margin_right = 30
		sb.content_margin_top = 22
		sb.content_margin_bottom = 22
		pixel_panel.add_theme_stylebox_override("panel", sb)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if is_open and settings_box != null and settings_box.visible:
				_close_settings()
				get_viewport().set_input_as_handled()
			else:
				toggle_menu()
				get_viewport().set_input_as_handled()


func _audio() -> Node:
	return get_tree().root.get_node_or_null("GameAudio") if is_inside_tree() else null


func _play_click() -> void:
	var a := _audio()
	if a and a.has_method("click"):
		a.click()


func open_menu() -> void:
	is_open = true
	visible = true
	get_tree().paused = true
	if main_menu_box:
		main_menu_box.visible = true
	if settings_box:
		settings_box.visible = false
	if lbl_status:
		lbl_status.text = ""
	if panel:
		panel.visible = true
	if saving_overlay:
		saving_overlay.visible = false
	if fade_curtain:
		fade_curtain.visible = false
		fade_curtain.color.a = 0.0
	_play_click()


func close_menu() -> void:
	is_open = false
	visible = false
	get_tree().paused = false


func toggle_menu() -> void:
	if is_open:
		resume_game()
	else:
		open_menu()


func resume_game() -> void:
	close_menu()
	resume_requested.emit()


func _open_settings() -> void:
	_play_click()
	if main_menu_box:
		main_menu_box.visible = false
	if settings_box:
		settings_box.visible = true


func _close_settings() -> void:
	_play_click()
	if settings_box:
		settings_box.visible = false
	if main_menu_box:
		main_menu_box.visible = true


func _on_volume_changed(val: float) -> void:
	if is_instance_valid(GameSettings):
		GameSettings.set_volume_master(val)
	else:
		var linear: float = val / 100.0
		var db: float = linear_to_db(maxf(linear, 0.0001))
		var bus_idx := AudioServer.get_bus_index("Master")
		if bus_idx >= 0:
			AudioServer.set_bus_volume_db(bus_idx, db)


func _on_music_volume_changed(val: float) -> void:
	if is_instance_valid(GameSettings):
		GameSettings.set_volume_music(val)
	else:
		var linear: float = val / 100.0
		var db: float = linear_to_db(maxf(linear, 0.0001))
		var bus_idx := AudioServer.get_bus_index("Music")
		if bus_idx >= 0:
			AudioServer.set_bus_volume_db(bus_idx, db)


func _on_sfx_volume_changed(val: float) -> void:
	if is_instance_valid(GameSettings):
		GameSettings.set_volume_sfx(val)
	else:
		var linear: float = val / 100.0
		var db: float = linear_to_db(maxf(linear, 0.0001))
		var bus_idx := AudioServer.get_bus_index("SFX")
		if bus_idx >= 0:
			AudioServer.set_bus_volume_db(bus_idx, db)


func _get_settings() -> Node:
	return get_tree().root.get_node_or_null("GameSettings") if is_inside_tree() else null


func _get_save() -> Node:
	return get_tree().root.get_node_or_null("SaveManager") if is_inside_tree() else null


func _on_fullscreen_toggled(v: bool) -> void:
	if v:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


func _on_main_menu_pressed() -> void:
	_play_click()
	_animate_save_and_navigate(func():
		get_tree().change_scene_to_file("res://scenes/main_menu/MainMenu.tscn")
	)


func _on_exit_pressed() -> void:
	_play_click()
	_animate_save_and_navigate(func():
		get_tree().quit()
	)


func _animate_save_and_navigate(on_complete: Callable) -> void:
	var sm := _get_save()
	if sm != null and sm.has_method("write_save"):
		sm.write_save()

	if saving_overlay == null:
		get_tree().paused = false
		on_complete.call()
		return

	# Hide panel so only the clean pixelated saving overlay card is visible
	panel.visible = false
	saving_overlay.visible = true
	if fade_curtain:
		fade_curtain.visible = true
		fade_curtain.color.a = 0.0
	if save_bar_fill:
		save_bar_fill.size.x = 0
	if save_title:
		save_title.text = "MENYIMPAN PERMAINAN"
		save_title.add_theme_color_override("font_color", Color(1, 0.88, 0.45, 1))
	if save_status:
		save_status.text = "Menyimpan data investigasi & gaya belajar Kolb..."
		save_status.add_theme_color_override("font_color", Color(0.92, 0.9, 0.82, 1))

	# Animated save sequence
	var tw := create_tween()
	tw.set_parallel(true)

	if save_icon:
		save_icon.scale = Vector2(1.0, 1.0)
		tw.tween_property(save_icon, "scale", Vector2(1.15, 1.15), 0.4)\
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	if save_bar_fill:
		tw.tween_property(save_bar_fill, "size:x", 374.0, 0.85)\
			.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)

	# Dots ticker
	var ticker := create_tween()
	ticker.tween_callback(func():
		if save_status: save_status.text = "Menyimpan data investigasi & gaya belajar Kolb ."
	)
	ticker.tween_interval(0.25)
	ticker.tween_callback(func():
		if save_status: save_status.text = "Menyimpan data investigasi & gaya belajar Kolb . ."
	)
	ticker.tween_interval(0.25)
	ticker.tween_callback(func():
		if save_status: save_status.text = "Menyimpan data investigasi & gaya belajar Kolb . . ."
	)

	await tw.finished

	# Success confirmation flash
	if save_icon:
		save_icon.scale = Vector2(1.0, 1.0)
	if save_title:
		save_title.text = "✓ TERSIMPAN!"
		save_title.add_theme_color_override("font_color", Color(0.4, 1.0, 0.6))
	if save_status:
		save_status.text = "Progres berhasil diamankan."
		save_status.add_theme_color_override("font_color", Color(0.6, 1.0, 0.72))

	# Smooth cinematic transition fade to black
	var fade_tw := create_tween()
	fade_tw.tween_interval(0.25)
	if fade_curtain:
		fade_tw.tween_property(fade_curtain, "color:a", 1.0, 0.35)
	fade_tw.tween_callback(func():
		get_tree().paused = false
		on_complete.call()
	)
