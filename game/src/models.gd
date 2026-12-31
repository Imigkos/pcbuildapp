class_name Models
## Every part, built from code. One unit is one centimetre. x runs from the back of the PC to the front,
## y is up, z comes out of the open side towards the player.

const B := Vector3(-6.3, 20.15, -8.7) ## centre and surface of the motherboard
const BOARD_LOW := 4.9
const BOARD_TOP := 35.4
const SOCKET := Vector3(-9, 26.6, -7.95)
const SLOTS: Array[float] = [-1.75, -0.55, 0.65, 1.85]
const SLOT_Y := 26.6
const GPU_AT := Vector3(-19.4, 17.4, -8.0)
const GPU_LEN := 31.5
const GPU_DEEP := 5.5 ## how thick the card is
const PLUG24 := Vector3(4.9, 26.5, -7.4)
const PLUGCPU := Vector3(-14.6, 34.3, -7.4)
const X0 := -21.0 ## back of the case
const X1 := 25.0 ## front of the case
const Y0 := -5.2 ## floor of the case
const Y1 := 43.0
const Z0 := -10.9
const Z1 := 13.6
const SHROUD := 4.0 ## top of the power supply cover

static var names := {}
static var glows: Array[ShaderMaterial] = []
static var font: FontVariation


static func name_of(id: String) -> Array:
	if names.is_empty():
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/names.json"))
		names = all[all["active"]]
	return names[id]


static func full(id: String) -> String:
	return " ".join(PackedStringArray(name_of(id)))


static func type(weight := 700) -> FontVariation:
	var f := FontVariation.new()
	f.base_font = preload("res://assets/Familjen.ttf")
	f.variation_opentype = {"wght": weight}
	return f


## Printed lettering, h centimetres tall.
static func text(s: String, h: float, color: Color, xf: Transform3D, align := HORIZONTAL_ALIGNMENT_CENTER) -> Label3D:
	if font == null:
		font = type()
	var l := Label3D.new()
	l.text = s; l.font = font; l.font_size = 72; l.outline_size = 0
	l.pixel_size = h / 52.0; l.modulate = color; l.shaded = true; l.double_sided = false
	l.horizontal_alignment = align; l.transform = xf
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return l


static func glow() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/glow.gdshader")
	glows.append(m)
	return m


