class_name Parts
## Every part you can choose, and the rules for what fits. Power, size and socket follow real parts.
## Prices, scores and loudness are our own estimates. The names live in data/names.json.

const ROLES := ["cpu", "board", "ram", "cooler", "gpu", "psu", "case", "drive", "fan", "cables", "disk", "roof"]
const TITLES := {"cpu": "Processor", "board": "Motherboard", "ram": "Memory", "cooler": "Cooler", "gpu": "Graphics card", "psu": "Power supply", "case": "Case", "drive": "SSD", "fan": "Case fans", "cables": "Cable colours", "disk": "Second drive", "roof": "Roof fans"}
const SOCKETS := {"P": "sockP", "L": "sockL", "O": "sockO", "N": "sockN"}

const LIST := {
	"cpu": {
		"cpuB": {"socket": "P", "peak": 162, "igpu": true, "price": 330, "score": 13500, "cores": 8, "ghz": 5.0, "note": "8 cores and a big cache, made for games"},
		"cpuK": {"socket": "P", "peak": 88, "igpu": false, "price": 110, "score": 7000, "cores": 6, "ghz": 4.7, "note": "6 cores, a cheap way in"},
		"cpuA": {"socket": "P", "peak": 88, "igpu": true, "price": 150, "score": 8200, "cores": 6, "ghz": 5.1, "note": "6 cores, runs cool"},
		"cpuN": {"socket": "P", "peak": 88, "igpu": true, "price": 195, "score": 9200, "cores": 6, "ghz": 5.4, "note": "6 newer cores, cool and quick"},
		"cpuL": {"socket": "P", "peak": 88, "igpu": true, "price": 270, "score": 12000, "cores": 8, "ghz": 5.5, "note": "8 newer cores that sip power"},
		"cpuM": {"socket": "P", "peak": 162, "igpu": true, "price": 430, "score": 15500, "cores": 8, "ghz": 5.2, "note": "8 cores, about the best for games"},
		"cpuE": {"socket": "P", "peak": 230, "igpu": true, "price": 520, "score": 20000, "cores": 16, "ghz": 5.7, "note": "16 cores for heavy work"},
		"cpuP": {"socket": "P", "peak": 230, "igpu": true, "price": 650, "score": 22500, "cores": 16, "ghz": 5.7, "note": "16 cores with a big cache: work and games"},
		"cpuQ": {"socket": "L", "peak": 110, "igpu": true, "price": 105, "score": 4700, "cores": 4, "ghz": 4.7, "note": "4 cores, for office work and light games"},
		"cpuH": {"socket": "L", "peak": 148, "igpu": false, "price": 130, "score": 8300, "cores": 10, "ghz": 4.7, "note": "10 cores, good value"},
		"cpuC": {"socket": "L", "peak": 181, "igpu": true, "price": 200, "score": 11800, "cores": 14, "ghz": 5.3, "note": "14 cores, fast but warm"},
		"cpuD": {"socket": "L", "peak": 253, "igpu": true, "price": 300, "score": 15800, "cores": 20, "ghz": 5.6, "note": "20 cores, needs strong cooling"},
		"cpuR": {"socket": "L", "peak": 253, "igpu": true, "price": 420, "score": 18500, "cores": 24, "ghz": 6.0, "note": "24 cores, very hot when busy"},
		"cpuI": {"socket": "N", "peak": 159, "igpu": true, "price": 210, "score": 12300, "cores": 14, "ghz": 5.2, "note": "14 cores, newer socket"},
		"cpuJ": {"socket": "N", "peak": 250, "igpu": true, "price": 290, "score": 17000, "cores": 20, "ghz": 5.5, "note": "20 cores, newer socket"},
		"cpuS": {"socket": "N", "peak": 250, "igpu": true, "price": 540, "score": 20500, "cores": 24, "ghz": 5.7, "note": "24 cores, the biggest for this socket"},
		"cpuT": {"socket": "O", "peak": 88, "igpu": false, "price": 55, "score": 3400, "cores": 4, "ghz": 4.0, "note": "4 older cores, very cheap"},
		"cpuF": {"socket": "O", "peak": 76, "igpu": false, "price": 75, "score": 5600, "cores": 6, "ghz": 4.4, "note": "6 cores, older and cheap"},
		"cpuU": {"socket": "O", "peak": 88, "igpu": true, "price": 110, "score": 5200, "cores": 6, "ghz": 4.4, "note": "6 older cores with graphics built in"},
		"cpuG": {"socket": "O", "peak": 142, "igpu": false, "price": 230, "score": 9600, "cores": 8, "ghz": 4.5, "note": "8 cores, the best for games on an older board"},
		"cpuV": {"socket": "O", "peak": 142, "igpu": false, "price": 290, "score": 12500, "cores": 16, "ghz": 4.9, "note": "16 cores, the most an older board can take"},
	},
	"board": {
		"boardB": {"socket": "P", "form": "ATX", "ddr": 5, "fans": 4, "eps": 1, "price": 195, "look": "dark", "note": "Full size, more slots"},
		"boardJ": {"socket": "P", "form": "mATX", "ddr": 5, "fans": 3, "eps": 1, "price": 80, "look": "bare", "bios": ["cpuN", "cpuL", "cpuM", "cpuE", "cpuP"], "note": "Small and plain, does the job"},
		"boardA": {"socket": "P", "form": "mATX", "ddr": 5, "fans": 3, "eps": 1, "price": 115, "look": "dark", "bios": ["cpuN", "cpuL", "cpuM", "cpuE", "cpuP"], "note": "The smaller board size"},
		"boardK": {"socket": "P", "form": "ATX", "ddr": 5, "fans": 4, "eps": 2, "price": 190, "look": "white", "note": "Full size, in white"},
		"boardL": {"socket": "P", "form": "ATX", "ddr": 5, "fans": 4, "eps": 2, "price": 420, "look": "black", "note": "Strong power stages for the biggest processors"},
		"boardM": {"socket": "L", "form": "mATX", "ddr": 4, "fans": 3, "eps": 1, "price": 75, "look": "bare", "bios": ["cpuQ", "cpuH", "cpuC", "cpuD", "cpuR"], "note": "Cheap, and takes older DDR4 memory"},
		"boardC": {"socket": "L", "form": "mATX", "ddr": 5, "fans": 3, "eps": 1, "price": 110, "look": "silver", "bios": ["cpuQ", "cpuH", "cpuC", "cpuD", "cpuR"], "note": "The smaller board size"},
		"boardG": {"socket": "L", "form": "ATX", "ddr": 4, "fans": 4, "eps": 1, "price": 130, "look": "dark", "bios": ["cpuQ", "cpuH", "cpuC", "cpuD", "cpuR"], "note": "Full size, for DDR4 memory"},
		"boardD": {"socket": "L", "form": "ATX", "ddr": 5, "fans": 4, "eps": 2, "price": 190, "look": "silver", "bios": ["cpuQ", "cpuH", "cpuC", "cpuD", "cpuR"], "note": "Full size, for fast processors"},
		"boardI": {"socket": "N", "form": "mATX", "ddr": 5, "fans": 3, "eps": 1, "price": 145, "look": "dark", "note": "Newer socket, smaller board"},
		"boardH": {"socket": "N", "form": "ATX", "ddr": 5, "fans": 4, "eps": 2, "price": 250, "look": "dark", "note": "Newer socket, full size"},
		"boardN": {"socket": "N", "form": "ATX", "ddr": 5, "fans": 4, "eps": 2, "price": 310, "look": "white", "note": "Newer socket, full size, in white"},
		"boardP": {"socket": "O", "form": "mATX", "ddr": 4, "fans": 3, "eps": 1, "price": 60, "look": "bare", "note": "Older socket, the cheapest there is"},
		"boardF": {"socket": "O", "form": "mATX", "ddr": 4, "fans": 3, "eps": 1, "price": 95, "look": "silver", "note": "Older socket, cheaper DDR4 memory"},
		"boardO": {"socket": "O", "form": "ATX", "ddr": 4, "fans": 4, "eps": 1, "price": 120, "look": "dark", "note": "Older socket, full size"},
	},
	"ram": {
		"ram": {"ddr": 5, "gb": 32, "sticks": 2, "slow": 4800, "fast": 6000, "price": 100, "mm": 41, "lit": true, "skin": 0x2b3135, "note": "The usual size for a gaming PC"},
		"ramS": {"ddr": 5, "gb": 16, "sticks": 2, "slow": 4800, "fast": 5200, "price": 55, "mm": 32, "lit": false, "skin": 0x2b3135, "note": "Enough for light use"},
		"ramW": {"ddr": 5, "gb": 32, "sticks": 2, "slow": 4800, "fast": 6000, "price": 115, "mm": 41, "lit": true, "skin": 0xe4e2dc, "note": "White, with lights"},
		"ramR": {"ddr": 5, "gb": 32, "sticks": 2, "slow": 4800, "fast": 6400, "price": 130, "mm": 44, "lit": true, "skin": 0x7d1f1c, "note": "Fast, tall and red"},
		"ramF": {"ddr": 5, "gb": 32, "sticks": 2, "slow": 4800, "fast": 7200, "price": 155, "mm": 44, "lit": true, "skin": 0x8f979b, "note": "Very fast. The difference is small"},
		"ramB": {"ddr": 5, "gb": 64, "sticks": 2, "slow": 4800, "fast": 6000, "price": 195, "mm": 32, "lit": false, "skin": 0x2b3135, "note": "For video work and big projects"},
		"ramX": {"ddr": 5, "gb": 96, "sticks": 2, "slow": 4800, "fast": 5600, "price": 280, "mm": 32, "lit": false, "skin": 0x1c3a5a, "note": "More than games will ever use"},
		"ramD4S": {"ddr": 4, "gb": 16, "sticks": 2, "slow": 2666, "fast": 3200, "price": 35, "mm": 32, "lit": false, "skin": 0x2b3135, "note": "Older type, for light use"},
		"ramD4": {"ddr": 4, "gb": 32, "sticks": 2, "slow": 2666, "fast": 3600, "price": 65, "mm": 34, "lit": false, "skin": 0x2b3135, "note": "Older type, the usual size"},
		"ramD4R": {"ddr": 4, "gb": 32, "sticks": 2, "slow": 2666, "fast": 3600, "price": 80, "mm": 41, "lit": true, "skin": 0xe4e2dc, "note": "Older type, white with lights"},
		"ramD4B": {"ddr": 4, "gb": 64, "sticks": 2, "slow": 2666, "fast": 3200, "price": 125, "mm": 34, "lit": false, "skin": 0x1c3a5a, "note": "Older type, a lot of it"},
		"ramP": {"ddr": 5, "gb": 16, "sticks": 2, "slow": 4800, "fast": 4800, "price": 45, "mm": 31, "lit": false, "skin": 0x1f4a35, "style": "bare", "note": "Bare sticks, as in office PCs. They work just as well"},
		"ramG": {"ddr": 5, "gb": 32, "sticks": 2, "slow": 4800, "fast": 6000, "price": 125, "mm": 33, "lit": false, "skin": 0xb8925a, "style": "plain", "note": "Low and golden, fits under any cooler"},
		"ramT": {"ddr": 5, "gb": 48, "sticks": 2, "slow": 4800, "fast": 6400, "price": 175, "mm": 44, "lit": true, "skin": 0x16191b, "style": "fins", "note": "Tall fins with light in between"},
		"ramD4P": {"ddr": 4, "gb": 16, "sticks": 2, "slow": 2666, "fast": 2666, "price": 28, "mm": 31, "lit": false, "skin": 0x1f4a35, "style": "bare", "note": "Older type, bare and slow, but cheap"},
		"ramD4T": {"ddr": 4, "gb": 32, "sticks": 2, "slow": 2666, "fast": 4000, "price": 95, "mm": 44, "lit": true, "skin": 0x8f979b, "style": "fins", "note": "The older type at its fastest"},
	},
	"cooler": {
		"tower": {"kind": "air", "shape": "tower", "mm": 158, "keep": 185, "noise": 3, "db": 26, "price": 75, "skin": "silver", "lit": true, "note": "Tall, with one slow fan"},
		"old": {"kind": "air", "shape": "tower", "mm": 155, "keep": 150, "noise": 6, "db": 33, "price": 25, "skin": "silver", "lit": false, "note": "A cheap classic that still works"},
		"low": {"kind": "air", "shape": "low", "mm": 65, "keep": 105, "noise": 5, "db": 30, "price": 45, "skin": "silver", "lit": true, "note": "Low and flat, for modest processors"},
		"towerB": {"kind": "air", "shape": "tower", "mm": 160, "keep": 210, "noise": 2, "db": 24, "price": 70, "skin": "black", "lit": false, "note": "All black and very quiet"},
		"towerW": {"kind": "air", "shape": "tower", "mm": 157, "keep": 200, "noise": 5, "db": 31, "price": 45, "skin": "white", "lit": true, "note": "White, with lights"},
		"twinA": {"kind": "air", "shape": "twin", "mm": 157, "keep": 240, "noise": 5, "db": 32, "price": 50, "skin": "black", "lit": true, "note": "Two towers for little money"},
		"twin": {"kind": "air", "shape": "twin", "mm": 165, "keep": 255, "noise": 3, "db": 27, "price": 110, "skin": "silver", "lit": true, "note": "Two towers. Very strong, very tall"},
		"twinW": {"kind": "air", "shape": "twin", "mm": 162, "keep": 250, "noise": 4, "db": 29, "price": 95, "skin": "white", "lit": true, "note": "Two white towers"},
		"liquid": {"kind": "liquid", "shape": "liquid", "mm": 55, "keep": 255, "noise": 5, "db": 31, "price": 85, "rad": 240, "skin": "black", "lit": false, "note": "A pump, two hoses and a radiator in the roof"},
		"liquidW": {"kind": "liquid", "shape": "liquid", "mm": 55, "keep": 250, "noise": 5, "db": 32, "price": 115, "rad": 240, "skin": "white", "lit": true, "note": "White, with lights"},
		"liquid360": {"kind": "liquid", "shape": "liquid", "mm": 55, "keep": 320, "noise": 5, "db": 31, "price": 125, "rad": 360, "skin": "black", "lit": false, "note": "The strongest cooler here"},
		"liquid360L": {"kind": "liquid", "shape": "liquid", "mm": 55, "keep": 315, "noise": 6, "db": 34, "price": 180, "rad": 360, "skin": "black", "lit": true, "note": "Three lit fans in the roof"},
		"stock": {"kind": "air", "shape": "low", "style": "round", "mm": 60, "keep": 95, "noise": 7, "db": 36, "price": 12, "skin": "silver", "lit": false, "note": "Like the one in the box with cheap processors. Loud, but it does the job"},
		"towerC": {"kind": "air", "shape": "tower", "mm": 158, "keep": 205, "noise": 4, "db": 29, "price": 85, "skin": "copper", "lit": false, "note": "Copper from top to bottom"},
		"towerD": {"kind": "air", "shape": "tower", "both": true, "mm": 160, "keep": 230, "noise": 4, "db": 30, "price": 60, "skin": "black", "lit": true, "note": "One tower with a fan on each side: one pushes, one pulls"},
		"liquidV": {"kind": "liquid", "shape": "liquid", "face": true, "mm": 60, "keep": 325, "noise": 5, "db": 32, "price": 230, "rad": 360, "skin": "white", "lit": true, "note": "The pump has a small screen that shows the temperature"},
	},
	"gpu": {
		"gpuC": {"mm": [320, 55], "plug": "16", "watts": 300, "slots": 3, "fans": 3, "vram": 16, "score": 20000, "price": 780, "skin": "dark", "note": "Very fast, big and hungry"},
		"gpuH": {"mm": [242, 41], "plug": "8", "watts": 170, "slots": 2, "fans": 2, "vram": 12, "score": 8000, "price": 180, "skin": "silver", "note": "A few years old, still fine for most games"},
		"gpuG": {"mm": [204, 41], "plug": "8", "watts": 165, "slots": 2, "fans": 2, "vram": 8, "score": 8700, "price": 220, "skin": "red", "note": "Good value at normal screen sizes"},
		"gpuF": {"mm": [170, 41], "plug": "8", "watts": 115, "slots": 2, "fans": 1, "vram": 8, "score": 9000, "price": 250, "skin": "dark", "note": "Tiny, with one fan"},
		"gpuM": {"mm": [272, 45], "plug": "8", "watts": 190, "slots": 2, "fans": 2, "vram": 12, "score": 10500, "price": 260, "skin": "blue", "note": "A lot of memory for the price"},
		"gpuA": {"mm": [220, 41], "plug": "8", "watts": 145, "slots": 2, "fans": 2, "vram": 8, "score": 11000, "price": 300, "skin": "dark", "note": "Short, cool and quick enough"},
		"gpuE": {"mm": [240, 48], "plug": "8", "watts": 160, "slots": 3, "fans": 2, "vram": 16, "score": 12000, "price": 360, "skin": "red", "note": "Plenty of memory on a budget"},
		"gpuI": {"mm": [247, 41], "plug": "8", "watts": 180, "slots": 2, "fans": 2, "vram": 16, "score": 13200, "price": 430, "skin": "white", "note": "White, and strong for its size"},
		"gpuB": {"mm": [265, 50], "plug": "8x2", "watts": 220, "slots": 3, "fans": 2, "vram": 16, "score": 17000, "price": 550, "skin": "silver", "note": "Needs two power plugs"},
		"gpuK": {"mm": [245, 50], "plug": "16", "watts": 250, "slots": 3, "fans": 2, "vram": 12, "score": 16500, "price": 560, "skin": "dark", "note": "Fast in a short body"},
		"gpuJ": {"mm": [330, 62], "plug": "8x2", "watts": 304, "slots": 3, "fans": 3, "vram": 16, "score": 20500, "price": 680, "skin": "red", "note": "Big and fast, with two power plugs"},
		"gpuW": {"mm": [331, 55], "plug": "16", "watts": 300, "slots": 3, "fans": 3, "vram": 16, "score": 20200, "price": 830, "skin": "white", "note": "Very fast, and all white"},
		"gpuD": {"mm": [348, 68], "plug": "16", "watts": 360, "slots": 3, "fans": 3, "vram": 16, "score": 24000, "price": 1150, "skin": "gold", "note": "For the biggest screens"},
		"gpuL": {"mm": [336, 61], "plug": "16", "watts": 450, "slots": 3, "fans": 3, "vram": 24, "score": 26500, "price": 1600, "skin": "silver", "note": "The fastest of the last series"},
		"gpuX": {"mm": [357, 70], "plug": "16", "watts": 575, "slots": 3, "fans": 3, "vram": 32, "score": 32000, "price": 2300, "skin": "gold", "note": "The fastest there is. Measure your case first"},
	},
	"psu": {
		"psuM": {"w": 750, "hp": true, "modular": true, "pcie": 3, "eff": "Gold", "price": 95, "skin": "dark", "note": "Comfortable for most gaming PCs"},
		"psuT": {"w": 450, "hp": false, "modular": false, "pcie": 1, "eff": "Bronze", "price": 42, "skin": "dark", "note": "For small PCs"},
		"psuS": {"w": 550, "hp": false, "modular": false, "pcie": 2, "eff": "Bronze", "price": 55, "skin": "dark", "note": "Enough for modest parts"},
		"psuB": {"w": 650, "hp": false, "modular": false, "pcie": 2, "eff": "Bronze", "price": 65, "skin": "dark", "note": "Some room to spare"},
		"psuG": {"w": 650, "hp": true, "modular": true, "pcie": 2, "eff": "Gold", "price": 88, "skin": "dark", "note": "Wastes little and runs quietly"},
		"psuW": {"w": 750, "hp": true, "modular": true, "pcie": 3, "eff": "Gold", "price": 110, "skin": "white", "note": "The same power, in white"},
		"psuV": {"w": 850, "hp": true, "modular": true, "pcie": 3, "eff": "Gold", "price": 130, "skin": "dark", "note": "For big graphics cards"},
		"psuL": {"w": 1000, "hp": true, "modular": true, "pcie": 4, "eff": "Gold", "price": 175, "skin": "dark", "note": "For the biggest graphics cards"},
		"psuP": {"w": 1000, "hp": true, "modular": true, "pcie": 4, "eff": "Platinum", "price": 235, "skin": "white", "note": "Wastes the least, in white"},
		"psuX": {"w": 1200, "hp": true, "modular": true, "pcie": 4, "eff": "Platinum", "price": 290, "skin": "dark", "note": "More than almost anyone needs"},
	},
	"case": {
		"caseM": {"forms": ["ATX", "mATX"], "gpu": [390, 80], "cooler": 180, "front": 3, "big": 2, "roof": 2, "rad": 360, "x1": 25.0, "y0": -5.2, "style": "mesh", "shell": 0xdcd8ce, "inner": 0xc3c0b7, "open": 1.0, "price": 95, "note": "Mid tower with a mesh front"},
		"caseH": {"forms": ["ATX", "mATX"], "gpu": [360, 75], "cooler": 165, "front": 3, "big": 2, "roof": 2, "rad": 240, "x1": 24.0, "y0": -5.2, "style": "glass", "shell": 0x454e53, "inner": 0x5b656a, "open": 0.6, "price": 60, "note": "Cheap. The glass front lets in less air"},
		"caseS": {"forms": ["mATX"], "gpu": [345, 70], "cooler": 162, "front": 2, "big": 0, "roof": 2, "rad": 240, "x1": 21.0, "y0": 0.8, "style": "slats", "shell": 0xdcd8ce, "inner": 0xc3c0b7, "open": 0.85, "price": 70, "note": "Small. Takes the smaller boards only"},
		"caseT": {"forms": ["mATX"], "gpu": [345, 70], "cooler": 162, "front": 2, "big": 0, "roof": 2, "rad": 240, "x1": 21.0, "y0": 0.8, "style": "slats", "shell": 0x454e53, "inner": 0x5b656a, "open": 0.85, "price": 70, "note": "The small one, in black"},
		"caseR": {"forms": ["ATX", "mATX"], "gpu": [380, 75], "cooler": 175, "front": 3, "big": 2, "roof": 2, "rad": 360, "x1": 25.0, "y0": -5.2, "style": "grid", "shell": 0x343b40, "inner": 0x4a5358, "open": 1.0, "price": 85, "note": "Big holes, lots of air"},
		"caseP": {"forms": ["mATX"], "gpu": [345, 70], "cooler": 165, "front": 2, "big": 2, "roof": 2, "rad": 240, "x1": 21.5, "y0": 0.8, "style": "mesh", "shell": 0xe0a9b4, "inner": 0xd9c3c4, "open": 0.95, "price": 85, "note": "Small, with a mesh front, in pink"},
		"caseK": {"forms": ["ATX", "mATX"], "gpu": [390, 80], "cooler": 180, "front": 3, "big": 2, "roof": 2, "rad": 360, "x1": 25.0, "y0": -5.2, "style": "mesh", "shell": 0x343a3e, "inner": 0x5b656a, "open": 1.0, "price": 95, "note": "Mid tower with a mesh front, in black"},
		"caseC": {"forms": ["ATX", "mATX"], "gpu": [365, 75], "cooler": 170, "front": 3, "big": 2, "roof": 2, "rad": 360, "x1": 24.5, "y0": -5.2, "style": "bars", "shell": 0x7d8a74, "inner": 0xa9b09f, "open": 0.9, "price": 105, "note": "Tall bars at the front, in green"},
		"caseQ": {"forms": ["ATX", "mATX"], "gpu": [365, 75], "cooler": 168, "front": 3, "big": 2, "roof": 2, "rad": 240, "x1": 24.5, "y0": -5.2, "style": "solid", "shell": 0x3a4146, "inner": 0x4f595e, "open": 0.55, "price": 115, "note": "Closed front. Quiet, but warmer inside"},
		"caseG": {"forms": ["ATX", "mATX"], "gpu": [375, 75], "cooler": 167, "front": 3, "big": 2, "roof": 2, "rad": 360, "x1": 25.0, "y0": -5.2, "style": "glass", "shell": 0xdcd8ce, "inner": 0xc3c0b7, "open": 0.65, "price": 130, "note": "Glass at the front too, to show off lit fans"},
		"caseW": {"forms": ["ATX", "mATX"], "gpu": [355, 75], "cooler": 170, "front": 3, "big": 2, "roof": 2, "rad": 240, "x1": 24.0, "y0": -5.2, "style": "wood", "shell": 0x454e53, "inner": 0x5b656a, "open": 0.85, "price": 130, "note": "Dark, with wooden slats at the front"},
		"caseN": {"forms": ["ATX", "mATX"], "gpu": [355, 75], "cooler": 170, "front": 3, "big": 2, "roof": 2, "rad": 240, "x1": 24.0, "y0": -5.2, "style": "wood", "shell": 0xdcd8ce, "inner": 0xc3c0b7, "open": 0.85, "price": 130, "note": "Light, with wooden slats at the front"},
		"caseO": {"forms": ["mATX"], "gpu": [300, 60], "cooler": 155, "front": 1, "big": 0, "roof": 0, "rad": 0, "x1": 20.0, "y0": 0.8, "style": "office", "shell": 0x2f3437, "inner": 0x8d9496, "open": 0.6, "price": 35, "note": "A plain office box. One fan at the front and a closed roof"},
		"caseY": {"forms": ["mATX"], "gpu": [345, 70], "cooler": 165, "front": 2, "big": 2, "roof": 2, "rad": 240, "x1": 22.0, "y0": 0.8, "style": "honey", "extra": "handles", "shell": 0xd9a52b, "inner": 0x3a4043, "open": 0.95, "price": 90, "note": "Small, with two handles to carry it to a friend"},
		"caseB": {"forms": ["ATX", "mATX"], "gpu": [370, 75], "cooler": 168, "front": 3, "big": 0, "roof": 2, "rad": 240, "x1": 24.5, "y0": -5.2, "style": "rings", "shell": 0x2b3034, "inner": 0x4f595e, "open": 0.9, "price": 75, "note": "Three round openings, made for 120 mm fans"},
		"caseF": {"forms": ["ATX", "mATX"], "gpu": [375, 75], "cooler": 172, "front": 3, "big": 2, "roof": 2, "rad": 360, "x1": 24.5, "y0": -5.2, "style": "cloth", "extra": "feet", "shell": 0xb9bcb8, "inner": 0xa3a7a4, "open": 0.7, "price": 125, "note": "Cloth at the front and wooden feet. Looks like furniture"},
		"caseD": {"forms": ["ATX", "mATX"], "gpu": [380, 80], "cooler": 175, "front": 3, "big": 2, "roof": 2, "rad": 360, "x1": 25.0, "y0": -5.2, "style": "wave", "shell": 0x274a63, "inner": 0x5d7382, "open": 0.9, "price": 110, "note": "Blue, with fins that run in a wave"},
		"caseL": {"forms": ["ATX", "mATX"], "gpu": [430, 90], "cooler": 185, "front": 3, "big": 3, "roof": 2, "rad": 360, "x1": 29.0, "y0": -9.2, "style": "honey", "shell": 0x22272a, "inner": 0x454e53, "open": 1.0, "price": 190, "note": "A big tower. Everything fits, even three 140 mm fans"},
	},
	"drive": {
		"drive": {"tb": 1.0, "mbs": 7000, "kind": "nvme", "price": 85, "note": "Fast, with room for a few big games"},
		"driveS": {"tb": 0.5, "mbs": 3500, "kind": "nvme", "price": 40, "note": "Windows and one or two games"},
		"driveC": {"tb": 1.0, "mbs": 3500, "kind": "nvme", "price": 60, "note": "Slower on paper, hard to notice"},
		"driveD": {"tb": 2.0, "mbs": 5000, "kind": "nvme", "price": 115, "note": "Plenty of room for the money"},
		"drive2": {"tb": 2.0, "mbs": 7300, "kind": "nvme", "price": 150, "note": "Fast, with plenty of room"},
		"driveB": {"tb": 4.0, "mbs": 7000, "kind": "nvme", "price": 290, "note": "For a whole library of games"},
		"driveG": {"tb": 2.0, "mbs": 14000, "kind": "nvme", "price": 260, "note": "The fastest. Runs warm, and few programs use it"},
		"driveP": {"tb": 0.25, "mbs": 2400, "kind": "nvme", "price": 25, "pcb": 0x1f4a35, "label": 0xe9e6dc, "note": "Windows and little else"},
		"driveA": {"tb": 0.5, "mbs": 5000, "kind": "nvme", "price": 48, "pcb": 0x1d2023, "label": 0x3a78b5, "note": "Small, but quick"},
		"driveE": {"tb": 1.0, "mbs": 5000, "kind": "nvme", "price": 68, "pcb": 0x1f4a35, "label": 0x6fae5a, "note": "Good speed at a fair price"},
		"driveF": {"tb": 1.0, "mbs": 7400, "kind": "nvme", "price": 98, "pcb": 0x1d2023, "label": 0x23282c, "note": "As fast as most PCs can use"},
		"driveH": {"tb": 1.0, "mbs": 10000, "kind": "nvme", "price": 135, "pcb": 0x1d2023, "label": 0xd8573a, "note": "Newer and faster, but you won’t notice it in games"},
		"driveI": {"tb": 2.0, "mbs": 3500, "kind": "nvme", "price": 98, "pcb": 0x1f4a35, "label": 0xe9e6dc, "note": "Two cheap terabytes"},
		"driveJ": {"tb": 2.0, "mbs": 10000, "kind": "nvme", "price": 195, "pcb": 0x1d2023, "label": 0xd8573a, "note": "For moving very big files every day"},
		"driveK": {"tb": 4.0, "mbs": 5000, "kind": "nvme", "price": 235, "pcb": 0x1f4a35, "label": 0x6fae5a, "note": "Four terabytes at a sensible speed"},
		"driveL": {"tb": 8.0, "mbs": 7000, "kind": "nvme", "price": 720, "pcb": 0x1d2023, "label": 0xc9a86a, "note": "Every game you ever bought"},
	},
	"fan": {
		"fan": {"price": 15, "air": 50, "noise": 4, "cfm": 56, "db": 28, "frame": 0x1e2326, "blade": 0x2b3236, "hub": 0xf0552f, "lit": true, "note": "Quiet, with a ring of light"},
		"fanV": {"price": 4, "air": 34, "noise": 7, "cfm": 38, "db": 33, "frame": 0x2b2f31, "blade": 0x4a5054, "hub": 0x9aa3a6, "lit": false, "note": "As cheap as they come, and you hear it"},
		"fanB": {"price": 7, "air": 50, "noise": 5, "cfm": 56, "db": 31, "frame": 0x16191b, "blade": 0x1f2427, "hub": 0x5b6266, "lit": false, "note": "Black and simple"},
		"fanF": {"price": 10, "air": 68, "noise": 9, "cfm": 77, "db": 40, "frame": 0x16191b, "blade": 0x7d1f1c, "hub": 0xf0552f, "lit": false, "note": "Moves the most air, and makes the most noise"},
		"fanD": {"price": 14, "air": 52, "noise": 5, "cfm": 58, "db": 30, "frame": 0xe4e2dc, "blade": 0xd6d4ce, "hub": 0xb9bdbd, "lit": false, "note": "White, no lights"},
		"fanR": {"price": 20, "air": 54, "noise": 5, "cfm": 61, "db": 32, "frame": 0xe4e2dc, "blade": 0xf0eee8, "hub": 0x8fd8ff, "lit": true, "note": "White, with a ring of light"},
		"fanG": {"price": 22, "air": 57, "noise": 6, "cfm": 64, "db": 33, "frame": 0x16191b, "blade": 0x3a4247, "hub": 0x8fd8ff, "lit": true, "note": "Black, with a ring of light"},
		"fanS": {"price": 22, "air": 46, "noise": 1, "cfm": 52, "db": 18, "frame": 0x16191b, "blade": 0x1b1f22, "hub": 0x343b40, "lit": false, "note": "You won’t hear this one"},
		"fanN": {"price": 29, "air": 60, "noise": 2, "cfm": 66, "db": 23, "frame": 0xcdb79a, "blade": 0x6b4a3a, "hub": 0x6b4a3a, "lit": false, "note": "Brown, dear and very good"},
		"fanT": {"price": 16, "air": 38, "noise": 6, "cfm": 42, "db": 33, "size": 120, "slim": true, "frame": 0x16191b, "blade": 0x2b3236, "hub": 0x5b6266, "lit": false, "note": "Only 15 mm thick, so a card can be 10 mm longer"},
		"fanU": {"price": 27, "air": 43, "noise": 4, "cfm": 48, "db": 27, "size": 120, "slim": true, "frame": 0xcdb79a, "blade": 0x6b4a3a, "hub": 0x6b4a3a, "lit": false, "note": "15 mm thick, brown and quiet"},
		"fanQ": {"price": 24, "air": 52, "noise": 5, "cfm": 58, "db": 31, "look": "frame", "frame": 0x16191b, "blade": 0x23292d, "hub": 0x8fd8ff, "lit": true, "note": "A square of light around the frame"},
		"fanL": {"price": 18, "air": 48, "noise": 6, "cfm": 54, "db": 33, "look": "blades", "frame": 0x16191b, "blade": 0xd9dedd, "hub": 0x343b40, "lit": true, "note": "The blades themselves light up"},
		"fanM": {"price": 32, "air": 50, "noise": 5, "cfm": 56, "db": 31, "look": "mirror", "frame": 0x16191b, "blade": 0x1b1f22, "hub": 0x101214, "lit": true, "note": "Rings of light that seem to go on forever"},
		"fanX": {"price": 12, "air": 72, "noise": 5, "cfm": 81, "db": 31, "size": 140, "frame": 0x16191b, "blade": 0x1f2427, "hub": 0x5b6266, "lit": false, "note": "140 mm: more air at the same loudness"},
		"fanH": {"price": 25, "air": 66, "noise": 2, "cfm": 74, "db": 22, "size": 140, "frame": 0x16191b, "blade": 0x1b1f22, "hub": 0x343b40, "lit": false, "note": "140 mm and very quiet"},
		"fanZ": {"price": 31, "air": 76, "noise": 3, "cfm": 86, "db": 25, "size": 140, "frame": 0xcdb79a, "blade": 0x6b4a3a, "hub": 0x6b4a3a, "lit": false, "note": "140 mm, brown, and hard to beat"},
		"fanW": {"price": 28, "air": 70, "noise": 5, "cfm": 78, "db": 32, "size": 140, "frame": 0xe4e2dc, "blade": 0xf0eee8, "hub": 0x8fd8ff, "lit": true, "note": "140 mm, white, with a ring of light"},
	},
	"cables": {
		"cabK": {"price": 0, "tint": 0x23292d, "tint2": 0xf0552f, "note": "In the box with the power supply"},
		"cabA": {"price": 0, "tint": 0x1b1f22, "tint2": 0x1b1f22, "note": "In the box with the power supply"},
		"cabW": {"price": 35, "tint": 0xe2e0da, "tint2": 0xe2e0da, "note": "A sleeved set in white"},
		"cabG": {"price": 35, "tint": 0xe2e0da, "tint2": 0x7d8488, "note": "A sleeved set in white and grey"},
		"cabR": {"price": 35, "tint": 0x1f2427, "tint2": 0xb3201c, "note": "A sleeved set in black and red"},
		"cabB": {"price": 35, "tint": 0x1d3f77, "tint2": 0x8fc4ea, "note": "A sleeved set in two blues"},
		"cabP": {"price": 38, "tint": 0xd98fa6, "tint2": 0xf2e3e6, "note": "A sleeved set in pink and white"},
		"cabV": {"price": 38, "tint": 0x4b2f7c, "tint2": 0x2fb7a6, "note": "A sleeved set in purple and green"},
		"cabO": {"price": 35, "tint": 0x1f2427, "tint2": 0xe08a24, "note": "A sleeved set in black and orange"},
		"cabL": {"price": 35, "tint": 0x1f2427, "tint2": 0x86c23a, "note": "A sleeved set in black and lime"},
		"cabT": {"price": 38, "tint": 0x2b9c9c, "tint2": 0xe2e0da, "note": "A sleeved set in turquoise and white"},
		"cabY": {"price": 42, "tint": 0x1b1f22, "tint2": 0xc9a86a, "note": "A sleeved set in black and gold"},
		"cabS": {"price": 38, "tint": 0x8d9598, "tint2": 0xc9cdcd, "note": "A sleeved set in two greys"},
		"cabD": {"price": 38, "tint": 0x7a1f1c, "tint2": 0xe2e0da, "note": "A sleeved set in dark red and white"},
	},
	"disk": { # an extra drive on its own two cables, or none
		"none": {"kind": "none", "tb": 0, "mbs": 0, "price": 0, "note": "The SSD on the board is enough for most people"},
		"diskA": {"kind": "ssd", "tb": 0.5, "mbs": 540, "price": 38, "note": "A cheap place for a few more games"},
		"diskB": {"kind": "ssd", "tb": 1.0, "mbs": 550, "price": 62, "note": "Room for more games, a bit slower to load than the first drive"},
		"diskC": {"kind": "ssd", "tb": 2.0, "mbs": 560, "price": 112, "note": "A lot of games, and it makes no sound"},
		"diskD": {"kind": "ssd", "tb": 4.0, "mbs": 560, "price": 235, "note": "A whole library that loads quickly"},
		"diskE": {"kind": "hdd", "tb": 2.0, "mbs": 210, "price": 62, "note": "For photos and films. Too slow for new games"},
		"diskF": {"kind": "hdd", "tb": 4.0, "mbs": 190, "price": 92, "note": "The most room for your money. You can hear it work"},
		"diskG": {"kind": "hdd", "tb": 8.0, "mbs": 230, "price": 165, "note": "For big collections and backups"},
	},
	"roof": { # like: which of the fans above they are, n: how many
		"open": {"like": "", "n": 0, "price": 0, "note": "The front and back fans are enough for most PCs"},
		"roofA": {"like": "fanV", "n": 1, "price": 5, "note": "One cheap fan to help the warm air out"},
		"roofB": {"like": "fanB", "n": 2, "price": 13, "note": "Two plain black ones"},
		"roofD": {"like": "fanD", "n": 2, "price": 26, "note": "Two in white, no lights"},
		"roofG": {"like": "fanG", "n": 2, "price": 42, "note": "Two with a ring of light"},
		"roofS": {"like": "fanS", "n": 2, "price": 43, "note": "Two that you won’t hear"},
	},
}
const READY := {"cpu": "cpuB", "board": "boardB", "ram": "ram", "cooler": "tower", "gpu": "gpuC", "psu": "psuM", "case": "caseM", "drive": "drive", "fan": "fan", "cables": "cabK", "disk": "none", "roof": "open"}

