class_name RoomBuilder
extends Node2D
## Attached to RoomBackground: composes the study room from Kenney CC0
## spritesheets (16x16 tiles, 17px stride) at 4x scale. Also provides static
## helpers for characters, the procedural cat, and glow sprites.

const INDOOR := preload("res://assets/art/indoor.png")
const CHARS := preload("res://assets/art/chars.png")
const RPG := preload("res://assets/art/rpg.png")

const SCALE := 4.0
const CELL := 64.0  # 16px tile * 4

# --- Tile coordinates (col, row); verified against gridded sheet previews ---
const WALL := Vector2i(18, 15)         # plain cream wall
const WALL_BASE := Vector2i(18, 16)    # cream wall with base band
const FLOOR := Vector2i(1, 26)         # warm wood floor
const WINDOW := Vector2i(40, 6)        # teal-frame window, warm sunset glow
const DOOR_CLOSED := Vector2i(32, 0)   # arched brown door
const DOOR_OPEN := Vector2i(37, 0)     # door swung open, dark gap
const BOOKSHELF := Vector2i(43, 12)
const PAINTING := Vector2i(30, 10)
const MONITOR := Vector2i(31, 10)      # teal-framed "screen"
const CLOCK := Vector2i(26, 8)

const IN_TABLE_L := Vector2i(0, 0)
const IN_TABLE_R := Vector2i(2, 0)
const IN_CHAIR := Vector2i(0, 2)
const IN_BED_TOP := Vector2i(12, 0)
const IN_BED_BOT := Vector2i(12, 1)
const IN_PLANT := Vector2i(16, 0)
const IN_LAMP_TOP := Vector2i(19, 3)
const IN_LAMP_MID := Vector2i(19, 4)
const IN_LAMP_BOT := Vector2i(19, 5)
const IN_RUG_ORIGIN := Vector2i(16, 11)  # green 4x1 runner rug on the sheet

# Character layers (body, shirt, hair)
const WAYNE_BODY := Vector2i(0, 0)
const WAYNE_SHIRT := Vector2i(6, 0)    # orange
const WAYNE_HAIR := Vector2i(20, 0)    # brown
const WIFE_BODY := Vector2i(1, 0)
const WIFE_SHIRT := Vector2i(10, 0)    # teal
const WIFE_HAIR := Vector2i(26, 1)     # long ginger


func _ready() -> void:
	_build_room()


func _build_room() -> void:
	# Wall band (rows 0-2) and wood floor (rows 3-11) across all 16 columns.
	for cx in 16:
		add_tile(self, RPG, WALL, Vector2(cx, 0) * CELL)
		add_tile(self, RPG, WALL, Vector2(cx, 1) * CELL)
		add_tile(self, RPG, WALL_BASE, Vector2(cx, 2) * CELL)
		for cy in range(3, 12):
			add_tile(self, RPG, FLOOR, Vector2(cx, cy) * CELL)

	# Left-column decor (the visible room strip; workspace panel covers x>224).
	# Wall: window, painting, clock; the ExitDoor node sits at (128,128).
	add_tile(self, RPG, WINDOW, Vector2(0, 1) * CELL)
	add_tile(self, RPG, PAINTING, Vector2(1, 1) * CELL)
	add_tile(self, RPG, CLOCK, Vector2(80, 8))
	# Floor furniture, top to bottom: bed, bookshelf, plant, floor lamp.
	add_tile(self, INDOOR, IN_BED_TOP, Vector2(0, 3) * CELL)
	add_tile(self, INDOOR, IN_BED_BOT, Vector2(0, 4) * CELL)
	add_tile(self, RPG, BOOKSHELF, Vector2(2, 3) * CELL)
	add_tile(self, INDOOR, IN_PLANT, Vector2(3, 3) * CELL)
	add_tile(self, INDOOR, IN_LAMP_TOP, Vector2(1, 4) * CELL)
	add_tile(self, INDOOR, IN_LAMP_MID, Vector2(1, 5) * CELL)
	add_tile(self, INDOOR, IN_LAMP_BOT, Vector2(1, 6) * CELL)
	# Runner rug, then the desk row on top of it.
	for rx in 4:
		add_tile(self, INDOOR, IN_RUG_ORIGIN + Vector2i(rx, 0), Vector2(rx, 8) * CELL)
	add_tile(self, INDOOR, IN_TABLE_L, Vector2(0, 7) * CELL)
	add_tile(self, INDOOR, IN_TABLE_R, Vector2(1, 7) * CELL)
	add_tile(self, RPG, MONITOR, Vector2(16, 416))
	add_tile(self, INDOOR, IN_CHAIR, Vector2(2, 7) * CELL)

	# Warm lamp glow at the lamp's flame.
	var glow := make_glow(140.0, Color("#e8b878"))
	glow.position = Vector2(96, 300)
	add_child(glow)


# --- Static helpers ----------------------------------------------------------

static func atlas(sheet: Texture2D, tile: Vector2i) -> AtlasTexture:
	var a := AtlasTexture.new()
	a.atlas = sheet
	a.region = Rect2(tile.x * 17, tile.y * 17, 16, 16)
	return a


static func add_tile(parent: Node2D, sheet: Texture2D, tile: Vector2i, pos: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = atlas(sheet, tile)
	s.centered = false
	s.position = pos
	s.scale = Vector2(SCALE, SCALE)
	parent.add_child(s)
	return s


## Layered Kenney character: body + shirt + hair, 64px tall at parent origin.
static func make_person(parent: Node2D, body: Vector2i, shirt: Vector2i, hair: Vector2i) -> void:
	for tile in [body, shirt, hair]:
		add_tile(parent, CHARS, tile, Vector2.ZERO)


## Soft radial glow (additive), for the lamp and the finale doorway light.
static func make_glow(radius: float, color: Color) -> Sprite2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(color, 0.38))
	grad.set_color(1, Color(color, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = int(radius * 2.0)
	tex.height = int(radius * 2.0)
	var s := Sprite2D.new()
	s.texture = tex
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = mat
	return s


## Tiny procedural sitting cat (16x16), warm orange with white chest.
static func make_cat(parent: Node2D) -> Sprite2D:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	var fur := Color("#d98a4b")
	var dark := Color("#a8642f")
	var chest := Color("#f2e4d0")
	# ears
	for p in [Vector2i(4, 5), Vector2i(7, 5)]:
		img.set_pixelv(p, dark)
	# head
	for x in range(4, 8):
		for y in range(6, 9):
			img.set_pixel(x, y, fur)
	img.set_pixel(5, 7, Color("#241f2b"))  # eye
	# body
	for x in range(3, 9):
		for y in range(9, 14):
			img.set_pixel(x, y, fur)
	for y in range(9, 12):
		img.set_pixel(5, y, chest)
		img.set_pixel(6, y, chest)
	# tail curling up the right side
	for p in [Vector2i(9, 13), Vector2i(10, 12), Vector2i(11, 11), Vector2i(11, 10)]:
		img.set_pixelv(p, dark)
	# paws
	for x in range(3, 9):
		img.set_pixel(x, 14, dark)
	var s := Sprite2D.new()
	s.texture = ImageTexture.create_from_image(img)
	s.centered = false
	s.scale = Vector2(SCALE, SCALE)
	parent.add_child(s)
	return s