static func at(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D:
	return Kit.at(x, y, z, rx, ry, rz)


# ---------- fan ----------
static var _fan: Array = []

## Case fan. Air moves along +z. Returns the fan; its blades are the child called Spin.
static func fan() -> Node3D:
	if _fan.is_empty():
		var k := Kit.new()
		var holes := [Kit.circle(0, 0, 5.72, 48)]
		for a in [-1, 1]:
			for b in [-1, 1]: holes.append(Kit.circle(a * 5.25, b * 5.25, 0.22, 10))
		var face := Kit.plate(Kit.rounded(12, 12, 1.0), holes, 0.42, 0.08)
		k.add(Mat.DARK, face, at(0, 0, 0.83)).add(Mat.DARK, face, at(0, 0, -0.83, 0, PI, 0))
		k.add(Mat.DARK, Kit.lathe([Vector2(5.72, -1.2), Vector2(5.72, 1.2), Vector2(5.95, 1.2), Vector2(5.95, -1.2)], 48, true))
		for a in [-1, 1]:
			for b in [-1, 1]:
				k.cyl(Mat.DARK, 0.55, 1.7, a * 5.25, b * 5.25, 0, "z", 14)
				for e in [-1, 1]:
					k.box(Mat.RUBBER, 1.5, 1.5, 0.14, a * 5.15, b * 5.15, e * 1.26, 0.06)
					k.screw(a * 5.25, b * 5.25, e * 1.32, "z", 0.34) if e > 0 else k.cyl(Mat.STEEL, 0.3, 0.1, a * 5.25, b * 5.25, -1.34, "z", 12)
		for i in 4: # struts on the side the air leaves from
			var a := i * PI / 2 + 0.5
			k.add(Mat.DARK, Kit.rbox(4.1, 0.4, 0.34, 0.1), at(cos(a) * 3.75, sin(a) * 3.75, 1.05, 0, 0, a + 0.3))
		k.cyl(Mat.DARK, 2.0, 0.5, 0, 0, 1.0, "z", 40, -1, 0.08)
		k.add(Mat.RUBBER, Kit.tube([Vector3(1.7, 0.9, 1.12), Vector3(3.6, 2.2, 1.25), Vector3(5.4, 3.4, 1.2), Vector3(5.98, 3.7, 0.3)], 0.1, 6))
		var r := Kit.new()
		r.add(Kit.mat(0x2b3236, 0.3), Kit.blades(9, 1.85, 5.5, 1.5, 0.5))
		r.cyl(Mat.BLACK, 1.95, 1.4, 0, 0, -0.1, "z", 44, -1, 0.14).cyl(Mat.TIN, 1.25, 0.05, 0, 0, -0.81, "z", 40).cyl(Mat.CORAL, 1.08, 0.06, 0, 0, -0.82, "z", 40)
		var ring := Kit.new()
		for e in [-1, 1]: ring.add(Mat.CREAM, Kit.torus(5.8, 0.15, 64, 8), at(0, 0, e * 1.26))
		_fan = [k.mesh(), r.mesh(), ring.mesh()]
	var g := Node3D.new()
	g.add_child(Kit.node(_fan[0], Kit.solid_material()))
	var spin := Node3D.new(); spin.name = "Spin"
	spin.add_child(Kit.node(_fan[1], Kit.solid_material()))
	spin.add_child(text(name_of("fan")[0], 0.42, Color(0.98, 0.95, 0.9), at(0, 0, -0.87, 0, PI, 0)))
	g.add_child(spin)
	g.add_child(Kit.node(_fan[2], glow(), false))
	return g


# ---------- graphics card ----------
## Bracket at x = 0, slot edge at z = 0, the cooler hangs below the board (-y).
static func gpu() -> Node3D:
	var g := Node3D.new(); var k := Kit.new(); var L := GPU_LEN; var D := GPU_DEEP
	var body := Kit.mat(0x262c30, 0.46, 0.0, Kit.POWDER); var deep := Kit.mat(0x14181a, 0.5, 0.0, Kit.PLASTIC); var plate := Kit.mat(0x343b40, 0.4, 0.8, Kit.BRUSHED)
	# circuit board and its edge contacts
	k.box(Mat.PCB, L - 1.5, 0.17, 11.2, L / 2 - 0.4, 0, 6.2)
	k.box(Mat.PCB, 8.5, 0.17, 0.9, 7.9, 0, 0.45)
	for i in 41:
		if i != 6:
			for e in [-1, 1]: k.box(Mat.GOLD, 0.13, 0.03, 0.62, 3.9 + i * 0.2, e * 0.09, 0.36)
	# back plate: brushed metal, cut-out over the last fan so air blows straight through
	var bp := Kit.rounded(L - 0.6, 12.4, 0.7)
	var vents := []
	for i in 11: vents.append(Kit.rounded(0.34, 8.6, 0.16, 3))
	var cuts := []
	for i in 11:
		var q := PackedVector2Array()
		for p: Vector2 in vents[i]: q.append(p + Vector2(L * 0.5 - 8.7 + i * 0.68, 0))
		cuts.append(q)
	k.add(plate, Kit.plate(bp, cuts, 0.24, 0.07), at(L / 2 + 0.1, 0.24, 6.9, -PI / 2, 0, 0))
	k.box(deep, 13.4, 0.05, 6.4, 9.3, 0.49, 7.6)
	k.box(Mat.CORAL, 13.4, 0.07, 0.16, 9.3, 0.50, 4.2)
	for p in [[1.4, 1.5], [1.4, 12.3], [L * 0.55, 1.5], [L * 0.55, 12.3], [L - 1, 1.5], [L - 1, 12.3], [18.3, 6.9]]: k.screw(p[0], 0.47, p[1], "y", 0.24)
	for a in [-1, 1]:
		for b in [-1, 1]: k.screw(18.6 + a * 1.5, 0.48, 6.9 + b * 2.4, "y", 0.28)
	# bracket with ports and vents: takes three slots
	k.box(Mat.STEEL, 0.14, D + 0.1, 12.2, -1.4, -D / 2 + 0.35, 6.5, 0.05).box(Mat.STEEL, 1.35, D + 0.1, 0.14, -0.8, -D / 2 + 0.35, 12.7, 0.05)
	for i in 4:
		var hdmi: bool = i == 3
		k.box(Mat.TIN, 0.5, 0.74, 1.72, -1.6, -0.45, 2.6 + i * 2.35, 0.06).box(Mat.HOLE, 0.05, 0.5, 1.42, -1.86, -0.45, 2.6 + i * 2.35).box(Mat.SLOT if hdmi else Mat.BLACK, 0.06, 0.12, 1.1, -1.88, -0.45, 2.6 + i * 2.35)
	for j in 2:
		for i in 15: k.box(Mat.HOLE, 0.16, 1.35, 0.34, -1.41, -2.15 - j * 1.65, 1.6 + i * 0.68)
	# fins and copper heat pipes
	for i in 88: k.box(Mat.FIN, 0.05, D - 2.0, 10.6, 1.0 + i * 0.336, -D / 2 + 0.15, 6.8)
	for p in [[2.4, -1.2], [4.4, -2.4], [6.8, -1.2], [9.2, -2.4], [11.2, -1.2]]:
		k.cyl(Mat.COPPER, 0.3, L - 2.2, L / 2, p[1], p[0], "x", 14).add(Mat.COPPER, Kit.lathe([Vector2(0.3, 0), Vector2(0.24, 0.16), Vector2(0.1, 0.26), Vector2(0, 0.28)], 14), Transform3D(Kit._axis("x"), Vector3(L - 0.6, p[1], p[0])))
	# shroud: one shaped plate with three fan openings, then raised angular panels between them
	var rr := 4.72; var xs := [L / 2 - 10.05, L / 2 + 0.05, L / 2 + 10.15]
	var holes := []
	for x: float in xs: holes.append(Kit.circle(x - L / 2, 0, rr + 0.16, 56))
	k.add(body, Kit.plate(Kit.rounded(L - 0.1, 12.7, 1.3), holes, 1.15, 0.16), at(L / 2 + 0.05, -D + 1.0, 6.9, PI / 2, 0, 0))
	for x: float in xs:
		k.add(deep, Kit.lathe([Vector2(rr + 0.16, 0), Vector2(rr + 0.16, 1.4)], 56), at(x, -D - 0.05, 6.9, -PI / 2, 0, 0))
		k.add(Mat.GUNMETAL, Kit.torus(rr + 0.24, 0.08, 72, 8), at(x, -D - 0.13, 6.9, PI / 2, 0, 0))
	for i in 2:
		var x := (float(xs[i]) + float(xs[i + 1])) / 2
		for e in [-1, 1]:
			var tri := PackedVector2Array([Vector2(-2.3, e * 5.9), Vector2(2.3, e * 5.9), Vector2(0.25, e * 1.9), Vector2(-0.25, e * 1.9)])
			k.add(Mat.GUNMETAL, Kit.plate(tri, [], 0.16, 0.06), at(x, -D - 0.12, 6.9, PI / 2, 0, 0))
			for j in 3: k.box(Mat.HOLE, 1.7 - j * 0.42, 0.04, 0.16, x, -D - 0.29, 6.9 + e * (5.2 - j * 0.5))
	for x in [0.95, L - 0.85]:
		for z in [1.4, 12.4]: k.cyl(Mat.STEEL, 0.22, 0.1, x, -D - 0.16, z, "y", 14)
	# long side facing the glass: solid rail, open fins, power socket in a recess
	k.box(body, L - 0.3, 1.5, 0.42, L / 2 + 0.05, -D + 1.45, 13.0, 0.14)
	k.box(body, 10.6, 1.5, 0.42, 5.6, -0.75, 13.0, 0.14).box(body, 8.6, 1.5, 0.42, L - 4.6, -0.75, 13.0, 0.14)
	k.box(body, 1.2, D - 1, 0.42, 0.9, -D / 2 + 0.2, 13.0, 0.14).box(body, 1.2, D - 1, 0.42, L - 0.75, -D / 2 + 0.2, 13.0, 0.14)
	k.box(Mat.CORAL, 0.9, 0.14, 0.1, L - 2.6, -0.4, 13.2).box(Mat.CORAL, 0.9, 0.14, 0.1, L - 2.6, -0.7, 13.2)
	k.box(body, 0.4, 5.2, 12.2, L + 0.0, -D / 2 + 0.25, 6.9, 0.14)
	for i in 14: k.box(Mat.HOLE, 0.06, 3.2, 0.36, L + 0.19, -D / 2 + 0.4, 2.0 + i * 0.75)
	# 12V-2x6 socket: twelve power pins and four small sense pins
	var s := gpu_socket()
	k.box(Mat.BLACK, 2.5, 1.15, 1.5, s.x, s.y, s.z - 0.85, 0.05).box(Mat.HOLE, 2.1, 0.76, 0.06, s.x, s.y, s.z - 0.08)
	for i in 6:
		for j in 2: k.box(Mat.SLOT, 0.25, 0.27, 0.05, s.x - 0.8 + i * 0.32, s.y - 0.17 + j * 0.33, s.z - 0.05).cyl(Mat.GOLD, 0.06, 0.06, s.x - 0.8 + i * 0.32, s.y - 0.17 + j * 0.33, s.z - 0.02, "z", 8)
	k.box(Mat.BLACK, 0.7, 0.16, 0.5, s.x, s.y + 0.62, s.z - 0.35, 0.03)
	g.add_child(k.done())
	# light strip, lettering
	var strip := Kit.new(); strip.box(Mat.CREAM, L - 4.6, 0.26, 0.36, L / 2, -D + 2.55, 13.02, 0.1)
	g.add_child(strip.done_with(glow()))
	var ink := Color(0.93, 0.92, 0.88)
	g.add_child(text(" ".join(PackedStringArray(name_of("gpu"))), 0.95, ink, at(1.8, -0.75, 13.23), HORIZONTAL_ALIGNMENT_LEFT))
	(g.get_child(-1) as Label3D).position.x = 1.7
	g.add_child(text(name_of("gpu")[0], 2.3, ink, at(9.3, 0.53, 8.0, -PI / 2, 0, 0)))
	g.add_child(text(name_of("gpu")[1], 0.62, Color(0.94, 0.45, 0.3), at(9.3, 0.53, 5.3, -PI / 2, 0, 0)))
	# fans
	var fk := Kit.new()
	fk.add(Kit.mat(0x1c2124, 0.34), Kit.blades(11, rr * 0.3, rr * 0.955, 0.95, 0.5)).add(Mat.BLACK, Kit.torus(rr * 0.96, 0.08, 72, 6))
	fk.cyl(Mat.BLACK, rr * 0.33, 0.9, 0, 0, 0, "z", 44, -1, 0.12).cyl(Mat.GUNMETAL, rr * 0.24, 0.05, 0, 0, 0.46, "z", 44).cyl(Mat.CORAL, rr * 0.09, 0.06, 0, 0, 0.48, "z", 24)
	var fm := fk.mesh()
	for i in 3:
		var h := Node3D.new(); h.transform = at(xs[i], -D + 0.75, 6.9, PI / 2, 0, 0)
		var spin := Kit.node(fm, Kit.solid_material()); spin.name = "Spin"; h.add_child(spin); g.add_child(h)
	return g


static func gpu_socket() -> Vector3:
	return Vector3(17.4, -0.62, 13.05)


# ---------- motherboard ----------
static func heads() -> Dictionary:
	var y := BOARD_LOW + 0.6; var z := B.z + 0.35
	return {
		"CPU_FAN": Vector3(-8.6, 34.85, z), "AIO_PUMP": Vector3(-10.7, 34.85, z), "SYS_FAN1": Vector3(1.6, 34.85, z), "SYS_FAN2": Vector3(-15.2, 19.9, z),
		"SYS_FAN3": Vector3(-5.2, y, z), "SYS_FAN4": Vector3(-2.6, y, z), "F_PANEL": Vector3(3.7, y, z), "AUDIO": Vector3(-15.6, y, z), "USB3": Vector3(5.15, 21.0, z),
	}


static func board_screws() -> Array:
	var o := []
	for y in [34.4, 19.0, 5.7]:
		for x in [-17.7, -3.0, 5.5]: o.append(Vector2(x, y))
	return o


static func board() -> Node3D:
	var g := Node3D.new(); var k := Kit.new(); var z := B.z; var S := SOCKET
	var W := 24.4; var H := BOARD_TOP - BOARD_LOW
	k.box(Mat.PCB, W, H, 0.17, B.x, B.y, z - 0.1)
	var face := QuadMesh.new(); face.size = Vector2(W, H)
	var art := ShaderMaterial.new(); art.shader = preload("res://shaders/board.gdshader"); art.set_shader_parameter("art", preload("res://assets/board.png"))
	var fm := Kit.node(face, art, false); fm.position = Vector3(B.x, B.y, z - 0.008); g.add_child(fm)
	var rnd := RandomNumberGenerator.new(); rnd.seed = 3
	# processor socket with its lever
	k.box(Mat.SLOT, 5.4, 6.2, 0.5, S.x, S.y, z + 0.25, 0.1)
	k.add(Mat.STEEL, Kit.plate(Kit.rounded(5.2, 5.6, 0.3), [Kit.rounded(3.6, 3.6, 0.1, 2)], 0.14, 0.04), at(S.x, S.y, z + 0.86))
	k.cyl(Mat.STEEL, 0.14, 5.6, S.x + 3.15, S.y - 0.3, z + 0.6, "y", 10).cyl(Mat.STEEL, 0.14, 1.0, S.x + 3.5, S.y - 3.1, z + 0.6, "x", 10)
	# power stage heatsinks: cut fins, a heat pipe across the corner
	for i in 15: k.box(Mat.ANOD, 2.5, 0.42, 2.4, -14.2, 20.9 + i * 0.72, z + 1.4, 0.07)
	k.box(Mat.ANOD, 1.7, 10.8, 1.7, -14.2, 25.9, z + 0.95, 0.1).box(Mat.CORAL, 0.16, 10.2, 0.06, -13.5, 25.9, z + 2.62)
	for i in 11: k.box(Mat.ANOD, 0.42, 1.55, 2.0, -11.4 + i * 0.72, 33.1, z + 1.2, 0.07)
	k.box(Mat.ANOD, 7.6, 1.1, 1.5, -7.8, 33.1, z + 0.85, 0.1)
	k.add(Mat.COPPER, Kit.tube([Vector3(-14.2, 30.4, z + 1.0), Vector3(-14.0, 32.4, z + 1.0), Vector3(-12.9, 33.2, z + 1.0), Vector3(-10.8, 33.2, z + 1.0)], 0.3, 12))
	for i in 9: k.box(Mat.CHOKE, 0.9, 0.9, 0.75, -12.3, 20.9 + i * 1.02 + (1.2 if i > 4 else 0.0), z + 0.38, 0.1)
	for i in 7: k.box(Mat.CHOKE, 0.9, 0.9, 0.75, -11.0 + i * 1.02, 31.7, z + 0.38, 0.1)
	# chipset cover and two drive covers
	k.box(Mat.ANOD, 7.0, 7.2, 0.9, 1.9, 9.6, z + 0.6, 0.18).box(Mat.CORAL, 7.0, 0.22, 0.05, 1.9, 7.2, z + 1.06)
	for i in 12: k.box(Mat.HOLE, 0.14, 1.8, 0.04, -0.4 + i * 0.42, 12.0, z + 1.05)
	k.box(Mat.ANOD, 10.6, 2.6, 0.8, -9.8, 14.5, z + 0.65, 0.14)
	k.box(Mat.ANOD, 10.6, 2.4, 0.8, -9.8, 9.6, z + 0.65, 0.14)
	for y in [14.5, 9.6]:
		for i in 16: k.box(Mat.HOLE, 0.12, 1.5, 0.04, -14.2 + i * 0.36, y, z + 1.05)
		k.screw(-5.1, y, z + 1.04, "z", 0.24)
	# expansion slots
	for y in [17.4, 11.9, 7.2]:
		var main: bool = y > 15
		k.box(Mat.STEEL if main else Mat.SLOT, 9.3, 0.85, 0.95, -10.4, y, z + 0.48, 0.08).box(Mat.HOLE, 8.9, 0.26, 0.04, -10.4, y, z + 0.95).box(Mat.SLOT, 0.3, 0.5, 0.1, -13, y, z + 0.93)
		for i in 42:
			if i != 9:
				for e in [-1, 1]: k.box(Mat.GOLD, 0.08, 0.06, 0.04, -14.6 + i * 0.2, y + e * 0.15, z + 0.96)
		k.box(Mat.CREAM if main else Mat.DARK, 1.1, 0.9, 1.5, -5.2, y, z + 0.8, 0.15)
		if main:
			for x in [-14.0, -10.4, -6.8]: k.box(Mat.TIN, 0.3, 1.15, 0.3, x, y, z + 0.16)
	# memory slots
	for i in 4:
		var x := SLOTS[i]; var m := Mat.SLOT if i % 2 else Mat.BLACK
		for e in [-1, 1]: k.box(m, 0.18, 13.9, 0.85, x + e * 0.29, SLOT_Y, z + 0.42, 0.05)
		k.box(Mat.HOLE, 0.5, 13.9, 0.4, x, SLOT_Y, z + 0.2)
		for n in 46:
			for e in [-1, 1]: k.box(Mat.GOLD, 0.04, 0.1, 0.3, x + e * 0.18, SLOT_Y - 6.1 + n * 0.27, z + 0.58)
		for e in [-1, 1]: k.box(Mat.CREAM if i % 2 else Mat.DARK, 0.7, 0.8, 1.3, x, SLOT_Y + e * 7.2, z + 0.65, 0.12)
	# power plugs
	k.box(Mat.BLACK, 1.2, 5.4, 1.1, PLUG24.x, PLUG24.y, z + 0.55, 0.05).box(Mat.BLACK, 2.4, 1.2, 1.1, PLUGCPU.x, PLUGCPU.y, z + 0.55, 0.05)
	for i in 24: k.box(Mat.HOLE, 0.32, 0.32, 0.04, PLUG24.x - 0.25 + (i % 2) * 0.5, PLUG24.y - 2.4 + (i >> 1) * 0.436, z + 1.1)
	for i in 8: k.box(Mat.HOLE, 0.36, 0.36, 0.04, PLUGCPU.x - 0.78 + (i % 4) * 0.52, PLUGCPU.y - 0.25 + (i >> 2) * 0.5, z + 1.1)
	# rear port cover and ports, which poke out of the back of the case
	k.box(Mat.ANOD, 3.3, 12.8, 3.2, -17.6, 27.8, z + 1.6, 0.3).box(Mat.STEEL, 0.1, 12.6, 3.4, -20.75, 27.8, z + 1.75).box(Mat.SLOT, 1.9, 12.0, 2.8, -19.9, 27.8, z + 1.5)
	for i in 9: k.box(Mat.HOLE, 2.0, 0.24, 0.04, -17.6, 22.6 + i * 0.5, z + 3.2)
	k.box(Mat.CORAL, 2.4, 0.12, 0.05, -17.6, 28.2, z + 3.21)
	for p in [[32.6, 1.6, 0.75, 1.7, 0], [31.2, 1.6, 0.75, 1.7, 0], [29.6, 0.9, 0.65, 1.35, 1], [28.7, 0.9, 0.65, 1.35, 1], [29.6, 2.5, 0.65, 1.35, 0], [28.7, 2.5, 0.65, 1.35, 0], [27.0, 0.9, 0.65, 1.35, 1], [26.1, 0.9, 0.65, 1.35, 1], [27.0, 2.5, 0.65, 1.35, 0], [26.1, 2.5, 0.65, 1.35, 0], [24.4, 1.6, 1.4, 1.6, 0]]:
		k.box(Mat.TIN, 0.6, p[2], p[3], -21.05, p[0], z + p[1], 0.04).box(Mat.CORAL if p[4] else Mat.HOLE, 0.06, p[2] * 0.68, p[3] * 0.78, -21.37, p[0], z + p[1])
	for y in [22.9, 22.1]:
		for zz in [0.8, 1.7, 2.6]: k.cyl(Mat.CORAL if y > 22.5 else Mat.BROWN, 0.32, 0.5, -21.1, y, z + zz, "x", 14).cyl(Mat.HOLE, 0.16, 0.06, -21.36, y, z + zz, "x", 10)
	# solid capacitors with a coloured stripe
	var can := func(x: float, y: float, m := Mat.TIN):
		k.cyl(Mat.DARK, 0.4, 0.12, x, y, z + 0.06, "z", 14).cyl(m, 0.36, 0.95, x, y, z + 0.5, "z", 18, -1, 0.07).box(Mat.CHIP, 0.26, 0.5, 0.02, x + 0.12, y, z + 0.98)
	for i in 5: can.call(-3.4, 12.2 + i * 1.0)
	for i in 6: can.call(-17.7 + (i % 2) * 0.95, 12.2 + i * 0.8, Mat.GOLD)
	for i in 4: can.call(-0.9 + i * 1.0, 18.2)
	# chips with legs, battery
	for c in [[-17.3, 8.6, 1.2, 1.2, 6], [-3.4, 18.6, 0.9, 0.9, 5], [4.6, 33.4, 0.7, 0.5, 3], [-17.0, 18.4, 0.9, 0.7, 4]]:
		k.box(Mat.CHIP, c[2], c[3], 0.16, c[0], c[1], z + 0.12, 0.02).cyl(Mat.SLOT, 0.07, 0.02, c[0] - c[2] / 2 + 0.18, c[1] + c[3] / 2 - 0.18, z + 0.21, "z", 8)
		for i in c[4]:
			for e in [-1, 1]: k.box(Mat.TIN, 0.08, 0.2, 0.05, c[0] - c[2] / 2 + (i + 0.5) * c[2] / c[4], c[1] + e * (c[3] / 2 + 0.08), z + 0.05)
	# pin headers
	var pins := func(p: Vector3, a: int, b: int):
		k.box(Mat.BLACK, a * 0.27, b * 0.27, 0.2, p.x, p.y, z + 0.1)
		for i in a:
			for j in b: k.box(Mat.GOLD, 0.07, 0.07, 0.75, p.x + (i - (a - 1) / 2.0) * 0.27, p.y + (j - (b - 1) / 2.0) * 0.27, z + 0.45)
	var hd := heads(); var ink := Color(0.86, 0.9, 0.9)
	for h: String in hd:
		var p: Vector3 = hd[h]
		if h.contains("FAN") or h == "AIO_PUMP":
			pins.call(p, 4, 1); k.box(Mat.CREAM, 1.1, 0.12, 0.75, p.x, p.y + 0.24, z + 0.4)
			g.add_child(text(h, 0.32, ink, at(p.x, p.y + (0.72 if p.y < 10 else -0.6), z + 0.02)))
		elif h == "USB3":
			k.box(Mat.BLACK, 1.0, 3.4, 0.8, p.x, p.y, z + 0.4, 0.05).box(Mat.HOLE, 0.66, 2.9, 0.04, p.x, p.y, z + 0.8)
			for i in 20: k.box(Mat.GOLD, 0.07, 0.07, 0.1, p.x - 0.13 + (i % 2) * 0.27, p.y - 1.2 + (i >> 1) * 0.27, z + 0.8)
		else:
			pins.call(p, 5, 2); g.add_child(text(h, 0.32, ink, at(p.x, p.y + 0.75, z + 0.02)))
	pins.call(Vector3(-10.8, 5.5, 0), 5, 2); pins.call(Vector3(-8, 5.5, 0), 5, 2)
	# hundreds of tiny parts, kept clear of the big ones
	var busy := [[-12.9, -5.0, 22.9, 30.3], [-2.6, 2.7, 18.9, 34.5], [-15.8, -11.7, 20.2, 34.4], [-19.4, -15.8, 21, 34.6], [-15.6, -4.4, 6.4, 18.2], [-4.0, 6, 5.8, 18.8], [4, 6, 19, 29.5], [-16.5, -3.4, 31.0, 35.4], [-18.5, 6, 4.9, 6.9], [-17, -13.6, 18.6, 20.6], [0, 3.2, 33.6, 35.4], [-18.4, -16.1, 11.6, 17]]
	for i in 420:
		var x := rnd.randf_range(-18.2, 5.6); var y := rnd.randf_range(BOARD_LOW + 0.3, BOARD_TOP - 0.3)
		if busy.any(func(q): return x > q[0] and x < q[1] and y > q[2] and y < q[3]): continue
		var up := rnd.randf() < 0.5
		for j in rnd.randi_range(1, 4):
			var X := x + (j * 0.3 if up else 0.0); var Y := y + (0.0 if up else j * 0.3)
			k.box(Mat.BROWN if i % 3 else Mat.CHIP, 0.11 if up else 0.2, 0.2 if up else 0.11, 0.1, X, Y, z + 0.05).box(Mat.TIN, 0.12 if up else 0.05, 0.05 if up else 0.12, 0.105, X + (0.0 if up else 0.1), Y + (0.1 if up else 0.0), z + 0.05)
	for p in board_screws(): k.screw(p.x, p.y, z + 0.04, "z", 0.4)
	g.add_child(k.done())
	g.add_child(text(full("board"), 0.56, Color(0.9, 0.92, 0.92), at(1.9, 9.7, z + 1.07)))
	g.add_child(text("PCIE x16", 0.34, ink, at(-8.0, 18.2, z + 0.02)))
	g.add_child(text("CPU_PWR", 0.32, ink, at(PLUGCPU.x + 2.2, PLUGCPU.y + 0.4, z + 0.02)))
	g.add_child(text(name_of("board")[0], 0.9, Color(0.9, 0.92, 0.92), at(-17.6, 30.8, z + 3.22, 0, 0, PI / 2)))
	return g


# ---------- memory ----------
static var _ram: Array = []
static func ram() -> Node3D:
	if _ram.is_empty():
		var k := Kit.new(); k.box(Mat.PCB, 0.14, 13.3, 3.2, 0, 0, 1.75)
		for i in 46:
			var y := -6.1 + i * 0.27
			if absf(y - 0.5) > 0.2:
				for e in [-1, 1]: k.box(Mat.GOLD, 0.02, 0.16, 0.3, e * 0.08, y, 0.3)
		for e in [-1, 1]:
			var hs := PackedVector2Array([Vector2(-6.6, 0.75), Vector2(6.6, 0.75), Vector2(6.6, 3.2), Vector2(5.4, 3.75), Vector2(1.6, 3.75), Vector2(0.9, 3.3), Vector2(-0.9, 3.3), Vector2(-1.6, 3.75), Vector2(-5.4, 3.75), Vector2(-6.6, 3.2)])
			var b := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)) if e > 0 else Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
			k.add(Mat.ANOD, Kit.plate(hs, [], 0.2, 0.05), Transform3D(b, Vector3(e * 0.18, 0, 0)))
			for i in 6: k.box(Mat.HOLE, 0.02, 0.14, 1.7, e * 0.385, -6.0 + i * 0.36, 2.2)
			k.box(Mat.CORAL, 0.02, 4.8, 0.1, e * 0.385, 3.6, 1.15)
		var s := Kit.new(); s.box(Mat.CREAM, 0.34, 12.6, 0.7, 0, 0, 3.75, 0.14)
		_ram = [k.mesh(), s.mesh()]
	var g := Node3D.new()
	g.add_child(Kit.node(_ram[0], Kit.solid_material())); g.add_child(Kit.node(_ram[1], glow(), false))
	for e in [-1, 1]:
		var b := Basis(Vector3(0, e, 0), Vector3(0, 0, 1), Vector3(e, 0, 0))
		g.add_child(text(name_of("ram")[0], 0.8, Color(0.95, 0.94, 0.9), Transform3D(b, Vector3(e * 0.4, 1.4, 2.4))))
	return g