static var pick := READY.duplicate()


## A saved PC from an older version may miss a role or name a part that is gone.
static func whole(b: Dictionary) -> Dictionary:
	var o := READY.duplicate()
	for r in ROLES: if LIST[r].has(b.get(r)): o[r] = b[r]
	return o


## The guide price of one part, or of a whole PC when given a build.
static func price(what: Variant, id := "") -> int:
	if what is String: return LIST[what][id].price
	var sum := 0
	for r in ROLES: sum += LIST[r][what[r]].price * (fans_in(what) if r == "fan" else 1)
	return sum

static func cost(b: Dictionary) -> int: return price(b)
static func score(b: Dictionary) -> int: return Perf.of(b).score
static func fans_in(b: Dictionary) -> int: return fronts(b) + 1
## How many of these fans go in at the front: three of 120 mm or two of 140 mm need about the same height.
static func fronts(b: Dictionary) -> int:
	var c: Dictionary = LIST["case"].get(b.get("case", ""), {}); var wide: bool = LIST.fan.get(b.get("fan", ""), {}).get("size", 120) == 140
	return c.get("big", 0) if wide and c.get("big", 0) > 0 else c.get("front", 2)
static func shape() -> String: return of("cooler").shape
static func disk() -> String: return of("disk").kind ## none, ssd or hdd
static func liquid() -> bool: return shape() == "liquid"

