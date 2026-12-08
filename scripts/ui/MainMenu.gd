extends Control

## Main menu: Start Stage 1, Kolb learning-style modal, settings, quit.
## Features animated pacing detective, wildfire CPU particles, and dynamic fire glow.

const STAGE1_SCENE := "res://scenes/stages/Stage1.tscn"

const KOLB_CYCLES := [
	{
		"tag": "1. CONCRETE EXPERIENCE (CE)",
		"mode": "PENGALAMAN KONKRET • MERASAKAN",
		"desc": "Merasakan situasi nyata di lapangan dan berempati langsung dengan mendengarkan kesaksian warga desa terdampak.",
	},
	{
		"tag": "2. REFLECTIVE OBSERVATION (RO)",
		"mode": "OBSERVASI REFLEKTIF • MENGAMATI",
		"desc": "Mengamati kondisi lingkungan secara cermat, menganalisis arah sebaran abu, dan merefleksikan bukti kebakaran.",
	},
	{
		"tag": "3. ABSTRACT CONCEPTUALIZATION (AC)",
		"mode": "KONSEPTUALISASI ABSTRAK • MENGANALISIS",
		"desc": "Menganalisis data ilmiah & logika sebab-akibat, memadukan grafik cuaca, sensor kelembaban gambut, dan siklus karbon.",
	},
	{
		"tag": "4. ACTIVE EXPERIMENTATION (AE)",
		"mode": "EKSPERIMEN AKTIF • BERTINDAK",
		"desc": "Menguji hipotesis melalui tindakan nyata, mengkalibrasi instrumen penyelidikan, dan aksi pemulihan ekosistem.",
	},
]

@onready var btn_play: BaseButton = $ButtonContainer/BtnPlay
@onready var btn_resume: BaseButton = $ButtonContainer/BtnResume
@onready var btn_kolb: BaseButton = $ButtonContainer/BtnKolb
@onready var btn_settings: BaseButton = $ButtonContainer/BtnSettings
@onready var btn_exit: BaseButton = $ButtonContainer/BtnExit

@onready var kolb_popup: Control = $KolbPopup
@onready var kolb_dim: ColorRect = $KolbPopup/Dim
@onready var kolb_close_btn: BaseButton = $KolbPopup/Center/Panel/CloseBtn

@onready var settings_popup: Control = $SettingsPopup
@onready var settings_dim: ColorRect = $SettingsPopup/Dim
@onready var settings_close_btn: Button = $SettingsPopup/Center/Panel/Margin/VBox/CloseSettingsBtn
@onready var chk_fullscreen: CheckButton = $SettingsPopup/Center/Panel/Margin/VBox/ChkFullscreen
@onready var sld_volume: HSlider = $SettingsPopup/Center/Panel/Margin/VBox/HBoxVolMaster/SldVolume
@onready var sld_music: HSlider = $SettingsPopup/Center/Panel/Margin/VBox/HBoxVolMusic/SldMusic
@onready var sld_sfx: HSlider = $SettingsPopup/Center/Panel/Margin/VBox/HBoxVolSFX/SldSFX

@onready var fire_glow: ColorRect = get_node_or_null("WildfireVFX/FireGlow") as ColorRect

var _resume_stage := 1
var _glow_time: float = 0.0


func _ready() -> void:
	theme = PixelTheme.get_theme()
	GameAudio.play_music("bgm_untitled", -8.0)
	btn_play.pressed.connect(_on_play)
	btn_resume.pressed.connect(_on_resume)
	btn_kolb.pressed.connect(_on_kolb)
	btn_settings.pressed.connect(_toggle_settings)
	btn_exit.pressed.connect(_on_exit)

	kolb_close_btn.pressed.connect(_on_close_kolb)
	kolb_dim.gui_input.connect(_on_kolb_dim_input)

	settings_close_btn.pressed.connect(_toggle_settings)
	settings_dim.gui_input.connect(_on_settings_dim_input)

	var gs := _get_settings()
	if chk_fullscreen:
		if gs:
			chk_fullscreen.button_pressed = gs.fullscreen
			chk_fullscreen.toggled.connect(func(v: bool): gs.set_fullscreen(v))
		else:
			chk_fullscreen.button_pressed = (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
			chk_fullscreen.toggled.connect(func(v: bool):
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if v else DisplayServer.WINDOW_MODE_WINDOWED)
			)

	if sld_volume:
		sld_volume.value = GameSettings.vol_master if is_instance_valid(GameSettings) else 80.0
		sld_volume.value_changed.connect(_on_volume_changed)

	if sld_music:
		sld_music.value = GameSettings.vol_music if is_instance_valid(GameSettings) else 80.0
		sld_music.value_changed.connect(_on_music_volume_changed)

	if sld_sfx:
		sld_sfx.value = GameSettings.vol_sfx if is_instance_valid(GameSettings) else 80.0
		sld_sfx.value_changed.connect(_on_sfx_volume_changed)

	_build_kolb_bullets()
	_setup_resume()

	for b: BaseButton in [btn_play, btn_resume, btn_kolb, btn_settings, btn_exit, kolb_close_btn, settings_close_btn]:
		b.mouse_entered.connect(_play_hover)
		b.pressed.connect(_play_click)


func _get_settings() -> Node:
	return get_tree().root.get_node_or_null("GameSettings") if is_inside_tree() else null


func _get_save() -> Node:
	return get_tree().root.get_node_or_null("SaveManager") if is_inside_tree() else null


