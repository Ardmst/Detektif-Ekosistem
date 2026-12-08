extends Camera2D

const CAMERA_ZOOM: Vector2 = Vector2(1.5, 1.5)
const SMOOTH_SPEED: float = 8.0


func _ready() -> void:
	zoom = CAMERA_ZOOM
	position_smoothing_enabled = true
	position_smoothing_speed = SMOOTH_SPEED
	limit_smoothed = true
	_apply_limits.call_deferred()
	make_current()


func _apply_limits() -> void:
	var sc: Node = get_tree().current_scene if get_tree() else null
	if sc == null and get_tree() != null:
		var p := get_parent()
		while p != null:
			if p.get_parent() == get_tree().root:
				sc = p
				break
			p = p.get_parent()
	if sc == null:
		return
	var bg: Sprite2D = sc.get_node_or_null("MapBackground")
	if bg == null:
		bg = sc.get_node_or_null("Background")
	var size := Vector2.ZERO
	var pos := Vector2.ZERO
	if bg != null and bg.texture != null:
		size = bg.texture.get_size() * bg.scale
		pos = bg.position
	else:
		var tl: Sprite2D = sc.get_node_or_null("BG_tl")
		var br: Sprite2D = sc.get_node_or_null("BG_br")
		if tl != null and br != null and tl.texture != null and br.texture != null:
			size = (br.position + br.texture.get_size()) - tl.position
			pos = tl.position
	if size == Vector2.ZERO:
		limit_left = -1000000
		limit_right = 1000000
		limit_top = -1000000
		limit_bottom = 1000000
		return

	limit_left = int(pos.x)
	limit_top = int(pos.y)
	limit_right = int(pos.x + size.x)
	limit_bottom = int(pos.y + size.y)

	var view: Vector2 = get_viewport_rect().size / zoom
	print("FollowCamera: limits = (", limit_left, ", ", limit_top, ") to (", limit_right, ", ", limit_bottom, ")")
	print("FollowCamera: visible area = ", view)
	print("FollowCamera: center X range = ", limit_left + view.x * 0.5, " - ", limit_right - view.x * 0.5)
	print("FollowCamera: center Y range = ", limit_top + view.y * 0.5, " - ", limit_bottom - view.y * 0.5)