static func of(role: String) -> Dictionary: return LIST[role][pick[role]]
static func socket() -> String: return of("board").socket
static func atx() -> bool: return of("board").form == "ATX"

## The board has flat contacts and a frame (true), or the processor itself has pins (false).
static func framed() -> bool: return socket() != "O"
## Bare holes with a plate behind the board, or a plate and clips that come with the board.
static func own_plate() -> bool: return socket() in ["P", "O"]


static func socket_name(s: String) -> String: return Models.name_of(SOCKETS[s])[1]


## The two or three things that tell one part from another, for lists.
static func spec(role: String, id: String) -> String:
	var q: Dictionary = LIST[role][id]
	match role:
		"cpu": return "Socket %s  ·  %d cores  ·  up to %d W" % [socket_name(q.socket), q.cores, q.peak]
		"board": return "Socket %s  ·  %s  ·  DDR%d memory" % [socket_name(q.socket), q.form, q.ddr]
		"ram": return "DDR%d-%d  ·  2 sticks, %d GB together" % [q.ddr, q.fast, q.gb]
		"cooler": return ("%d mm radiator" % q.rad if q.has("rad") else "%d mm tall" % q.mm) + "  ·  handles about %d W" % q.keep
		"gpu": return "%d GB  ·  %d mm long  ·  %d W" % [q.vram, q.mm[0], q.watts]
		"psu": return "%d W  ·  %s  ·  %s" % [q.w, q.eff, "loose cables" if q.modular else "fixed cables"]
		"case": return "%s  ·  cards up to %d mm" % [" and ".join(PackedStringArray(q.forms)), q.gpu[0]]
		"drive": return "%s  ·  reads %d MB/s" % [_room(q.tb), q.mbs]
		"roof": return "Leave the roof open" if q.n == 0 else "%d × 120 mm  ·  %d dB" % [q.n, LIST.fan[q.like].db]
		"disk": return "Leave it out" if id == "none" else "%s  ·  %s" % ["SATA SSD" if q.kind == "ssd" else "Hard drive", _room(q.tb)]
		"fan": return "%d mm%s  ·  %d dB%s" % [q.get("size", 120), ", slim" if q.get("slim", false) else "", q.db, "  ·  lights" if q.lit else ""]
	return q.note


