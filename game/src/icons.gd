class_name Icons
## Small ready-made pictures of every part, taken from the real models (see README). Loaded once, when first asked for.

static var _kept := {}

static func of(_role: String, id: String) -> Texture2D:
	if not _kept.has(id):
		var file := "res://assets/icons/%s.webp" % id
		_kept[id] = load(file) if ResourceLoader.exists(file) else null
	return _kept[id]

static func forget() -> void: _kept.clear()