# ---------- tower cooler ----------
## Stands on the processor at the origin and grows along +z.
static func cooler() -> Node3D:
	var g := Node3D.new(); var k := Kit.new()
	k.box(Mat.COPPER, 4, 4, 0.5, 0, 0, 0.25, 0.08).box(Mat.STEEL, 4.4, 4.4, 0.6, 0, 0, 0.8, 0.1)
	for e in [-1, 1]:
		k.box(Mat.STEEL, 0.9, 15.2, 0.22, e * 2.8, 0, 1.15, 0.1)
		for y in [-7.1, 7.1]:
			k.cyl(Mat.STEEL, 0.62, 0.42, e * 2.8, y, 1.6, "z", 28, -1, 0.08).screw(e * 2.8, y, 1.8, "z", 0.5)
	# fins with a stepped front edge, and heat pipes through them
	var o := PackedVector2Array([Vector2(-3.3, -6)])
	o.append(Vector2(3, -6))
	for i in 6:
		var y := -6 + i * 2.0
		o.append_array([Vector2(3.0, y + 0.3), Vector2(3.35, y + 0.6), Vector2(3.35, y + 1.4), Vector2(3.0, y + 1.7)])
	o.append_array([Vector2(3, 6), Vector2(-3.3, 6)])
	for i in 4:
		var y := 4.5 - i * 3.0
		o.append_array([Vector2(-3.3, y + 0.7), Vector2(-2.8, y + 0.3), Vector2(-2.8, y - 0.3), Vector2(-3.3, y - 0.7)])
	var fin := Kit.plate(o, [], 0.06)
	for i in 38: k.add(Mat.FIN, fin, at(0, 0, 3.4 + i * 0.3))
	for i in 5:
		var y := (i - 2) * 0.75; var Y := (i - 2) * 2.3
		for e in [-1, 1]:
			k.add(Mat.COPPER, Kit.tube([Vector3(e * 0.3, y, 0.8), Vector3(e * 1.6, y, 0.95), Vector3(e * 2.1, Y * 0.7 + y * 0.3, 2), Vector3(e * 1.9, Y, 3.6), Vector3(e * 1.9, Y, 15.0)], 0.3, 12))
			k.add(Mat.COPPER, Kit.lathe([Vector2(0.3, 0), Vector2(0.24, 0.16), Vector2(0.1, 0.28), Vector2(0, 0.3)], 14), at(e * 1.9, Y, 15.0))
	k.add(Mat.ANOD, Kit.plate(Kit.rounded(6.5, 12.1, 0.3), [], 0.26, 0.07), at(0, 0, 14.72))
	for e in [-1, 1]:
		k.add(Mat.TIN, Kit.tube([Vector3(6.1, e * 5.25, 3.9), Vector3(6.15, e * 5.7, 4.6), Vector3(6.1, e * 6.1, 6), Vector3(2.6, e * 6.16, 7.2), Vector3(2.3, e * 6.16, 9.2), Vector3(2.6, e * 6.16, 11.2), Vector3(6.1, e * 6.1, 12.4), Vector3(6.15, e * 5.7, 13.8), Vector3(6.1, e * 5.25, 14.5)], 0.07, 6))
	g.add_child(k.done())
	var f := fan(); f.transform = at(4.75, 0, 9.2, 0, -PI / 2, 0); g.add_child(f)
	g.add_child(text(name_of("cooler")[0], 1.25, Color(0.93, 0.92, 0.88), at(0, 0, 15.0, 0, 0, PI / 2)))
	return g