func _get_game_mgr() -> Node:
	return get_tree().root.get_node_or_null("GameManager") if is_inside_tree() else null


func _audio() -> Node:
	return get_tree().root.get_node_or_null("GameAudio") if is_inside_tree() else null


func _play_click() -> void:
	var a := _audio()
	if a and a.has_method("click"):
		a.click()


func _play_hover() -> void:
	var a := _audio()
	if a and a.has_method("hover"):
		a.hover()


func _process(delta: float) -> void:
	if fire_glow != null:
		_glow_time += delta * 7.0
		var flicker := sin(_glow_time) * 0.03 + sin(_glow_time * 2.3) * 0.02
		fire_glow.color.a = clampf(0.08 + flicker, 0.04, 0.15)


## LANJUTKAN is hidden or dimmed if no valid save exists
func _setup_resume() -> void:
	var has_progress := false
	var saved_stage := 1
	var sm := _get_save()
	var gm := _get_game_mgr()
	if sm != null and sm.has_method("has_save") and sm.has_save():
		if sm.has_method("load_into_managers") and sm.load_into_managers():
			if gm:
				saved_stage = clampi(gm.current_stage, 1, 3)
				has_progress = not (gm.current_stage == 1 \
					and int(gm.evidence_analyzed.get(1, 0)) == 0)
	if gm and gm.has_method("reset_all"):
		gm.reset_all()
	_resume_stage = saved_stage

	btn_resume.visible = has_progress
	btn_resume.disabled = not has_progress


func _on_play() -> void:
	var sm := _get_save()
	if sm and sm.has_method("wipe_save"):
		sm.wipe_save()
	var gm := _get_game_mgr()
	if gm and gm.has_method("reset_all"):
		gm.reset_all()
	get_tree().change_scene_to_file(STAGE1_SCENE)


func _on_resume() -> void:
	if btn_resume.disabled:
		return
	var sm := _get_save()
	if sm and sm.has_method("load_into_managers"):
		sm.load_into_managers()
	get_tree().change_scene_to_file(
		"res://scenes/stages/Stage%d.tscn" % clampi(_resume_stage, 1, 3))


func _on_kolb() -> void:
	_play_click()
	kolb_popup.visible = not kolb_popup.visible


func _on_close_kolb() -> void:
	_play_click()
	kolb_popup.visible = false


func _on_kolb_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		kolb_popup.visible = false


func _toggle_settings() -> void:
	settings_popup.visible = not settings_popup.visible


func _on_settings_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		settings_popup.visible = false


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


func _build_kolb_bullets() -> void:
	var vb: VBoxContainer = kolb_popup.get_node("Center/Panel/Margin/VBox/Bullets")
	for child in vb.get_children():
		child.queue_free()
	var body_font: Font = PixelTheme.get_body_font()
	var med_font: Font = PixelTheme.get_medium_font()
	var title_font: Font = PixelTheme.get_title_font()

	# 1 warna teks seragam (warm ivory cream) agar rapi dan tidak campur aduk
	const UNIFIED_TEXT_COLOR := Color(0.96, 0.94, 0.88)
	const OUTLINE_COLOR := Color(0.12, 0.06, 0.02)

	var title_lbl: Label = kolb_popup.get_node_or_null("Center/Panel/Margin/VBox/Title")
	if title_lbl != null:
		title_lbl.add_theme_color_override("font_color", UNIFIED_TEXT_COLOR)
		title_lbl.add_theme_color_override("font_outline_color", OUTLINE_COLOR)

	for item in KOLB_CYCLES:
		var card := VBoxContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_theme_constant_override("separation", 3)
		
		var header_row := HBoxContainer.new()
		header_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		header_row.add_theme_constant_override("separation", 10)
		
		var tag_lbl := Label.new()
		tag_lbl.text = "• " + str(item["tag"])
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if title_font != null:
			tag_lbl.add_theme_font_override("font", title_font)
		tag_lbl.add_theme_font_size_override("font_size", 24)
		tag_lbl.add_theme_color_override("font_color", UNIFIED_TEXT_COLOR)
		tag_lbl.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
		tag_lbl.add_theme_constant_override("outline_size", 4)
		header_row.add_child(tag_lbl)
		
		var mode_lbl := Label.new()
		mode_lbl.text = "—  " + str(item["mode"])
		mode_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if med_font != null:
			mode_lbl.add_theme_font_override("font", med_font)
		mode_lbl.add_theme_font_size_override("font_size", 22)
		mode_lbl.add_theme_color_override("font_color", UNIFIED_TEXT_COLOR)
		mode_lbl.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
		mode_lbl.add_theme_constant_override("outline_size", 4)
		header_row.add_child(mode_lbl)
		
		card.add_child(header_row)
		
		var desc_lbl := Label.new()
		desc_lbl.text = "   " + str(item["desc"])
		desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if body_font != null:
			desc_lbl.add_theme_font_override("font", body_font)
		desc_lbl.add_theme_font_size_override("font_size", 23)
		desc_lbl.add_theme_color_override("font_color", UNIFIED_TEXT_COLOR)
		desc_lbl.add_theme_color_override("font_outline_color", OUTLINE_COLOR)
		desc_lbl.add_theme_constant_override("outline_size", 4)
		card.add_child(desc_lbl)
		
		vb.add_child(card)


func _on_exit() -> void:
	get_tree().quit()