static func _room(tb: float) -> String: return "%d TB" % tb if tb >= 1.0 else "%d GB" % (tb * 1000)
const PLUGS := {"8": "one 8-pin", "8x2": "two 8-pin", "16": "one 16-pin"}


## Everything a shop would print on the box: [what, how much].
static func facts(role: String, id: String) -> Array:
	var q: Dictionary = LIST[role][id]
	match role:
		"cpu": return [["Socket", socket_name(q.socket)], ["Cores", str(q.cores)], ["Top speed", "%.1f GHz" % q.ghz], ["Heat at full load", "up to %d W" % q.peak], ["Picture without a graphics card", "yes" if q.igpu else "no"]]
		"board": return [["Socket", socket_name(q.socket)], ["Size", "%s, %s cm" % [q.form, "30.5 × 24.4" if q.form == "ATX" else "24.4 × 24.4"]], ["Memory", "DDR%d, 4 slots" % q.ddr], ["Plugs for case fans", str(q.fans)]]
		"ram": return [["Type", "DDR%d" % q.ddr], ["Size", "%d GB, 2 sticks of %d" % [q.gb, q.gb / 2]], ["Speed on the box", "%d MT/s" % q.fast], ["Speed before you set it", "%d MT/s" % q.slow], ["Height", "%d mm" % q.mm], ["Lights", "yes" if q.lit else "no"]]
		"cooler": return ([["Radiator", "%d mm, goes in the roof" % q.rad]] if q.has("rad") else [["Height", "%d mm" % q.mm]]) + [["Handles about", "%d W" % q.keep], ["Loudness", "%d dB" % q.db], ["Lights", "yes" if q.lit else "no"]]
		"gpu": return [["Memory", "%d GB" % q.vram], ["Length", "%d mm" % q.mm[0]], ["Thickness", "%d mm, %d slots" % [q.mm[1], q.slots]], ["Power", "%d W" % q.watts], ["Power plugs", PLUGS[q.plug]]]
		"psu": return [["Power", "%d W" % q.w], ["Rating", "%s: %s" % [q.eff, {"Bronze": "about 85% reaches the PC", "Gold": "about 90% reaches the PC", "Platinum": "about 92% reaches the PC"}[q.eff]]], ["8-pin graphics plugs", str(q.pcie)], ["16-pin graphics plug", "yes" if q.hp else "no"], ["Cables", "you plug in the ones you need" if q.modular else "all fixed on"]]
		"case": return [["Boards", " and ".join(PackedStringArray(q.forms))], ["Longest graphics card", "%d mm" % q.gpu[0]], ["Tallest cooler", "%d mm" % q.cooler], ["Radiator in the roof", "up to %d mm" % q.rad if q.rad > 0 else "no place for one"], ["Fans in the roof", "up to %d" % q.roof if q.roof > 0 else "no place for any"], ["Fans at the front", "%d of 120 mm%s" % [q.front, " or %d of 140 mm" % q.big if q.big > 0 else ""]], ["Fans at the back", "1 of 120 mm"]]
		"drive": return [["Room", _room(q.tb)], ["Reads", "%d MB/s" % q.mbs], ["Kind", "M.2, straight on the board"]]
		"roof": return [["Fans", str(q.n)]] + ([] if q.n == 0 else facts("fan", q.like)) + [["Goes with a radiator", "yes" if q.n == 0 else "no, it needs the same place"]]
		"disk": return [] if id == "none" else [["Kind", "SATA SSD, 2.5 inch" if q.kind == "ssd" else "hard drive with spinning discs, 3.5 inch"], ["Room", _room(q.tb)], ["Reads", "%d MB/s" % q.mbs], ["Cables", "one for power, one for data"], ["Place", "behind the board" if q.kind == "ssd" else "under the power supply’s cover"]]
		"fan": return [["Size", "%d mm, %d mm thick" % [q.get("size", 120), 15 if q.get("slim", false) else 25]]] + ([["At the back", "a 120 mm one from the same series"]] if q.get("size", 120) == 140 else []) + [["Air", "%d CFM" % q.cfm], ["Loudness", "%d dB" % q.db], ["Lights", "yes" if q.lit else "no"]]
	return []