# ---------- case ----------
static func pc_case() -> Node3D:
	var g := Node3D.new(); var k := Kit.new()
	var W := X1 - X0; var H := Y1 - Y0; var D := Z1 - Z0
	var cx := (X0 + X1) / 2; var cy := (Y0 + Y1) / 2; var cz := (Z0 + Z1) / 2
	# tray the board screws onto, with cable openings and rubber around them
	var ho := []; var grom := [[9.2, 26.0, 1.7, 7.0], [9.2, 15.0, 1.7, 5.4], [-12.7, 37.4, 3.4, 1.3], [-1.0, 37.4, 3.4, 1.3]]
	for q in grom: ho.append(_shift(Kit.rounded(q[2], q[3], 0.5, 4), q[0], q[1]))
	for y in range(8, 40, 3): ho.append(_shift(Kit.rounded(0.35, 1.3, 0.16, 3), 12.4, y))
	k.add(Mat.INNER, Kit.plate(Kit.rect(cx, (SHROUD + 42.4) / 2, W - 1.0, 42.4 - SHROUD), ho, 0.24, 0.04), at(0, 0, Z0 + 0.86))
	k.box(Mat.HOLE, W - 1, H - 1, 0.1, cx, cy, Z0 + 0.3)
	for q in grom:
		k.add(Mat.RUBBER, Kit.plate(Kit.rounded(q[2] + 0.5, q[3] + 0.5, 0.7, 4), [Kit.rounded(q[2] - 0.3, q[3] - 0.3, 0.4, 4)], 0.22, 0.08), at(q[0], q[1], Z0 + 1.0))
		var tall: bool = q[3] > q[2]
		for i in 5:
			var t := (i / 4.0 - 0.5) * 0.8
			k.box(Mat.RUBBER, q[2] * (1.0 if tall else 0.12), q[3] * (0.12 if tall else 1.0), 0.05, q[0] + (0.0 if tall else t * q[2]), q[1] + (t * q[3] if tall else 0.0), Z0 + 1.02)
	for p in board_screws(): k.cyl(Mat.GOLD, 0.34, 1.2, p.x, p.y, B.z - 0.75, "z", 6)
	for q in [[13.5, 39.5], [22, 39.5], [22, 7], [-19, 41]]: k.cyl(Mat.INNER, 0.4, 0.1, q[0], q[1], Z0 + 1.12, "z", 18, -1, 0.05)
	# floor, roof frame, roof slats
	k.box(Mat.SHELL, W, 0.6, D, cx, Y0 + 0.3, cz, 0.2)
	for z in [Z0 + 1, Z1 - 1.1]: k.box(Mat.SHELL, W, 0.9, 2.2, cx, Y1 - 0.45, z, 0.35)
	for x in [X0 + 1.2, X1 - 1.2]: k.box(Mat.SHELL, 2.4, 0.9, D, x, Y1 - 0.45, cz, 0.35)
	k.box(Mat.MESH, W - 4.4, 0.1, D - 3.8, cx, Y1 - 0.75, cz)
	for i in 27: k.box(Mat.SHELL, 0.7, 0.42, D - 4, X0 + 2.95 + i * 1.545, Y1 - 0.4, cz, 0.12)
	# front: pillars, then a fine mesh over the fans
	for z in [Z0 + 0.9, Z1 - 1.0]: k.box(Mat.SHELL, 0.9, H, 2, X1 - 0.1, cy, z, 0.35)
	for y in [Y0 + 1.0, Y1 - 1.2]: k.box(Mat.SHELL, 0.9, 2, D, X1 - 0.1, y, cz, 0.35)
	for i in 74: k.box(Mat.MESH, 0.1, 0.12, D - 3.6, X1, Y0 + 2.1 + i * 0.6, cz)
	for i in 31: k.box(Mat.MESH, 0.1, H - 4, 0.12, X1, cy, Z0 + 2 + i * 0.6)
	# back wall: fan opening, ports, card slots, power supply
	var zc := func(z: float) -> float: return z - cz
	var wall := [Kit.circle(zc.call(1.8), 29.4 - cy, 5.75, 40), Kit.rect(zc.call(-7.0), 27.8 - cy, 3.5, 12.9), Kit.rect(zc.call(-1.6), 11.9 - cy, 13.4, 13.4), Kit.rect(zc.call(-1.5), -0.6 - cy, 14.4, 8.2)]
	k.add(Mat.SHELL, Kit.plate(Kit.rounded(D, H, 0.3), wall, 0.3, 0.06), at(X0 + 0.15, cy, cz, 0, -PI / 2, 0))
	for i in 7:
		var y := 17.6 - i * 2.03
		if i < 3: continue # the card's own bracket goes here
		k.box(Mat.STEEL, 0.14, 1.75, 13.2, X0 - 0.1, y, -1.6, 0.04).box(Mat.STEEL, 1.1, 1.75, 0.14, X0 + 0.4, y, 5, 0.04)
		for j in 9: k.box(Mat.HOLE, 0.18, 0.34, 0.85, X0 - 0.1, y, -6 + j * 1.05)
	for r in 5: k.add(Mat.STEEL, Kit.torus(1 + r * 1.15, 0.07, 40, 6), at(X0 - 0.1, 29.4, 1.8, 0, PI / 2, 0))
	for y in [Y0 + 3, Y1 - 3]:
		for z in [Z1 - 1.6, Z0 + 1.4]: k.cyl(Mat.STEEL, 0.7, 0.8, X0 - 0.6, y, z, "x", 24, -1, 0.1)
	k.box(Mat.SHELL, 1.0, H, 0.9, X0 + 0.45, cy, Z1 - 0.5, 0.25)
	# power supply cover with cable slots
	var L := 16.8; var h := SHROUD - Y0 - 0.5
	k.box(Mat.SHELL, L - X0 - 0.4, h, 0.3, (L + X0 + 0.4) / 2, SHROUD - h / 2 - 0.1, 12.2, 0.12)
	k.box(Mat.SHELL, 0.3, h, 21.9, L, SHROUD - h / 2 - 0.1, 1.2, 0.12)
	var slots := [_shift(Kit.rounded(3.6, 1.5, 0.4, 4), 9.4 - (L + X0 + 0.4) / 2, -5.35), _shift(Kit.rounded(3.2, 1.3, 0.4, 4), 3.7 - (L + X0 + 0.4) / 2, 9.45), _shift(Kit.rounded(3.2, 1.3, 0.4, 4), -3.4 - (L + X0 + 0.4) / 2, 9.45), _shift(Kit.rounded(3.2, 1.3, 0.4, 4), -15.6 - (L + X0 + 0.4) / 2, 9.45)]
	for i in 15: slots.append(_shift(Kit.rounded(0.3, 6.0, 0.14, 3), -17.0 + i * 1.0 - (L + X0 + 0.4) / 2, 1.6))
	k.add(Mat.SHELL, Kit.plate(Kit.rounded(L - X0 - 0.3, 22.3, 0.15, 2), slots, 0.3, 0.05), at((L + X0 + 0.4) / 2, SHROUD - 0.3, 1.2, -PI / 2, 0, 0))
	k.add(Mat.RUBBER, Kit.plate(Kit.rounded(4.1, 2.0, 0.6, 4), [Kit.rounded(3.3, 1.2, 0.35, 4)], 0.18, 0.06), at(9.4, SHROUD - 0.04, 6.55, -PI / 2, 0, 0))
	k.box(Mat.HOLE, L - X0 - 1, 0.1, 21.5, (L + X0) / 2, SHROUD - 1.6, 1.2)
	# ports on the roof, feet
	k.box(Mat.BLACK, 1.5, 0.1, 0.62, 22.6, Y1 + 0.0, 4.6, 0.03).box(Mat.TIN, 1.1, 0.12, 0.16, 22.6, Y1 + 0.01, 4.6).box(Mat.BLACK, 1.5, 0.1, 0.62, 22.6, Y1, 2.8, 0.03).box(Mat.TIN, 1.1, 0.12, 0.16, 22.6, Y1 + 0.01, 2.8).box(Mat.BLACK, 1.0, 0.1, 0.44, 22.6, Y1, 1.2, 0.03)
	k.cyl(Mat.STEEL, 0.95, 0.4, 22.6, Y1 + 0.1, 8.2, "y", 36, -1, 0.1)
	for x in [-17.0, X1 - 4]:
		for z in [Z0 + 3, 8.0]: k.cyl(Mat.DARK, 1.5, 0.8, x, Y0 - 0.4, z, "y", 28, -1, 0.1).cyl(Mat.RUBBER, 1.6, 0.3, x, Y0 - 0.85, z, "y", 28)
	g.add_child(k.done())
	var ring := Kit.new(); ring.add(Mat.CREAM, Kit.torus(1.1, 0.1, 40, 8), at(22.6, Y1 + 0.1, 8.2, PI / 2, 0, 0)); g.add_child(ring.done_with(glow()))
	g.add_child(text(full("case"), 0.8, Color(0.42, 0.44, 0.43), at(11.0, SHROUD - 2.0, 12.37)))
	return g


