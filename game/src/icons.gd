class_name Icons
## Small ready-made pictures of every part, all on one sheet, taken from the real models by icon_maker.gd (see README).

const SIDE := 160
const ACROSS := 12
static var _at := {}
static var _kept := {}

static func of(_role: String, id: String) -> Texture2D:
	if _at.is_empty(): _at = JSON.parse_string(FileAccess.get_file_as_string("res://data/icons.json"))
	if not _at.has(id): return null
	if not _kept.has(id):
		var t := AtlasTexture.new(); t.atlas = preload("res://assets/icons.webp"); var n := int(_at[id])
		t.region = Rect2((n % ACROSS) * SIDE, (n / ACROSS) * SIDE, SIDE, SIDE); _kept[id] = t
	return _kept[id]
