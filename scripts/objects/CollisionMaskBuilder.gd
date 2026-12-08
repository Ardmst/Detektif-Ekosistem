extends Node2D

## CollisionMaskBuilder — turns a walkability mask PNG into static collision.
##
## The mask is authored offline (Python) from the hand-painted map art:
##   white (luminance >= threshold) = WALKABLE
##   black                          = BLOCKED
## Each mask pixel covers `world_size / mask_width` world pixels. Row spans are
## merged vertically into maximal rectangles, then all rectangles become
## CollisionShape2D children of ONE StaticBody2D so the scene tree stays cheap.

@export var mask_path: String = ""
@export var world_size: float = 3072.0
@export var walkable_threshold: float = 0.5

const EDGE_BLOCK_CELLS: int = 2


func build() -> int:
	if mask_path == "" or not ResourceLoader.exists(mask_path):
		push_warning("CollisionMaskBuilder: mask not found: %s" % mask_path)
		return 0
	var tex: Texture2D = load(mask_path)
	if tex == null:
		return 0
	var img: Image = tex.get_image()
	if img == null:
		return 0
	img.convert(Image.FORMAT_L8)

	var mw: int = img.get_width()
	var mh: int = img.get_height()
	if mw == 0 or mh == 0:
		return 0
	var cell: float = world_size / float(mw)

	var blocked := _blocked_grid(img, mw, mh)
	var rects := _rects_from_grid(blocked, mw, mh)
	if rects.is_empty():
		return 0

	var body := StaticBody2D.new()
	body.name = "CollisionRects"
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)

	for r in rects:
		var shape := CollisionShape2D.new()
		var box := RectangleShape2D.new()
		# +0.5 cell overlap so neighbouring rects never leave a hairline gap
		box.size = Vector2(r.size.x * cell + 0.5, r.size.y * cell + 0.5)
		shape.shape = box
		shape.position = Vector2(
			(r.position.x + r.size.x * 0.5) * cell,
			(r.position.y + r.size.y * 0.5) * cell
		)
		body.add_child(shape)

	return rects.size()


func _blocked_grid(img: Image, mw: int, mh: int) -> Array:
	## Array of PackedByteArray rows; 1 = blocked
	var rows: Array = []
	for y in range(mh):
		var row := PackedByteArray()
		row.resize(mw)
		for x in range(mw):
			var lum: float = img.get_pixel(x, y).r
			row[x] = 0 if lum >= walkable_threshold else 1
		rows.append(row)
	# force the outer edge to be solid so the player can never leave the map
	for e in range(EDGE_BLOCK_CELLS):
		for y in range(mh):
			rows[y][e] = 1
			rows[y][mw - 1 - e] = 1
		rows[e].fill(1)
		rows[mh - 1 - e].fill(1)
	return rows


func _rects_from_grid(rows: Array, mw: int, mh: int) -> Array:
	var used: Array = []
	for y in range(mh):
		var u := PackedByteArray()
		u.resize(mw)
		used.append(u)

	var rects: Array = []
	for y in range(mh):
		var row: PackedByteArray = rows[y]
		var urow: PackedByteArray = used[y]
		var x := 0
		while x < mw:
			if row[x] == 1 and urow[x] == 0:
				var x2 := x
				while x2 + 1 < mw and row[x2 + 1] == 1 and urow[x2 + 1] == 0:
					x2 += 1
				# extend downward while the whole span stays blocked
				var y2 := y
				while y2 + 1 < mh and _span_free(rows, used, y2 + 1, x, x2):
					y2 += 1
				for yy in range(y, y2 + 1):
					var ur: PackedByteArray = used[yy]
					for xx in range(x, x2 + 1):
						ur[xx] = 1
				rects.append(Rect2i(x, y, x2 - x + 1, y2 - y + 1))
				x = x2 + 1
			else:
				x += 1
	return rects


func _span_free(rows: Array, used: Array, y: int, x0: int, x1: int) -> bool:
	var row: PackedByteArray = rows[y]
	var urow: PackedByteArray = used[y]
	for x in range(x0, x1 + 1):
		if row[x] != 1 or urow[x] != 0:
			return false
	return true
