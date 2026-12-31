class_name Parts
## Every part you can choose, and the rules for what fits. Same ids and figures as the design list.
## Power, size and socket follow real parts; the names live in data/names.json.

const ROLES := ["cpu", "board", "ram", "cooler", "gpu", "psu", "case"]
const TITLES := {"cpu": "Processor", "board": "Motherboard", "ram": "Memory", "cooler": "Cooler", "gpu": "Graphics card", "psu": "Power supply", "case": "Case"}
const SOCKETS := {"P": "sockP", "L": "sockL", "O": "sockO", "N": "sockN"}

const LIST := {
	"cpu": {
		"cpuB": {"socket": "P", "peak": 162, "igpu": true, "note": "8 cores, made for games"},
		"cpuA": {"socket": "P", "peak": 88, "igpu": true, "note": "6 cores, runs cool"},
		"cpuC": {"socket": "L", "peak": 181, "igpu": true, "note": "14 cores, fast but warm"},
		"cpuD": {"socket": "L", "peak": 253, "igpu": true, "note": "20 cores, needs strong cooling"},
		"cpuI": {"socket": "N", "peak": 159, "igpu": true, "note": "14 cores, newer socket"},
		"cpuF": {"socket": "O", "peak": 76, "igpu": false, "note": "6 cores, older and cheap"},
		"cpuG": {"socket": "O", "peak": 142, "igpu": false, "note": "8 cores, the best for an older board"},
	},
	"board": {
		"boardB": {"socket": "P", "form": "ATX", "ddr": 5, "fans": 4},
		"boardA": {"socket": "P", "form": "mATX", "ddr": 5, "fans": 3},
		"boardD": {"socket": "L", "form": "ATX", "ddr": 5, "fans": 4, "bios": ["cpuC", "cpuD"]},
		"boardG": {"socket": "L", "form": "ATX", "ddr": 4, "fans": 4, "bios": ["cpuC", "cpuD"]},
		"boardC": {"socket": "L", "form": "mATX", "ddr": 5, "fans": 3, "bios": ["cpuC", "cpuD"]},
		"boardH": {"socket": "N", "form": "ATX", "ddr": 5, "fans": 4},
		"boardF": {"socket": "O", "form": "mATX", "ddr": 4, "fans": 3},
	},
	"ram": {"ram": {"ddr": 5, "gb": 32, "slow": 4800, "fast": 6000}, "ramD4": {"ddr": 4, "gb": 32, "slow": 2666, "fast": 3600}},
	"cooler": {
		"tower": {"mm": 158, "keep": 185, "note": "Tall, with one slow fan"},
		"twin": {"mm": 165, "keep": 255, "note": "Two towers. Very strong, very tall"},
		"low": {"mm": 65, "keep": 105, "note": "Low and flat, for modest processors"},
	},
	"gpu": {
		"gpuC": {"mm": [320, 55], "plug": "16", "watts": 300, "slots": 3, "fans": 3},
		"gpuD": {"mm": [348, 68], "plug": "16", "watts": 360, "slots": 3, "fans": 3},
		"gpuA": {"mm": [220, 41], "plug": "8", "watts": 145, "slots": 2, "fans": 2},
	},
	"psu": {
		"psuM": {"w": 750, "hp": true, "modular": true},
		"psuL": {"w": 1000, "hp": true, "modular": true},
		"psuS": {"w": 550, "hp": false, "modular": false},
	},
	"case": {
		"caseM": {"forms": ["ATX", "mATX"], "gpu": [390, 80], "cooler": 180, "front": 3, "x1": 25.0, "y0": -5.2, "style": "mesh", "note": "Mid tower with a mesh front"},
		"caseW": {"forms": ["ATX", "mATX"], "gpu": [355, 75], "cooler": 170, "front": 3, "x1": 24.0, "y0": -5.2, "style": "wood", "note": "Dark, with wooden slats at the front"},
		"caseS": {"forms": ["mATX"], "gpu": [345, 70], "cooler": 162, "front": 2, "x1": 21.0, "y0": 0.8, "style": "slats", "note": "Small. Takes the smaller boards only"},
	},
}
const READY := {"cpu": "cpuB", "board": "boardB", "ram": "ram", "cooler": "tower", "gpu": "gpuC", "psu": "psuM", "case": "caseM"}

static var pick := READY.duplicate()


static func of(role: String) -> Dictionary: return LIST[role][pick[role]]
static func socket() -> String: return of("board").socket
static func atx() -> bool: return of("board").form == "ATX"

## The board has flat contacts and a frame (true), or the processor itself has pins (false).
static func framed() -> bool: return socket() != "O"
## Bare holes with a plate behind the board, or a plate and clips that come with the board.
static func own_plate() -> bool: return socket() in ["P", "O"]


static func socket_name(s: String) -> String: return Models.name_of(SOCKETS[s])[1]


