extends RefCounted
class_name PixelTheme

## Shared pixel-art theme: Keluarga Jersey (Jersey 25 body + Jersey 20 UI + Jersey 10 titles).

const FONT_PATH := "res://assets/ui/fonts/Jersey25-Regular.ttf"
const FONT_BODY_PATH := "res://assets/ui/fonts/Jersey25-Regular.ttf"
const FONT_MEDIUM_PATH := "res://assets/ui/fonts/Jersey20-Regular.ttf"
const FONT_TITLE_PATH := "res://assets/ui/fonts/Jersey10-Regular.ttf"
const PANEL_PATH := "res://assets/ui/panel_pixel.png"
const BTN_PATH := "res://assets/ui/btn_pixel.png"
const BTN_HOVER_PATH := "res://assets/ui/btn_pixel_hover.png"

static var _theme: Theme
static var _font: FontFile
static var _medium_font: FontFile
static var _title_font: FontFile


static func get_font() -> FontFile:
	if _font == null and ResourceLoader.exists(FONT_BODY_PATH):
		_font = load(FONT_BODY_PATH)
	return _font


static func get_body_font() -> FontFile:
	return get_font()


static func get_medium_font() -> FontFile:
	if _medium_font == null and ResourceLoader.exists(FONT_MEDIUM_PATH):
		_medium_font = load(FONT_MEDIUM_PATH)
	return _medium_font if _medium_font != null else get_font()


static func get_title_font() -> FontFile:
	if _title_font == null and ResourceLoader.exists(FONT_TITLE_PATH):
		_title_font = load(FONT_TITLE_PATH)
	return _title_font


static func get_theme() -> Theme:
	if _theme != null:
		return _theme
	_theme = Theme.new()
	var f := get_font()
	if f:
		_theme.default_font = f
		_theme.default_font_size = 24

	var panel := StyleBoxTexture.new()
	panel.texture = load(PANEL_PATH)
	panel.texture_margin_left = 6
	panel.texture_margin_right = 6
	panel.texture_margin_top = 6
	panel.texture_margin_bottom = 6
	panel.content_margin_left = 14
	panel.content_margin_right = 14
	panel.content_margin_top = 10
	panel.content_margin_bottom = 10
	_theme.set_stylebox("panel", "PanelContainer", panel)
	_theme.set_stylebox("panel", "Panel", panel)

	var btn := StyleBoxTexture.new()
	btn.texture = load(BTN_PATH)
	btn.texture_margin_left = 4
	btn.texture_margin_right = 4
	btn.texture_margin_top = 4
	btn.texture_margin_bottom = 4
	btn.content_margin_left = 10
	btn.content_margin_right = 10
	btn.content_margin_top = 6
	btn.content_margin_bottom = 6

	var btn_hover := StyleBoxTexture.new()
	btn_hover.texture = load(BTN_HOVER_PATH)
	btn_hover.texture_margin_left = 4
	btn_hover.texture_margin_right = 4
	btn_hover.texture_margin_top = 4
	btn_hover.texture_margin_bottom = 4
	btn_hover.content_margin_left = 10
	btn_hover.content_margin_right = 10
	btn_hover.content_margin_top = 6
	btn_hover.content_margin_bottom = 6

	var btn_pressed := StyleBoxTexture.new()
	btn_pressed.texture = load(BTN_HOVER_PATH)
	btn_pressed.texture_margin_left = 4
	btn_pressed.texture_margin_right = 4
	btn_pressed.texture_margin_top = 4
	btn_pressed.texture_margin_bottom = 4
	btn_pressed.modulate_color = Color(0.8, 0.8, 0.8)

	_theme.set_stylebox("normal", "Button", btn)
	_theme.set_stylebox("hover", "Button", btn_hover)
	_theme.set_stylebox("pressed", "Button", btn_pressed)
	_theme.set_stylebox("focus", "Button", btn_hover)
	_theme.set_color("font_color", "Button", Color(1.0, 1.0, 1.0))
	_theme.set_color("font_hover_color", "Button", Color(1.0, 0.95, 0.7))
	_theme.set_color("font_pressed_color", "Button", Color(0.9, 0.85, 0.7))
	_theme.set_color("font_outline_color", "Button", Color(0.0, 0.0, 0.0))
	_theme.set_constant("outline_size", "Button", 4)
	_theme.set_color("font_color", "Label", Color(0.95, 0.93, 0.85))
	_theme.set_color("font_outline_color", "Label", Color(0.0, 0.0, 0.0))
	_theme.set_constant("outline_size", "Label", 3)

	var tab_normal := StyleBoxTexture.new()
	tab_normal.texture = load(BTN_PATH)
	tab_normal.texture_margin_left = 4
	tab_normal.texture_margin_right = 4
	tab_normal.texture_margin_top = 4
	tab_normal.texture_margin_bottom = 4
	_theme.set_stylebox("normal", "Button", btn)
	_theme.set_type_variation("TabButton", "Button")
	return _theme


static func apply(node: Control) -> void:
	node.theme = get_theme()
	var f := get_font()
	if f == null:
		return
	if node is Label:
		node.add_theme_font_override("font", f)
	elif node is Button:
		node.add_theme_font_override("font", f)