## How a part compares with the best of its kind: [what, 0 to 1, in words]. The first one sorts the list.
static func bars(role: String, id: String) -> Array:
	var q: Dictionary = LIST[role][id]
	match role:
		"cpu", "gpu": return [["Benchmark", q.score / _most(role, "score"), _dots(q.score)]]
		"ram": return [["Speed", q.fast / _most(role, "fast"), "%d MT/s" % q.fast], ["Size", q.gb / _most(role, "gb"), "%d GB" % q.gb]]
		"cooler": return [["Cooling", q.keep / _most(role, "keep"), "%d W" % q.keep], ["Quiet", 1.0 - (q.noise - 1) / 10.0, "%d dB" % q.db]]
		"psu": return [["Power", q.w / _most(role, "w"), "%d W" % q.w]]
		"case": return [["Air", q.open, "open" if q.open > 0.9 else "good" if q.open > 0.75 else "a bit closed in"]]
		"drive": return [["Speed", q.mbs / _most(role, "mbs"), "%d MB/s" % q.mbs], ["Room", q.tb / _most(role, "tb"), _room(q.tb)]]
		"roof": return [] if q.n == 0 else [["Air", q.n * LIST.fan[q.like].air / 140.0, "%d CFM each" % LIST.fan[q.like].cfm], bars("fan", q.like)[1]]
		"disk": return [] if id == "none" else [["Room", q.tb / _most(role, "tb"), _room(q.tb)], ["Speed", q.mbs / _most(role, "mbs"), "%d MB/s" % q.mbs]]
		"fan": return [["Air", q.air / _most(role, "air"), "%d CFM" % q.cfm], ["Quiet", 1.0 - (q.noise - 1) / 10.0, "%d dB" % q.db]]
	return []