## What a shop would print on the box.
static func spec(role: String, id: String) -> String:
	var q: Dictionary = LIST[role][id]
	match role:
		"cpu": return "Socket %s  ·  up to %d W  ·  %s" % [socket_name(q.socket), q.peak, q.note]
		"board": return "Socket %s  ·  %s, %s cm  ·  DDR%d memory" % [socket_name(q.socket), q.form, "30.5 × 24.4" if q.form == "ATX" else "24.4 × 24.4", q.ddr]
		"ram": return "DDR%d-%d  ·  2 sticks, %d GB together" % [q.ddr, q.fast, q.gb]
		"cooler": return "%d mm tall  ·  handles about %d W  ·  %s" % [q.mm, q.keep, q.note]
		"gpu": return "%d mm long, %d mm thick  ·  %d W  ·  %s" % [q.mm[0], q.mm[1], q.watts, "16-pin power plug" if q.plug == "16" else "8-pin power plug"]
		"psu": return "%d W  ·  %s  ·  %s" % [q.w, "16-pin and 8-pin graphics plugs" if q.hp else "8-pin graphics plugs only", "loose cables you plug in" if q.modular else "all cables fixed on"]
		"case": return "Boards: %s  ·  cards up to %d mm  ·  coolers up to %d mm  ·  %s" % [" and ".join(PackedStringArray(q.forms)), q.gpu[0], q.cooler, q.note]
	return ""


## What does not go together: [role it is shown at, true when it can't be built, why].
static func check(b: Dictionary) -> Array:
	var out := []; var q := {}
	for r in ROLES: q[r] = LIST[r][b[r]]
	if q.cpu.socket != q.board.socket: out.append(["cpu", true, "This processor needs a different socket from the one on this board. Forcing it in bends the pins."])
	elif b.cpu in q.board.get("bios", []): out.append(["board", false, "This board is older than the processor and may need a firmware update first. It can do that from a USB stick. Ask the shop."])
	if q.ram.ddr != q.board.ddr: out.append(["ram", true, "The board takes DDR%d and this is DDR%d. The notch sits in a different place, so it won’t go in." % [q.board.ddr, q.ram.ddr]])
	if not q.board.form in q["case"].forms: out.append(["board", true, "The board is too big for this case."])
	if q.cooler.mm > q["case"].cooler: out.append(["cooler", true, "The cooler is %d mm tall and the case has room for %d mm. The side panel wouldn’t close." % [q.cooler.mm, q["case"].cooler]])
	if q.cooler.keep < q.cpu.peak: out.append(["cooler", false, "Under full load the processor makes up to %d W of heat and this cooler handles about %d W. It works, but it gets hot and slows down." % [q.cpu.peak, q.cooler.keep]])
	if q.gpu.mm[0] > q["case"].gpu[0]: out.append(["gpu", true, "The card is %d mm long and the case has room for %d mm." % [q.gpu.mm[0], q["case"].gpu[0]]])
	if q.gpu.plug == "16" and not q.psu.hp: out.append(["psu", true, "The card needs a 16-pin plug and this power supply doesn’t have one."])
	var load: int = q.cpu.peak + q.gpu.watts + 75
	if load > q.psu.w: out.append(["psu", true, "At full load the PC can draw about %d W. This supply gives %d W, so the PC would switch off." % [load, q.psu.w]])
	elif load > q.psu.w * 0.85: out.append(["psu", false, "It works, but it’s tight: about %d W at full load." % load])
	return out


static func fits(b: Dictionary) -> bool: return not check(b).any(func(q): return q[1])


## Every build that can be put together, for the desktop checks: enough of them to use each part and each pairing of board and case.
static func samples() -> Array:
	return [READY.duplicate(),
		{"cpu": "cpuA", "board": "boardA", "ram": "ram", "cooler": "low", "gpu": "gpuA", "psu": "psuS", "case": "caseS"},
		{"cpu": "cpuD", "board": "boardD", "ram": "ram", "cooler": "twin", "gpu": "gpuD", "psu": "psuL", "case": "caseW"},
		{"cpu": "cpuF", "board": "boardF", "ram": "ramD4", "cooler": "tower", "gpu": "gpuA", "psu": "psuS", "case": "caseS"},
		{"cpu": "cpuG", "board": "boardF", "ram": "ramD4", "cooler": "tower", "gpu": "gpuC", "psu": "psuM", "case": "caseM"},
		{"cpu": "cpuC", "board": "boardC", "ram": "ram", "cooler": "tower", "gpu": "gpuC", "psu": "psuM", "case": "caseS"},
		{"cpu": "cpuI", "board": "boardH", "ram": "ram", "cooler": "twin", "gpu": "gpuA", "psu": "psuS", "case": "caseM"},
		{"cpu": "cpuC", "board": "boardG", "ram": "ramD4", "cooler": "tower", "gpu": "gpuC", "psu": "psuL", "case": "caseW"}]


## Sets every measure the models and the steps use.
static func apply(b: Dictionary) -> void:
	pick = b.duplicate(); var c: Dictionary = of("case"); var g: Dictionary = of("gpu"); var M := Models
	M.BOARD_LOW = 4.9 if atx() else 11.0
	M.X1 = c.x1; M.Y0 = c.y0; M.SHROUD = c.y0 + 9.2; M.PSU_AT.y = c.y0 + 4.6
	M.GPU_LEN = g.mm[0] / 10.0 - 0.5; M.GPU_DEEP = g.mm[1] / 10.0
	M.paint(c.style); M.unmake()