static func _shift(l: PackedVector2Array, x: float, y: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in l: o.append(p + Vector2(x, y))
	return o


## Tinted glass side, with the painted border real ones have.
static func glass() -> Node3D:
	var g := Node3D.new(); var w := X1 - X0 - 0.3; var h := Y1 - Y0 - 0.3
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/glass.gdshader")
	var k := Kit.new(); k.box(Mat.DARK, w, h, 0.4, 0, 0, 0, 0.12)
	var p := k.done_with(m); g.add_child(p)
	var b := Kit.new()
	b.box(Mat.GLOSS, w, 1.5, 0.05, 0, -h / 2 + 0.85, -0.24).box(Mat.GLOSS, w, 0.9, 0.05, 0, h / 2 - 0.55, -0.24).box(Mat.GLOSS, 0.9, h, 0.05, w / 2 - 0.55, 0, -0.24).box(Mat.GLOSS, 0.9, h, 0.05, -w / 2 + 0.55, 0, -0.24)
	g.add_child(b.done())
	return g


# ---------- plugs ----------
## 12V-2x6 plug. Its front face is at the origin and it pushes in towards -z.
static func plug() -> Node3D:
	var g := Node3D.new(); var k := Kit.new(); var body := Kit.mat(0x1a1e20, 0.45, 0.0, Kit.PLASTIC)
	k.box(body, 1.98, 0.72, 0.9, 0, 0, 0.35, 0.05) # the part that goes in
	k.box(body, 2.4, 1.1, 1.7, 0, 0, 1.55, 0.12)
	for i in 6:
		for j in 2: k.box(Mat.HOLE, 0.2, 0.22, 0.03, -0.8 + i * 0.32, -0.17 + j * 0.33, -0.1)
	k.box(body, 0.62, 0.12, 2.0, 0, 0.72, 0.9, 0.05).box(body, 0.62, 0.3, 0.3, 0, 0.62, 1.7, 0.05).box(body, 0.72, 0.14, 0.34, 0, 0.8, 1.85, 0.06) # latch you press to take it out
	k.box(Mat.CORAL, 2.42, 0.05, 0.06, 0, -0.56, 0.9)
	for e in [-1, 1]:
		for i in 5: k.box(Mat.HOLE, 0.03, 0.6, 0.08, e * 1.2, 0, 1.2 + i * 0.22)
	g.add_child(k.done())
	return g