static func _most(role: String, key: String) -> float: return LIST[role].values().reduce(func(m, q): return maxf(m, q[key]), 1.0)
static func _dots(n: int) -> String: return str(n) if n < 1000 else "%d,%03d" % [n / 1000, n % 1000]


## What does not go together: [role it is shown at, true when it can't be built, why].
static func check(b: Dictionary) -> Array:
	var out := []; var q := {}
	for r in ROLES: q[r] = LIST[r][b[r]]
	if q.cpu.socket != q.board.socket: out.append(["cpu", true, "This processor needs a different socket from the one on this board. Forcing it in bends the pins."])
	elif b.cpu in q.board.get("bios", []): out.append(["board", false, "This board is older than the processor and may need a firmware update first. It can do that from a USB stick. Ask the shop."])
	if q.ram.ddr != q.board.ddr: out.append(["ram", true, "The board takes DDR%d and this is DDR%d. The notch sits in a different place, so it won’t go in." % [q.board.ddr, q.ram.ddr]])
	if not q.board.form in q["case"].forms: out.append(["board", true, "The board is too big for this case."])
	if q.fan.get("size", 120) == 140 and q["case"].big == 0: out.append(["fan", true, "These fans are 140 mm wide and the front of this case only has places for 120 mm."])
	if q.roof.n > q["case"].roof: out.append(["roof", true, "The roof of this case is closed. There is no place for fans."])
	if q.cooler.has("rad") and q["case"].rad == 0: out.append(["cooler", true, "This case has no place for a radiator."])
	elif q.cooler.get("rad", 0) > q["case"].rad: out.append(["cooler", true, "The radiator is %d mm long and the roof of this case takes %d mm." % [q.cooler.rad, q["case"].rad]])
	if q.cooler.has("rad") and q.roof.n > 0: out.append(["roof", true, "The radiator hangs in the roof, so there is no room for more fans there."])
	if q.cooler.mm > q["case"].cooler: out.append(["cooler", true, "The cooler is %d mm tall and the case has room for %d mm. The side panel wouldn’t close." % [q.cooler.mm, q["case"].cooler]])
	if q.cooler.keep < q.cpu.peak: out.append(["cooler", false, "Under full load the processor makes up to %d W of heat and this cooler handles about %d W. It works, but it gets hot and slows down." % [q.cpu.peak, q.cooler.keep]])
	var long: int = q["case"].gpu[0] + (10 if q.fan.get("slim", false) else 0) # slim fans leave a little more room
	if q.gpu.mm[0] > long: out.append(["gpu", true, "The card is %d mm long and the case has room for %d mm." % [q.gpu.mm[0], long]])
	if q.gpu.mm[1] > q["case"].gpu[1]: out.append(["gpu", true, "The card is %d mm thick and the case has room for %d mm." % [q.gpu.mm[1], q["case"].gpu[1]]])
	if q.gpu.plug == "8x2" and q.psu.pcie < 2: out.append(["psu", true, "The card needs two 8-pin plugs and this power supply has one."])
	if q.gpu.plug == "16" and not q.psu.hp: out.append(["psu", true, "The card needs a 16-pin plug and this power supply doesn’t have one."])
	var load: int = q.cpu.peak + q.gpu.watts + 75
	if load > q.psu.w: out.append(["psu", true, "At full load the PC can draw about %d W. This supply gives %d W, so the PC would switch off." % [load, q.psu.w]])
	elif load > q.psu.w * 0.85: out.append(["psu", false, "It works, but it’s tight: about %d W at full load." % load])
	if not q.cpu.igpu and q.gpu.is_empty(): out.append(["gpu", true, "This processor has no graphics of its own, so without a graphics card there is no picture."])
	return out


static func fits(b: Dictionary) -> bool: return not check(b).any(func(q): return q[1])


## Builds that fit, for the desktop checks. Together they use every part once.
static func samples() -> Array:
	var out := [READY.duplicate(),
		{"cpu": "cpuA", "board": "boardA", "ram": "ram", "cooler": "low", "gpu": "gpuA", "psu": "psuS", "case": "caseS"},
		{"cpu": "cpuD", "board": "boardD", "ram": "ram", "cooler": "twin", "gpu": "gpuD", "psu": "psuL", "case": "caseM"},
		{"cpu": "cpuF", "board": "boardF", "ram": "ramD4", "cooler": "tower", "gpu": "gpuA", "psu": "psuS", "case": "caseS"},
		{"cpu": "cpuG", "board": "boardF", "ram": "ramD4", "cooler": "tower", "gpu": "gpuC", "psu": "psuM", "case": "caseM"},
		{"cpu": "cpuC", "board": "boardC", "ram": "ram", "cooler": "tower", "gpu": "gpuC", "psu": "psuM", "case": "caseS"},
		{"cpu": "cpuI", "board": "boardH", "ram": "ram", "cooler": "twin", "gpu": "gpuA", "psu": "psuS", "case": "caseM"},
		{"cpu": "cpuC", "board": "boardG", "ram": "ramD4", "cooler": "tower", "gpu": "gpuC", "psu": "psuL", "case": "caseW"}].map(whole)
	var used := {}
	for b in out: for r in b: used[b[r]] = true
	var dry := 0; var turn := 0
	while dry < 8: # each further build takes as many parts nobody has used yet as will go together
		var b: Dictionary = out[turn % 8].duplicate(); var fresh := 0; turn += 1
		for r in ["case", "board", "cpu", "ram", "gpu", "psu", "cooler", "drive", "fan", "cables", "disk", "roof"]:
			for id in LIST[r]:
				if used.has(id): continue
				var t := b.duplicate(); t[r] = id
				if r == "board": # the processor and the memory go with the board
					for q in ["cpu", "ram"]:
						var ok: Array = LIST[q].keys().filter(func(w): return LIST[q][w].get("socket", LIST[r][id].socket) == LIST[r][id].socket and LIST[q][w].get("ddr", LIST[r][id].ddr) == LIST[r][id].ddr)
						var new := ok.filter(func(w): return not used.has(w)); t[q] = (new if not new.is_empty() else ok)[0]
				if fits(t): b = t; break
		for r in b:
			if not used.has(b[r]): used[b[r]] = true; fresh += 1
		dry = 0 if fresh > 0 else dry + 1
		if fresh > 0: out.append(b)
	return out


## Sets every measure the models and the steps use.
static func apply(b: Dictionary) -> void:
	pick = b.duplicate(); var c: Dictionary = of("case"); var g: Dictionary = of("gpu"); var M := Models
	M.BOARD_LOW = 4.9 if atx() else 11.0
	M.X1 = c.x1; M.Y0 = c.y0; M.SHROUD = c.y0 + 9.2; M.PSU_AT.y = c.y0 + 4.6
	M.GPU_LEN = g.mm[0] / 10.0 - 0.5; M.GPU_DEEP = g.mm[1] / 10.0
	M.paint(c); M.unmake()
