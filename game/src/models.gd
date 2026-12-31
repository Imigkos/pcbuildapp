class_name Models
## Every part, built from code. One unit is one centimetre. x runs from the back of the PC to the front,
## y is up, z comes out of the open side towards the player.

const B := Vector3(-6.3, 20.15, -8.7) ## centre and surface of the motherboard
static var BOARD_LOW := 4.9 ## these change with the chosen parts, see Parts.apply
const BOARD_TOP := 35.4
const SOCKET := Vector3(-9, 26.6, -7.95)
const SLOTS: Array[float] = [-1.75, -0.55, 0.65, 1.85]
const SLOT_Y := 26.6
const GPU_AT := Vector3(-19.4, 17.4, -8.0)
static var GPU_LEN := 31.5
static var GPU_DEEP := 5.5 ## how thick the card is
const SSD := Vector3(-5.2, 14.5, -8.15) ## contact end of the drive, which lies towards -x
const COOLER_POSTS: Array[Vector2] = [Vector2(-2.8, 7.1), Vector2(2.8, -7.1), Vector2(2.8, 7.1), Vector2(-2.8, -7.1)] ## in cross order
const MOUNTS: Array[Vector2] = [Vector2(-3.6, 7.1), Vector2(3.6, 7.1), Vector2(-3.6, -7.1), Vector2(3.6, -7.1)] ## holes for the cooler's bracket
const MOUNTS_BARE: Array[Vector2] = [Vector2(-3.9, 3.9), Vector2(3.9, 3.9), Vector2(-3.9, -3.9), Vector2(3.9, -3.9)] ## the same on boards without a plate of their own
const FAN_STEP := 12.1
const MISSING := Vector2(-3.0, 19.0) ## the standoff the player fits
static var PSU_AT := Vector3(-20.75, -0.6, -1.5)
const PLUG24 := Vector3(4.9, 26.5, -7.4)
const PLUGCPU := Vector3(-14.6, 34.3, -7.4)
const SATA := Vector3(5.95, 17.75, -8.34) ## the lower of the two drive ports at the board's edge
const X0 := -21.0 ## back of the case
static var X1 := 25.0 ## front of the case
static var Y0 := -5.2 ## floor of the case
const Y1 := 43.0
const Z0 := -12.6
const TRAY := -10.9 ## the plate the board screws onto; cables run behind it
const Z1 := 13.6
static var SHROUD := 4.0 ## top of the power supply cover

static var names := {}
static var font: FontVariation


static func name_of(id: String) -> Array:
	if names.is_empty():
		var all: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/names.json"))
		names = all[all["active"]]
	return names[Parts.SOCKETS[Parts.socket()] if id == "socket" else Parts.pick.get(id, id)]


## The name of one certain part, chosen or not.
static func brand(id: String) -> String:
	name_of("fan"); return " ".join(PackedStringArray(names[id]))

## Something low in the case moves up with the floor, something high stays where it is.
static func low(y: float) -> float: return y + (Y0 + 5.2) * clampf(1.0 - y / 14.0, 0.0, 1.0)
static func mounts() -> Array[Vector2]: return MOUNTS if Parts.own_plate() else MOUNTS_BARE
## Middles of the front fans, from the top down.
static func front_fans() -> Array:
	var o := []; var n := Parts.fronts(Parts.pick); var wide := fan_mm() == 140; var top: float = (34.4 if n == 3 else 33.4) if wide else [28.0, 32.6, 34.7][n - 1]
	for i in n: o.append(Vector3(X1 - 0.9 - fan_deep() / 2, top - i * (14.1 if wide else FAN_STEP), 0))
	return o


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
	l.pixel_size = h / 52.0; l.modulate = color.darkened(0.22); l.shaded = false; l.visibility_range_end = h * 190.0; l.double_sided = false
	l.horizontal_alignment = align; l.transform = xf
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; l.layers = 1
	return l


static var _glow: ShaderMaterial
static var _halo: ShaderMaterial

static func glow() -> ShaderMaterial:
	if _glow == null: _glow = Kit.lit_material(preload("res://shaders/glow.gdshader"))
	return _glow


## A flat ring of soft light around a light ring, or a soft band around a strip (w, h, how far it reaches).
static func halo(big: float, reach: float, xf: Transform3D, w := 0.0) -> MeshInstance3D:
	if _halo == null: _halo = Kit.lit_material(preload("res://shaders/halo.gdshader"))
	var v := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	if w == 0.0:
		for i in 41:
			var a := TAU * i / 40
			for j in 3: v.append(Vector3(cos(a), sin(a), 0) * (big + (j - 1) * reach)); u.append(Vector2(j - 1, 0))
		for i in 40:
			for j in 2: var o := i * 3 + j; ix.append_array([o, o + 1, o + 3, o + 1, o + 4, o + 3])
	else: # w by big, with soft edges of reach
		for i in 4:
			for j in 3: v.append(Vector3([-w / 2 - reach, -w / 2, w / 2, w / 2 + reach][i], (j - 1) * reach, 0)); u.append(Vector2([1, 0, 0, 1][i], j - 1))
		for i in 3:
			for j in 2: var o := i * 3 + j; ix.append_array([o, o + 1, o + 3, o + 1, o + 4, o + 3])
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var n := Kit.node(m, _halo, false); n.transform = xf; n.add_to_group("halo"); n.visible = false; return n


## Big parts are worked out once. Every later copy shares the same shapes, so starting over is quick.
static var _made := {}
static func forget() -> void:
	for k in _made: _made[k].free()
	_made.clear(); _fan.clear(); _ram.clear(); Kit._made.clear(); Kit.lit.clear(); Kit.lit_now.clear(); Kit.light.clear(); Kit._solid = null; Kit._wall = null; _glow = null; _halo = null; Cable._shapes.clear()
## Other parts were chosen, so the big ones have to be worked out again.
static func unmake() -> void:
	for k in _made: _made[k].free()
	_made.clear(); _fan.clear(); _ram.clear()

## Colours that come in sets: [body, dark parts, metal plate, accent, lettering]
static func skin(id: String) -> Array:
	match id:
		"white": return [Kit.mat(0xe4e2dc, 0.42, 0.0, Kit.POWDER), Kit.mat(0xb9bdbd, 0.5, 0.0, Kit.PLASTIC), Kit.mat(0xd5d7d6, 0.4, 0.5, Kit.BRUSHED), Kit.mat(0x8fa6ad, 0.42, 0.0, Kit.PLASTIC), Color(0.24, 0.28, 0.30)]
		"silver": return [Kit.mat(0x9aa1a5, 0.38, 0.75, Kit.BRUSHED), Kit.mat(0x1b1f22, 0.5, 0.0, Kit.PLASTIC), Kit.mat(0xb4babd, 0.36, 0.9, Kit.BRUSHED), Mat.DARK, Color(0.10, 0.12, 0.13)]
		"red": return [Kit.mat(0x23272a, 0.46, 0.0, Kit.POWDER), Kit.mat(0x14181a, 0.5, 0.0, Kit.PLASTIC), Kit.mat(0x2b2f32, 0.4, 0.7, Kit.BRUSHED), Kit.mat(0xb3201c, 0.38, 0.1, Kit.PLASTIC), Color(0.93, 0.92, 0.88)]
		"blue": return [Kit.mat(0x223a55, 0.42, 0.2, Kit.POWDER), Kit.mat(0x121a22, 0.5, 0.0, Kit.PLASTIC), Kit.mat(0x2f4c6b, 0.38, 0.7, Kit.BRUSHED), Kit.mat(0x5fb4e0, 0.42, 0.0, Kit.PLASTIC), Color(0.93, 0.95, 0.96)]
		"gold": return [Kit.mat(0x1b1d20, 0.40, 0.3, Kit.POWDER), Kit.mat(0x101214, 0.5, 0.0, Kit.PLASTIC), Kit.mat(0x26282b, 0.36, 0.8, Kit.BRUSHED), Kit.mat(0xc9a86a, 0.30, 0.9, Kit.BRUSHED), Color(0.93, 0.86, 0.72)]
	return [Kit.mat(0x262c30, 0.46, 0.0, Kit.POWDER), Kit.mat(0x14181a, 0.5, 0.0, Kit.PLASTIC), Kit.mat(0x343b40, 0.4, 0.8, Kit.BRUSHED), Mat.CORAL, Color(0.93, 0.92, 0.88)]

static func paint(c: Dictionary) -> void:
	Mat.SHELL = Kit.mat(c.shell, 0.52, 0.0, Kit.POWDER); Mat.INNER = Kit.mat(c.inner, 0.62, 0.0, Kit.POWDER)

static func made(id: String, make: Callable) -> Node3D:
	if not _made.has(id): _made[id] = make.call()
	return (_made[id] as Node3D).duplicate()


static func at(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D:
	return Kit.at(x, y, z, rx, ry, rz)


# ---------- fan ----------
static var _fan := {}

## The chosen case fans: how wide the front ones are, how deep, and how far their screws sit from the middle.
static func fan_mm() -> int: return Parts.of("fan").get("size", 120)
static func fan_deep() -> float: return 1.5 if Parts.of("fan").get("slim", false) else 2.4
static func fan_hole() -> float: return 6.2 if fan_mm() == 140 else 5.25
## The one at the back is always 120 mm.
static func rear_fan() -> Node3D: var q: Dictionary = Parts.of("fan").duplicate(); q.erase("size"); return fan(q)

## Case fan. Air moves along +z. Returns the fan; its blades are the child called Spin.
## how: frame, blade and hub colours, and lit. Without it, the case fans that were chosen.
static func fan(how := {}, maker := "") -> Node3D:
	if how.is_empty(): how = Parts.of("fan")
	if maker == "": maker = name_of("fan")[0]
	var look: String = how.get("look", "ring") if how.lit else ""
	var key := "%s" % [[how.frame, how.blade, how.hub, look]]; var frame := Kit.mat(how.frame, 0.55, 0.0, Kit.PLASTIC); var hub := Kit.mat(how.hub, 0.42, 0.0, Kit.PLASTIC)
	if not _fan.has(key):
		var k := Kit.new()
		var holes := [Kit.circle(0, 0, 5.72, 48)]
		for a in [-1, 1]:
			for b in [-1, 1]: holes.append(Kit.circle(a * 5.25, b * 5.25, 0.22, 10))
		var face := Kit.plate(Kit.rounded(12, 12, 1.0), holes, 0.42, 0.08)
		k.add(frame, face, at(0, 0, 0.83)).add(frame, face, at(0, 0, -0.83, 0, PI, 0))
		k.add(frame, Kit.lathe([Vector2(5.72, -1.2), Vector2(5.72, 1.2), Vector2(5.95, 1.2), Vector2(5.95, -1.2)], 48, true))
		for a in [-1, 1]:
			for b in [-1, 1]:
				k.cyl(frame, 0.55, 1.7, a * 5.25, b * 5.25, 0, "z", 14)
				for e in [-1, 1]:
					k.box(Mat.RUBBER, 1.5, 1.5, 0.14, a * 5.15, b * 5.15, e * 1.26, 0.06)
					k.screw(a * 5.25, b * 5.25, e * 1.32, "z", 0.34) if e > 0 else k.cyl(Mat.STEEL, 0.3, 0.1, a * 5.25, b * 5.25, -1.34, "z", 12)
		for i in 4: # struts on the side the air leaves from
			var a := i * PI / 2 + 0.5
			k.add(frame, Kit.rbox(4.1, 0.4, 0.34, 0.1), at(cos(a) * 3.75, sin(a) * 3.75, 1.05, 0, 0, a + 0.3))
		k.cyl(frame, 2.0, 0.5, 0, 0, 1.0, "z", 40, -1, 0.08)
		k.add(Mat.RUBBER, Kit.tube([Vector3(1.7, 0.9, 1.12), Vector3(3.6, 2.2, 1.25), Vector3(5.4, 3.4, 1.2), Vector3(5.98, 3.7, 0.3)], 0.1, 6))
		fan_arrow(k)
		var r := Kit.new(); var hush: int = how.get("noise", 5)
		var vanes := Kit.blades(7 if hush < 3 else 11 if hush > 7 else 9, 1.85, 5.5, 1.5, 0.5)
		if look != "blades": r.add(Kit.mat(how.blade, 0.3), vanes)
		r.cyl(Mat.BLACK if how.frame != 0xe4e2dc else frame, 1.95, 1.4, 0, 0, -0.1, "z", 44, -1, 0.14).cyl(Mat.TIN, 1.25, 0.05, 0, 0, -0.81, "z", 40).cyl(hub, 1.08, 0.06, 0, 0, -0.82, "z", 40)
		var ring := Kit.new()
		match look:
			"blades": ring.add(Mat.CREAM, vanes)
			"frame": # a square of light on both faces
				for e in [-1, 1]:
					for a in [-1, 1]: ring.box(Mat.CREAM, 10.4, 0.22, 0.12, 0, a * 5.72, e * 1.24).box(Mat.CREAM, 0.22, 10.4, 0.12, a * 5.72, 0, e * 1.24)
			"mirror": # rings that get smaller, as in two mirrors that face each other
				for i in 3: ring.add(Mat.CREAM, Kit.torus(1.86 - i * 0.3, 0.05, 40, 5), at(0, 0, -0.86))
		for e in ([-1, 1] if look in ["", "ring", "mirror"] else []): (ring if how.lit else k).add(Mat.CREAM if how.lit else frame, Kit.torus(5.8, 0.15, 64 if how.lit else 32, 8 if how.lit else 4), at(0, 0, e * 1.26))
		_fan[key] = [k.mesh(), r.mesh()]
		if how.lit: _fan[key].append(ring.mesh()); _fan[key].append(halo(5.8 if look != "blades" else 3.7, 1.7, Transform3D.IDENTITY).mesh)
	var m: Array = _fan[key]; var g := Node3D.new()
	g.add_child(Kit.node(m[0], Kit.solid_material()))
	var spin := Node3D.new(); spin.name = "Spin"
	spin.add_child(Kit.node(m[1], Kit.solid_material(), false))
	if look != "mirror": spin.add_child(text(maker, 0.42, Color(0.98, 0.95, 0.9) if Color(how.hub * 256 + 255).get_luminance() < 0.6 else Color(0.16, 0.18, 0.2), at(0, 0, -0.87, 0, PI, 0)))
	g.add_child(spin)
	if how.lit:
		(spin if look == "blades" else g).add_child(Kit.node(m[2], glow(), false))
		for e in [-1, 1]:
			var hn := Kit.node(m[3], _halo, false); hn.position.z = e * 1.42; hn.visible = false; hn.add_to_group("halo"); g.add_child(hn)
	var big := Basis.from_scale(Vector3(1, 1, 0.625 if how.get("slim", false) else 1.0) * Vector3(1.165, 1.165, 1.0) if how.get("size", 120) == 140 else Vector3(1, 1, 0.625 if how.get("slim", false) else 1.0))
	for q: Node3D in g.get_children(): q.transform = Transform3D(big) * q.transform
	return g


## Fans under the roof, which blow up and out.
static func roof_fan() -> Node3D: var id: String = Parts.of("roof").like; name_of("fan"); return fan(Parts.LIST.fan[id], names[id][0])
static func roof_at(i: int) -> Vector3: return Vector3(-12.6 + i * 12.4, 40.8, 2.2)


## The fan that comes with a cooler or its radiator.
static func cooler_fan() -> Node3D:
	var q := Parts.of("cooler"); var maker: String = name_of("cooler")[0]
	if Parts.pick.cooler in ["twin", "low"]: return fan({"frame": 0xcdb79a, "blade": 0x6b4a3a, "hub": 0x6b4a3a, "lit": false, "noise": 2}, maker)
	match q.skin:
		"black": return fan({"frame": 0x16191b, "blade": 0x1f2427, "hub": 0x343b40, "lit": q.lit}, maker)
		"white": return fan({"frame": 0xe4e2dc, "blade": 0xf0eee8, "hub": 0xb9bdbd, "lit": q.lit}, maker)
	if q.get("style", "") == "round": return fan({"frame": 0x16191b, "blade": 0x1f2427, "hub": 0x9aa3a6, "lit": false, "noise": 9}, maker)
	return fan({"frame": 0x1e2326, "blade": 0x2b3236, "hub": 0xf0552f, "lit": q.lit}, maker)


# ---------- graphics card ----------
## Bracket at x = 0, slot edge at z = 0, the cooler hangs below the board (-y).
static func gpu() -> Node3D: return made("gpu", _gpu)
static func _gpu() -> Node3D:
	var g := Node3D.new(); var k := Kit.new(); var L := GPU_LEN; var D := GPU_DEEP
	var look := skin(Parts.of("gpu").skin); var body: Array = look[0]; var deep: Array = look[1]; var plate: Array = look[2]; var accent: Array = look[3]; var count: int = Parts.of("gpu").fans; var label := minf(13.4, L - 5.2 if count == 1 else L - 11.8)
	# circuit board and its edge contacts
	k.box(Mat.PCB, L - 1.5, 0.17, 11.2, L / 2 - 0.4, 0, 6.2)
	k.box(Mat.PCB, 8.5, 0.17, 0.9, 7.9, 0, 0.45)
	for i in 41:
		if i != 6:
			for e in [-1, 1]: k.box(Mat.GOLD, 0.13, 0.03, 0.62, 3.9 + i * 0.2, e * 0.09, 0.36)
	# back plate: brushed metal, cut-out over the last fan so air blows straight through
	var bp := Kit.rounded(L - 0.6, 12.4, 0.7)
	var vents := []
	var slits := 11 if count > 1 else 0
	for i in slits: vents.append(Kit.rounded(0.34, 8.6, 0.16, 3))
	var cuts := []
	for i in slits:
		var q := PackedVector2Array()
		for p: Vector2 in vents[i]: q.append(p + Vector2(L * 0.5 - 8.7 + i * 0.68, 0))
		cuts.append(q)
	k.add(plate, Kit.plate(bp, cuts, 0.24, 0.07), at(L / 2 + 0.1, 0.24, 6.9, -PI / 2, 0, 0))
	k.box(deep, label, 0.05, 6.4, 2.6 + label / 2, 0.49, 7.6)
	k.box(accent, label, 0.07, 0.16, 2.6 + label / 2, 0.50, 4.2)
	for p in [[1.4, 1.5], [1.4, 12.3], [L * 0.55, 1.5], [L * 0.55, 12.3], [L - 1, 1.5], [L - 1, 12.3], [minf(18.3, L - 1.6), 6.9]]: k.screw(p[0], 0.47, p[1], "y", 0.24)
	for a in ([-1, 1] if L > 25 else []):
		for b in [-1, 1]: k.screw(18.6 + a * 1.5, 0.48, 6.9 + b * 2.4, "y", 0.28)
	# bracket with ports and vents: takes three slots
	k.box(Mat.STEEL, 0.14, D + 0.1, 12.2, -1.4, -D / 2 + 0.35, 6.5, 0.05).box(Mat.STEEL, 1.35, D + 0.1, 0.14, -0.8, -D / 2 + 0.35, 12.7, 0.05)
	for i in 4:
		var hdmi: bool = i == 3
		k.box(Mat.TIN, 0.5, 0.74, 1.72, -1.6, -0.45, 2.6 + i * 2.35, 0.06).box(Mat.HOLE, 0.05, 0.5, 1.42, -1.86, -0.45, 2.6 + i * 2.35).box(Mat.SLOT if hdmi else Mat.BLACK, 0.06, 0.12, 1.1, -1.88, -0.45, 2.6 + i * 2.35)
	for j in 2:
		for i in 15: k.box(Mat.HOLE, 0.16, 1.35, 0.34, -1.41, -2.15 - j * 1.65, 1.6 + i * 0.68)
	# fins and copper heat pipes
	for i in int((L - 1.9) / 0.336): k.box(Mat.FIN, 0.05, D - 2.0, 10.6, 1.0 + i * 0.336, -D / 2 + 0.15, 6.8)
	for p in [[2.4, -1.2], [4.4, -2.4], [6.8, -1.2], [9.2, -2.4], [11.2, -1.2]]:
		k.cyl(Mat.COPPER, 0.3, L - 2.2, L / 2, p[1], p[0], "x", 14).add(Mat.COPPER, Kit.lathe([Vector2(0.3, 0), Vector2(0.24, 0.16), Vector2(0.1, 0.26), Vector2(0, 0.28)], 14), Transform3D(Kit._axis("x"), Vector3(L - 0.6, p[1], p[0])))
	# shroud: one shaped plate with three fan openings, then raised angular panels between them
	var rr := 4.72 if count != 2 else minf(4.72, L / 4 - 0.5); var three := count == 3
	var xs := [L / 2 - 10.05, L / 2 + 0.05, L / 2 + 10.15] if three else [L / 2 - rr - 0.33, L / 2 + rr + 0.37] if count == 2 else [L / 2 + 0.05]
	var holes := []
	for x: float in xs: holes.append(Kit.circle(x - L / 2, 0, rr + 0.16, 56))
	k.add(body, Kit.plate(Kit.rounded(L - 0.1, 12.7, 1.3), holes, 1.15, 0.16), at(L / 2 + 0.05, -D + 1.0, 6.9, PI / 2, 0, 0))
	for x: float in xs:
		k.add(deep, Kit.lathe([Vector2(rr + 0.16, 0), Vector2(rr + 0.16, 1.4)], 56), at(x, -D - 0.05, 6.9, -PI / 2, 0, 0))
		k.add(Mat.GUNMETAL, Kit.torus(rr + 0.24, 0.08, 72, 8), at(x, -D - 0.13, 6.9, PI / 2, 0, 0))
	for i in xs.size() - 1:
		var x := (float(xs[i]) + float(xs[i + 1])) / 2
		for e in [-1, 1]:
			var tri := PackedVector2Array([Vector2(-2.3, e * 5.9), Vector2(2.3, e * 5.9), Vector2(0.25, e * 1.9), Vector2(-0.25, e * 1.9)])
			k.add(Mat.GUNMETAL if Parts.of("gpu").skin in ["dark", "white", "silver"] else accent, Kit.plate(tri, [], 0.16, 0.06), at(x, -D - 0.12, 6.9, PI / 2, 0, 0))
			for j in 3: k.box(Mat.HOLE, 1.7 - j * 0.42, 0.04, 0.16, x, -D - 0.29, 6.9 + e * (5.2 - j * 0.5))
	for x in [0.95, L - 0.85]:
		for z in [1.4, 12.4]: k.cyl(Mat.STEEL, 0.22, 0.1, x, -D - 0.16, z, "y", 14)
	# long side facing the glass: solid rail, open fins, power socket in a recess
	k.box(body, L - 0.3, 1.5, 0.42, L / 2 + 0.05, -D + 1.45, 13.0, 0.14)
	k.box(body, 10.6, 1.5, 0.42, 5.6, -0.75, 13.0, 0.14).box(body, 8.6 if three else 5.4, 1.5, 0.42, L - (4.6 if three else 3.0), -0.75, 13.0, 0.14)
	k.box(body, 1.2, D - 1, 0.42, 0.9, -D / 2 + 0.2, 13.0, 0.14).box(body, 1.2, D - 1, 0.42, L - 0.75, -D / 2 + 0.2, 13.0, 0.14)
	k.box(accent, 0.9, 0.14, 0.1, L - 2.6, -0.4, 13.2).box(accent, 0.9, 0.14, 0.1, L - 2.6, -0.7, 13.2)
	k.box(body, 0.4, 5.2, 12.2, L + 0.0, -D / 2 + 0.25, 6.9, 0.14)
	for i in 14: k.box(Mat.HOLE, 0.06, 3.2, 0.36, L + 0.19, -D / 2 + 0.4, 2.0 + i * 0.75)
	# 12V-2x6 socket: twelve power pins and four small sense pins
	var s := gpu_socket(); var other := Vector3(-2.8, 0, 0)
	if Parts.of("gpu").plug == "16":
		k.box(Mat.BLACK, 2.5, 1.15, 1.5, s.x, s.y, s.z - 0.85, 0.05).box(Mat.HOLE, 2.1, 0.76, 0.06, s.x, s.y, s.z - 0.08)
		for i in 6:
			for j in 2: k.box(Mat.SLOT, 0.25, 0.27, 0.05, s.x - 0.8 + i * 0.32, s.y - 0.17 + j * 0.33, s.z - 0.05).cyl(Mat.GOLD, 0.06, 0.06, s.x - 0.8 + i * 0.32, s.y - 0.17 + j * 0.33, s.z - 0.02, "z", 8)
		k.box(Mat.BLACK, 0.7, 0.16, 0.5, s.x, s.y + 0.62, s.z - 0.35, 0.03)
	else: # the older plug: eight pins
		for q: Vector3 in ([s, s + other] if Parts.of("gpu").plug == "8x2" else [s]):
			k.box(Mat.BLACK, 2.5, 1.3, 1.5, q.x, q.y, q.z - 0.85, 0.05)
			for i in 8: k.box(Mat.HOLE, 0.36, 0.36, 0.04, q.x - 0.78 + (i % 4) * 0.52, q.y - 0.25 + (i >> 2) * 0.5, q.z - 0.09)
	g.add_child(k.done_wall())
	# light strip, lettering
	var strip := Kit.new(); strip.box(Mat.CREAM, L - 4.6, 0.26, 0.36, L / 2, -D + 2.55, 13.02, 0.1)
	g.add_child(strip.done_with(glow())); g.add_child(halo(0.26, 1.5, at(L / 2, -D + 2.55, 13.3), L - 4.6))
	var ink: Color = look[4]
	g.add_child(text(" ".join(PackedStringArray(name_of("gpu"))), 0.95 if L > 22 else 0.7, ink, at(1.8, -0.75, 13.23), HORIZONTAL_ALIGNMENT_LEFT))
	(g.get_child(-1) as Label3D).position.x = 1.7
	g.add_child(text(name_of("gpu")[0], minf(2.3, label * 0.2), Color(0.93, 0.92, 0.88) if Parts.of("gpu").skin != "white" else ink, at(2.6 + label / 2, 0.53, 8.0, -PI / 2, 0, 0)))
	g.add_child(text(name_of("gpu")[1], 0.62, (accent[0] as Color) * 1.35 if Parts.of("gpu").skin != "silver" else Color(0.8, 0.84, 0.86), at(2.6 + label / 2, 0.53, 5.3, -PI / 2, 0, 0)))
	# fans
	var fk := Kit.new()
	fk.add(Kit.mat(0x1c2124 if Parts.of("gpu").skin != "white" else 0xe9e7e2, 0.34), Kit.blades(11, rr * 0.3, rr * 0.955, 0.95, 0.5)).add(Mat.BLACK, Kit.torus(rr * 0.96, 0.08, 72, 6))
	fk.cyl(Mat.BLACK, rr * 0.33, 0.9, 0, 0, 0, "z", 44, -1, 0.12).cyl(Mat.GUNMETAL, rr * 0.24, 0.05, 0, 0, 0.46, "z", 44).cyl(accent, rr * 0.09, 0.06, 0, 0, 0.48, "z", 24)
	var fm := fk.mesh()
	for i in xs.size():
		var h := Node3D.new(); h.transform = at(xs[i], -D + 0.75, 6.9, PI / 2, 0, 0)
		var spin := Kit.node(fm, Kit.solid_material(), false); spin.name = "Spin"; h.add_child(spin); g.add_child(h)
	return g


static func fan_arrow(k: Kit) -> void:
	# the small arrow real fans have on their frame: which way the air goes
	for e in [-1, 1]:
		k.box(Mat.CORAL, 0.04, 0.16, 1.0, e * 6.0, -4.4, -0.2)
		k.add(Mat.CORAL, Kit.plate(PackedVector2Array([Vector2(0, 0.36), Vector2(0, -0.36), Vector2(0.6, 0)]), [], 0.04), Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(e * 6.0 + (0.02 if e > 0 else 0.02), -4.4, 0.25)))


static func gpu_socket() -> Vector3:
	return Vector3(17.4 if GPU_LEN > 25 else 14.0, -0.62, 13.05)


# ---------- motherboard ----------
static func heads() -> Dictionary:
	var y := BOARD_LOW + 0.6; var z := B.z + 0.35
	var all := {
		"CPU_FAN": Vector3(-8.6, 34.85, z), "AIO_PUMP": Vector3(-10.7, 34.85, z), "SYS_FAN1": Vector3(1.6, 34.85, z), "SYS_FAN2": Vector3(-15.2, 19.9, z),
		"SYS_FAN3": Vector3(-5.4, y, z), "SYS_FAN4": Vector3(-0.6, y, z), "F_PANEL": Vector3(3.7, y, z), "AUDIO": Vector3(-15.6, y, z), "USB3": Vector3(5.15, 21.0, z),
	}
	if Parts.of("board").fans < 4: all.erase("SYS_FAN4")
	return all


static func board_screws() -> Array:
	var o := []
	for y in [34.4, 19.0, 5.7 if Parts.atx() else 11.6]:
		for x in [-17.7, -3.0, 5.5]:
			if y > 6.0 and y < 12.0 and x == -3.0: continue # the smaller board has eight holes
			o.append(Vector2(x, y))
	return o


static func board() -> Node3D: return made("board", _board)
static func _board() -> Node3D:
	var g := Node3D.new(); var k := Kit.new(); var z := B.z; var S := SOCKET
	var W := 24.4; var H := BOARD_TOP - BOARD_LOW; var mid := (BOARD_TOP + BOARD_LOW) / 2; var full_size := Parts.atx(); var kind := Parts.socket()
	var look: String = Parts.of("board").look; var pale := look == "white"; var bare := look == "bare"
	var cool: Array = {"silver": Mat.ALU, "white": Kit.mat(0xe6e4de, 0.46, 0.1, Kit.BRUSHED), "black": Kit.mat(0x1d2023, 0.36, 0.7, Kit.BRUSHED), "bare": Mat.GUNMETAL}.get(look, Mat.ANOD); var accent: Array = {"white": Kit.mat(0x8fa6ad, 0.4), "black": Kit.mat(0xc9a86a, 0.3, 0.9, Kit.BRUSHED), "bare": Mat.GUNMETAL}.get(look, Mat.CORAL)
	var hood: Array = cool if pale or look == "black" else Mat.ANOD; var word := Color(0.24, 0.28, 0.3) if pale else Color(0.13, 0.15, 0.16) if look == "silver" else Color(0.9, 0.92, 0.92)
	k.box(Mat.PCB if not pale else Kit.mat(0xcfd0cc, 0.42), W, H, 0.17, B.x, mid, z - 0.1)
	var face := QuadMesh.new(); face.size = Vector2(W, H)
	var art := Kit.lit_material(preload("res://shaders/board.gdshader")); art.set_shader_parameter("art", preload("res://assets/board.png")); art.set_shader_parameter("part", H / 30.5); art.set_shader_parameter("pale", 1.0 if pale else 0.0)
	var fm := Kit.node(face, art, false); fm.position = Vector3(B.x, mid, z - 0.008); g.add_child(fm)
	var rnd := RandomNumberGenerator.new(); rnd.seed = 3
	# processor socket with its lever
	if kind == "O": # holes for a processor that has its own pins
		k.box(Mat.CREAM, 5.4, 6.2, 0.5, S.x, S.y, z + 0.25, 0.1)
		for a in 21:
			for b in 21:
				if maxi(absi(a - 10), absi(b - 10)) > 4: k.box(Mat.HOLE, 0.1, 0.1, 0.02, S.x - 1.8 + a * 0.18, S.y - 1.8 + b * 0.18, z + 0.5)
	else:
		var a := 3.7 if kind == "P" else 3.4; var b := 3.7 if kind == "P" else 4.2 # how wide and how high the field of contacts is
		k.box(Mat.SLOT, 5.4, 6.2, 0.5, S.x, S.y, z + 0.25, 0.1)
		k.box(Mat.GOLD, a, b, 0.04, S.x, S.y, z + 0.5)
		for j in 21: k.box(Mat.SLOT, a + 0.1, 0.07, 0.05, S.x, S.y + (j / 10.0 - 1.0) * (b / 2 - 0.05), z + 0.51).box(Mat.SLOT, 0.07, b + 0.1, 0.05, S.x + (j / 10.0 - 1.0) * (a / 2 - 0.05), S.y, z + 0.51)
		k.box(Mat.SLOT, 1.0, 0.9 if kind == "P" else 1.4, 0.08, S.x, S.y, z + 0.52)
		for e in [-1, 1]: k.box(Mat.BLACK, 4.9, 0.3, 0.36, S.x, S.y + e * (b / 2 + 0.4), z + 0.66, 0.04).box(Mat.BLACK, 0.3, b + 1.1, 0.36, S.x + e * 2.25, S.y, z + 0.66, 0.04)
	k.add(Mat.GOLD, Kit.plate(PackedVector2Array([Vector2(0, 0), Vector2(0.55, 0), Vector2(0, 0.55)]), [], 0.03), at(S.x - 2.62, S.y - 3.0, z + 0.5))
	# power stage heatsinks: cut fins, a heat pipe across the corner
	if bare: # cheap boards leave these bare
		for i in 10: k.box(Mat.CHIP, 0.9, 0.62, 0.16, -14.2, 21.1 + i * 1.04, z + 0.1, 0.02).box(Mat.TIN, 1.1, 0.4, 0.08, -14.2, 21.1 + i * 1.04, z + 0.06)
	else:
		for i in 15: k.box(cool, 2.5, 0.42, 2.4, -14.2, 20.9 + i * 0.72, z + 1.4, 0.07)
		k.box(cool, 1.7, 10.8, 1.7, -14.2, 25.9, z + 0.95, 0.1).box(accent, 0.16, 10.2, 0.06, -13.5, 25.9, z + 2.62)
	for i in 9:
		if not Parts.own_plate() and i in [1, 2, 8]: continue # room for the cooler's holes
		k.box(Mat.CHOKE, 0.9, 0.9, 0.75, -12.3, 20.9 + i * 1.02 + (1.2 if i > 4 else 0.0), z + 0.38, 0.1)
	for i in 7: k.box(Mat.CHOKE, 0.9, 0.9, 0.75, -11.0 + i * 1.02, 31.7, z + 0.38, 0.1)
	# chipset cover and two drive covers
	if full_size:
		k.box(cool, 7.0, 7.2, 0.9, 1.9, 9.6, z + 0.6, 0.18).box(accent, 7.0, 0.22, 0.05, 1.9, 7.2, z + 1.06)
		for i in 12: k.box(Mat.HOLE, 0.14, 1.8, 0.04, -0.4 + i * 0.42, 12.0, z + 1.05)
	else: k.box(cool, 7.0, 4.0, 0.9, 1.9, 14.8, z + 0.6, 0.18).box(accent, 7.0, 0.2, 0.05, 1.9, 13.4, z + 1.06)
	k.box(Mat.BLACK, 0.8, 2.3, 0.6, SSD.x + 0.25, SSD.y, z + 0.3, 0.05).box(Mat.HOLE, 0.05, 1.9, 0.16, SSD.x - 0.16, SSD.y, z + 0.42).cyl(Mat.GOLD, 0.4, 0.36, SSD.x - 8.0, SSD.y, z + 0.18, "z", 6)
	k.box(Kit.mat(0x8d969a, 0.8), 6.4, 1.9, 0.06, SSD.x - 4.2, SSD.y, z + 0.05)
	for y in ([9.6] if full_size else []):
		k.box(hood, 10.6, 2.4, 0.8, -9.8, y, z + 0.65, 0.14)
		for i in 16: k.box(Mat.HOLE, 0.12, 1.5, 0.04, -14.2 + i * 0.36, y, z + 1.05)
		k.screw(-5.1, y, z + 1.04, "z", 0.24)
	# expansion slots
	for y in ([17.4, 11.9, 7.2] if full_size else [17.4]):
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
		var x := SLOTS[i]; var m: Array = (Mat.SLOT if i % 2 else Mat.BLACK) if not pale else (Kit.mat(0xdedcd6, 0.5) if i % 2 else Kit.mat(0x9da3a4, 0.5))
		for e in [-1, 1]: k.box(m, 0.18, 13.9, 0.85, x + e * 0.29, SLOT_Y, z + 0.42, 0.05)
		k.box(Mat.HOLE, 0.5, 13.9, 0.4, x, SLOT_Y, z + 0.2)
		for n in 46:
			for e in [-1, 1]: k.box(Mat.GOLD, 0.04, 0.1, 0.3, x + e * 0.18, SLOT_Y - 6.1 + n * 0.27, z + 0.58)
		if i % 2 == 0:
			for e in [-1, 1]: k.box(Mat.DARK, 0.7, 0.8, 1.3, x, SLOT_Y + e * 7.2, z + 0.65, 0.12)
	# power plugs
	k.box(Mat.BLACK, 1.2, 5.4, 1.1, PLUG24.x, PLUG24.y, z + 0.55, 0.05).box(Mat.BLACK, 2.4, 1.2, 1.1, PLUGCPU.x, PLUGCPU.y, z + 0.55, 0.05)
	for i in 24: k.box(Mat.HOLE, 0.32, 0.32, 0.04, PLUG24.x - 0.25 + (i % 2) * 0.5, PLUG24.y - 2.4 + (i >> 1) * 0.436, z + 1.1)
	for i in 8: k.box(Mat.HOLE, 0.36, 0.36, 0.04, PLUGCPU.x - 0.78 + (i % 4) * 0.52, PLUGCPU.y - 0.25 + (i >> 2) * 0.5, z + 1.1)
	# two SATA ports on top of each other, facing the front of the case
	k.box(Mat.BLACK, 1.5, 1.7, 1.3, 5.15, SATA.y, z + 0.65, 0.05)
	for e in 2: k.box(Mat.HOLE, 0.04, 1.3, 0.34, 5.9, SATA.y, z + 0.36 + e * 0.6).box(Mat.TIN, 0.05, 0.95, 0.07, 5.91, SATA.y, z + 0.34 + e * 0.6)
	# rear port cover and ports, which poke out of the back of the case
	k.box(Mat.STEEL, 0.1, 12.6, 3.4, -20.75, 27.8, z + 1.75)
	if bare: # the sockets stand open on a cheap board
		for q in [[31.9, 3.0, 1.6], [29.1, 1.6, 3.2], [26.5, 1.6, 3.2], [24.4, 1.8, 1.8], [22.5, 1.6, 3.3]]: k.box(Mat.TIN if q[0] != 22.5 else Mat.BLACK, 2.6, q[1], q[2], -19.4, q[0], z + q[2] / 2, 0.06)
	else:
		k.box(hood, 3.3, 12.8, 3.2, -17.6, 27.8, z + 1.6, 0.3).box(Mat.SLOT, 1.9, 12.0, 2.8, -19.9, 27.8, z + 1.5)
		for i in 9: k.box(Mat.HOLE, 2.0, 0.24, 0.04, -17.6, 22.6 + i * 0.5, z + 3.2)
		k.box(accent, 2.4, 0.12, 0.05, -17.6, 28.2, z + 3.21)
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
	for c in [[-17.3, 8.6 if full_size else 16.9, 1.2, 1.2, 6], [-3.4, 18.6, 0.9, 0.9, 5], [4.6, 33.4, 0.7, 0.5, 3], [-17.0, 18.4, 0.9, 0.7, 4]]:
		k.box(Mat.CHIP, c[2], c[3], 0.16, c[0], c[1], z + 0.12, 0.02).cyl(Mat.SLOT, 0.07, 0.02, c[0] - c[2] / 2 + 0.18, c[1] + c[3] / 2 - 0.18, z + 0.21, "z", 8)
		for i in c[4]:
			for e in [-1, 1]: k.box(Mat.TIN, 0.08, 0.2, 0.05, c[0] - c[2] / 2 + (i + 0.5) * c[2] / c[4], c[1] + e * (c[3] / 2 + 0.08), z + 0.05)
	# pin headers
	var pins := func(p: Vector3, a: int, b: int):
		k.box(Mat.BLACK, a * 0.27, b * 0.27, 0.2, p.x, p.y, z + 0.1)
		for i in a:
			for j in b: k.box(Mat.GOLD, 0.07, 0.07, 0.75, p.x + (i - (a - 1) / 2.0) * 0.27, p.y + (j - (b - 1) / 2.0) * 0.27, z + 0.45)
	var hd := heads(); var ink := Color(0.86, 0.9, 0.9) if not pale else Color(0.3, 0.34, 0.36)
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
	pins.call(Vector3(-10.8, BOARD_LOW + 0.6, 0), 5, 2); pins.call(Vector3(-8, BOARD_LOW + 0.6, 0), 5, 2)
	# hundreds of tiny parts, kept clear of the big ones
	var busy := [[-12.9, -5.0, 22.9, 30.3], [-2.6, 2.7, 18.9, 34.5], [-15.8, -11.7, 20.2, 34.4], [-19.4, -15.8, 21, 34.6], [-15.6, -4.4, 6.4, 18.2], [-4.0, 6, 5.8, 18.8], [4, 6, 19, 29.5], [-16.5, -3.4, 31.0, 35.4], [-18.5, 6, 4.9, 6.9], [-17, -13.6, 18.6, 20.6], [0, 3.2, 33.6, 35.4], [-18.4, -16.1, 11.6, 17]]
	for i in 420:
		var x := rnd.randf_range(-18.2, 5.6); var y := rnd.randf_range(BOARD_LOW + 0.3, BOARD_TOP - 0.3)
		if busy.any(func(q): return x > q[0] and x < q[1] and y > q[2] and y < q[3]): continue
		var up := rnd.randf() < 0.5
		for j in rnd.randi_range(1, 4):
			var X := x + (j * 0.3 if up else 0.0); var Y := y + (0.0 if up else j * 0.3)
			k.box(Mat.BROWN if i % 3 else Mat.CHIP, 0.11 if up else 0.2, 0.2 if up else 0.11, 0.1, X, Y, z + 0.05).box(Mat.TIN, 0.12 if up else 0.05, 0.05 if up else 0.12, 0.105, X + (0.0 if up else 0.1), Y + (0.1 if up else 0.0), z + 0.05)
	for p in board_screws(): k.cyl(Mat.GOLD, 0.5, 0.03, p.x, p.y, z + 0.01, "z", 24).cyl(Mat.HOLE, 0.2, 0.03, p.x, p.y, z + 0.02, "z", 16)
	for p in mounts(): k.cyl(Mat.TIN, 0.55, 0.03, S.x + p.x, S.y + p.y, z - 0.19, "z", 20).cyl(Mat.HOLE, 0.34, 0.03, S.x + p.x, S.y + p.y, z - 0.2, "z", 16)
	for p in mounts():
		if Parts.own_plate(): k.cyl(Mat.STEEL, 0.42, 0.3, S.x + p.x, S.y + p.y, z + 0.15, "z", 14)
		else: k.cyl(Mat.TIN, 0.5, 0.03, S.x + p.x, S.y + p.y, z + 0.01, "z", 20).cyl(Mat.HOLE, 0.34, 0.03, S.x + p.x, S.y + p.y, z + 0.02, "z", 16)
	g.add_child(k.done())
	g.add_child(text(full("board"), 0.56, word, at(1.9, 9.7 if full_size else 15.1, z + 1.07)))
	g.add_child(text("PCIE x16", 0.34, ink, at(-8.0, 18.2, z + 0.02)))
	g.add_child(text("CPU_PWR", 0.32, ink, at(PLUGCPU.x + 2.2, PLUGCPU.y + 0.4, z + 0.02)))
	if not bare: g.add_child(text(name_of("board")[0], 0.9, word if hood == cool else Color(0.9, 0.92, 0.92), at(-17.6, 30.8, z + 3.22, 0, 0, PI / 2)))
	return g


# ---------- memory ----------
static var _ram: Array = []
static func ram() -> Node3D:
	if _ram.is_empty():
		var how := Parts.of("ram"); var top: float = clampf(how.mm / 10.0 - 0.35, 2.9, 4.05); var skin := Kit.mat(how.skin, 0.42, 0.6 if how.skin != 0xe4e2dc else 0.0, Kit.BRUSHED); var hue := Color(how.skin * 256 + 255).get_luminance() > 0.4
		if not how.lit: top = maxf(top, 3.3) + 0.1
		var style: String = how.get("style", "")
		var k := Kit.new(); k.box(Mat.PCB if style != "bare" else skin, 0.14, 13.3, 3.2, 0, 0, 1.75)
		for i in 46:
			var y := -6.1 + i * 0.27
			if absf(y - 0.5) > 0.2:
				for e in [-1, 1]: k.box(Mat.GOLD, 0.02, 0.16, 0.3, e * 0.08, y, 0.3)
		if style == "bare": # chips and a sticker, nothing else
			for e in [-1, 1]:
				for i in 8: k.box(Mat.CHIP, 0.12, 1.1, 1.3, e * 0.12, -5.6 + i * 1.6, 1.6, 0.02)
			for i in 7: k.box(Mat.TIN, 0.1, 0.24, 0.12, 0.1, -4.8 + i * 1.6, 0.75)
			for e in [-1, 1]: k.box(Kit.mat(0xe9e6dc, 0.6), 0.02, 5.6, 1.1, e * 0.2, 1.4, 1.6)
		if style == "fins": # tall teeth along the top
			for i in 12: k.box(skin, 0.5, 0.62, 0.7, 0, -5.9 + i * 1.07, top - 0.05, 0.06)
		for e in ([-1, 1] if style != "bare" else []):
			var hs := PackedVector2Array([Vector2(-6.6, 0.75), Vector2(6.6, 0.75), Vector2(6.6, top - 0.5), Vector2(5.4, top), Vector2(1.6, top), Vector2(0.9, top - 0.4), Vector2(-0.9, top - 0.4), Vector2(-1.6, top), Vector2(-5.4, top), Vector2(-6.6, top - 0.5)])
			var b := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)) if e > 0 else Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0))
			k.add(skin, Kit.plate(hs, [], 0.2, 0.05), Transform3D(b, Vector3(e * 0.18, 0, 0)))
			for i in 6: k.box(Mat.HOLE, 0.02, 0.14, 1.7, e * 0.385, -6.0 + i * 0.36, 2.2)
			k.box(Mat.CORAL if not hue else Mat.GUNMETAL, 0.02, 4.8, 0.1, e * 0.385, 3.6, 1.15)
		var s := Kit.new(); s.box(Mat.CREAM, 0.34, 12.6, 0.7 if style != "fins" else 0.4, 0, 0, top if style != "fins" else top - 0.15, 0.14)
		_ram = [k.mesh(), s.mesh(), top, hue or style == "bare"]
	var g := Node3D.new()
	g.add_child(Kit.node(_ram[0], Kit.solid_material())); 
	if Parts.of("ram").lit: g.add_child(Kit.node(_ram[1], glow(), false)); g.add_child(halo(0.3, 1.3, at(0, 0, _ram[2] + 0.45, 0, 0, PI / 2), 12.0))
	for e in [-1, 1]:
		var b := Basis(Vector3(0, e, 0), Vector3(0, 0, 1), Vector3(e, 0, 0))
		g.add_child(text(name_of("ram")[0], 0.8, Color(0.95, 0.94, 0.9) if not _ram[3] else Color(0.2, 0.23, 0.25), Transform3D(b, Vector3(e * 0.4, 1.4, 2.4) if Parts.of("ram").get("style", "") != "bare" else Vector3(e * 0.23, 1.4, 1.6))))
	return g


# ---------- tower cooler ----------
## Stands on the processor at the origin and grows along +z.
static func cooler() -> Node3D: return made("cooler", _cooler)
static func _cooler() -> Node3D:
	var g := Node3D.new(); var k := Kit.new(); var kind := Parts.shape()
	k.box(Mat.COPPER, 4, 4, 0.5, 0, 0, 0.25, 0.08).box(Mat.STEEL, 4.4, 4.4, 0.6, 0, 0, 0.8, 0.1)
	for e in [-1, 1]:
		k.box(Mat.STEEL, 0.9, 15.2, 0.22, e * 2.8, 0, 1.15, 0.1)
		for y in [-7.1, 7.1]:
			k.cyl(Mat.TIN, 0.7, 0.12, e * 2.8, y, 1.3, "z", 28, -1, 0.04)
	if kind == "low": (_round_cooler if Parts.of("cooler").get("style", "") == "round" else _low_cooler).call(g, k); return g
	if kind == "liquid": _pump(g, k); return g
	var tower := _tower(38); var ink := Color(0.93, 0.92, 0.88) if Parts.of("cooler").skin != "white" else Color(0.25, 0.29, 0.31); var f := cooler_fan()
	if kind == "tower":
		k.add_part(tower, Transform3D.IDENTITY); f.transform = at(4.75, 0, 9.2, 0, -PI / 2, 0)
		if Parts.of("cooler").get("both", false): var f2 := cooler_fan(); f2.transform = at(-4.75, 0, 9.2, 0, -PI / 2, 0); g.add_child(f2)
		g.add_child(text(name_of("cooler")[0], 1.25, ink, at(0, 0, 15.0, 0, 0, PI / 2)))
	else: # two towers with the fan between them
		for e in [-1, 1]:
			k.add_part(tower, at(e * 4.75, 0, 0.7, 0, 0, 0.0 if e < 0 else PI))
			for i in 5:
				var y := (i - 2) * 0.75; k.add(_tone()[1], Kit.tube([Vector3(e * 0.3, y, 0.8), Vector3(e * 2.0, y, 0.95), Vector3(e * 4.2, y, 1.5)], 0.3, 12))
			g.add_child(text(name_of("cooler")[0 if e < 0 else 1], 1.25, ink, at(e * 4.75, 0, 15.7, 0, 0, PI / 2)))
		f.transform = at(0.0, 0, 9.4, 0, -PI / 2, 0)
	g.add_child(k.done()); g.add_child(f)
	return g


## [fins, heat pipes, top plate] of the chosen cooler
static func _tone() -> Array:
	match Parts.of("cooler").skin:
		"black": var m := Kit.mat(0x2a2e31, 0.42, 0.6); return [m, m, Kit.mat(0x1b1e20, 0.4, 0.7, Kit.BRUSHED)]
		"white": var m := Kit.mat(0xe6e4de, 0.5, 0.0); return [m, m, m]
		"copper": return [Mat.COPPER, Mat.COPPER, Kit.mat(0xa8683f, 0.34, 0.9, Kit.BRUSHED)]
	return [Mat.FIN, Mat.COPPER, Mat.ANOD]


## Fins with a stepped front edge, heat pipes through them, and the wire clips that hold a fan.
static func _tower(count: int) -> Kit:
	var k := Kit.new(); var tone := _tone(); var metal: Array = tone[0]; var pipe: Array = tone[1]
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
	for i in count: k.add(metal, fin, at(0, 0, 3.4 + i * 0.3))
	for i in 5:
		var y := (i - 2) * 0.75; var Y := (i - 2) * 2.3
		for e in [-1, 1]:
			k.add(pipe, Kit.tube([Vector3(e * 0.3, y, 0.8), Vector3(e * 1.6, y, 0.95), Vector3(e * 2.1, Y * 0.7 + y * 0.3, 2), Vector3(e * 1.9, Y, 3.6), Vector3(e * 1.9, Y, 15.0)], 0.3, 12))
			k.add(pipe, Kit.lathe([Vector2(0.3, 0), Vector2(0.24, 0.16), Vector2(0.1, 0.28), Vector2(0, 0.3)], 14), at(e * 1.9, Y, 15.0))
	k.add(tone[2], Kit.plate(Kit.rounded(6.5, 12.1, 0.3), [], 0.26, 0.07), at(0, 0, 14.72))
	for e in [-1, 1]:
		k.add(Mat.TIN, Kit.tube([Vector3(6.1, e * 5.25, 3.9), Vector3(6.15, e * 5.7, 4.6), Vector3(6.1, e * 6.1, 6), Vector3(2.6, e * 6.16, 7.2), Vector3(2.3, e * 6.16, 9.2), Vector3(2.6, e * 6.16, 11.2), Vector3(6.1, e * 6.1, 12.4), Vector3(6.15, e * 5.7, 13.8), Vector3(6.1, e * 5.25, 14.5)], 0.07, 6))
	return k


## The round kind that comes in the box: a copper core, fins around it like rays, and a fan on top.
static func _round_cooler(g: Node3D, k: Kit) -> void:
	k.cyl(Mat.COPPER, 1.5, 2.6, 0, 0, 2.4, "z", 28)
	for i in 40: var a := i * TAU / 40; k.add(Mat.FIN, Kit.rbox(2.9, 0.07, 2.4), at(cos(a) * 2.9, sin(a) * 2.9, 2.6, 0, 0, a))
	k.cyl(Mat.BLACK, 1.45, 0.1, 0, 0, 3.75, "z", 24)
	for i in 4: var a := i * PI / 2 + PI / 4; k.add(Mat.BLACK, Kit.rbox(0.7, 0.5, 2.6, 0.1), at(cos(a) * 4.5, sin(a) * 4.5, 2.7, 0, 0, a))
	var f := cooler_fan(); f.transform = Transform3D(Basis(Vector3(1, 0, 0), PI) * Basis.from_scale(Vector3(0.74, 0.74, 0.8)), Vector3(0, 0, 4.9)); g.add_child(f); g.add_child(k.done())


static func _low_cooler(g: Node3D, k: Kit) -> void:
	var tone := _tone(); var metal: Array = tone[0]; var pipe: Array = tone[1]
	var fin := Kit.plate(PackedVector2Array([Vector2(-4.6, -4.5), Vector2(4.6, -4.5), Vector2(4.6, 4.5), Vector2(-4.6, 4.5)]), [], 0.05)
	for i in 9: k.add(metal, fin, at(0, 0, 1.75 + i * 0.27))
	for i in 4:
		var y := (i - 1.5) * 1.0; var Y := (i - 1.5) * 2.2
		for e in [-1, 1]: k.add(pipe, Kit.tube([Vector3(e * 0.3, y, 0.8), Vector3(e * 2.2, y, 0.9), Vector3(e * 4.9, Y, 1.5), Vector3(e * 5.1, Y, 2.6), Vector3(e * 4.4, Y, 3.1), Vector3(0, Y, 3.1)], 0.28, 10))
	var f := cooler_fan(); f.transform = Transform3D(Basis(Vector3(1, 0, 0), PI) * Basis.from_scale(Vector3(0.77, 0.77, 0.9)), Vector3(0, 0, 5.25)); g.add_child(f)
	for e in [-1, 1]: k.add(Mat.TIN, Kit.tube([Vector3(e * 4.05, -4.0, 6.5), Vector3(e * 4.85, -3.6, 5.6), Vector3(e * 4.85, 0, 3.4), Vector3(e * 4.85, 3.6, 5.6), Vector3(e * 4.05, 4.0, 6.5)], 0.07, 6))
	g.add_child(k.done())


## Where the radiator hangs under the roof, and how long it is.
static func rad_len() -> float: return Parts.of("cooler").get("rad", 240) / 10.0 + 3.7
static func rad_at() -> Vector3: return Vector3(-0.5 if Parts.of("cooler").get("rad", 240) == 360 else -3.6, 40.9, 2.2)
## The two hoses: [where they leave the radiator, where they enter the pump], and which way they point there.
static func hose_ends() -> Array:
	var o := []; var c := rad_at() + Vector3(rad_len() / 2 - 1.0, -1.2, 0)
	for e in [-1, 1]: o.append([c + Vector3(0, 0, e * 1.3), Vector3(3.0, e * 1.35, 3.0)])
	return o


## Pump and cold plate of a liquid cooler. Sits on the processor like the others.
static func _pump(g: Node3D, k: Kit) -> void:
	var q := Parts.of("cooler"); var body: Array = Kit.mat(0xe4e2dc, 0.45, 0.0, Kit.PLASTIC) if q.skin == "white" else Mat.DARK
	k.cyl(body, 3.3, 3.6, 0, 0, 2.9, "z", 48, -1, 0.3).cyl(Mat.GLOSS, 2.75, 0.06, 0, 0, 4.72, "z", 44)
	for e in [-1, 1]:
		k.cyl(Mat.DARK, 0.75, 1.0, 3.2, e * 1.35, 3.0, "x", 20, -1, 0.1).cyl(Mat.TIN, 0.6, 0.3, 3.75, e * 1.35, 3.0, "x", 20)
		k.box(Mat.STEEL, 1.6, 0.8, 0.22, e * 2.4, 3.6, 1.2, 0.05).box(Mat.STEEL, 1.6, 0.8, 0.22, e * 2.4, -3.6, 1.2, 0.05)
	g.add_child(k.done())
	if q.lit: g.add_child(Kit.new().add(Mat.CREAM, Kit.torus(3.0, 0.13, 48, 6), at(0, 0, 4.72)).done_with(glow())); g.add_child(halo(3.0, 1.2, at(0, 0, 4.9)))
	if q.get("face", false): # a small screen
		g.add_child(text("38°", 2.0, Color(0.72, 0.9, 1.0), at(0, 0.25, 4.77))); g.add_child(text("water", 0.6, Color(0.55, 0.68, 0.74), at(0, -1.35, 4.77)))
	else: g.add_child(text(name_of("cooler")[0], 0.72, Color(0.93, 0.92, 0.88), at(0, 0, 4.77)))


## Radiator with its fans underneath, blowing up through it. Its origin is the middle of the radiator.
static func radiator() -> Node3D: return made("radiator", _radiator)
static func _radiator() -> Node3D:
	var g := Node3D.new(); var k := Kit.new(); var L := rad_len(); var q := Parts.of("cooler"); var n: int = q.rad / 120
	var body: Array = Kit.mat(0xe4e2dc, 0.5, 0.0, Kit.POWDER) if q.skin == "white" else Kit.mat(0x1c2022, 0.5, 0.0, Kit.POWDER); var fin: Array = Kit.mat(0xc9cbc8, 0.45, 0.4) if q.skin == "white" else Kit.mat(0x32383b, 0.42, 0.6)
	for e in [-1, 1]:
		k.box(body, 1.8, 2.7, 12.0, e * (L / 2 - 0.9), 0, 0, 0.25).box(body, L - 2, 2.7, 0.24, 0, 0, e * 5.88, 0.05)
	for i in 8: k.box(fin, L - 3.4, 2.0, 0.24, 0, 0, -4.55 + i * 1.3)
	for i in int((L - 3.6) / 0.4): k.box(fin, 0.05, 1.9, 11.3, -L / 2 + 1.9 + i * 0.4, 0, 0)
	for p in hose_ends(): var c: Vector3 = p[0] - rad_at(); k.cyl(Mat.DARK, 0.72, 0.9, c.x, c.y - 0.3, c.z, "y", 20, -1, 0.1)
	var glows := Kit.new(); var blow := Basis(Vector3(1, 0, 0), -PI / 2) # a fan's own +z becomes up
	for i in n:
		var one := cooler_fan(); var parts := one.get_children(); var to := Transform3D(blow, Vector3((i - (n - 1) / 2.0) * 12.05, -2.62, 0))
		k.add_mesh((parts[0] as MeshInstance3D).mesh, to)
		if q.lit: glows.add_mesh((parts[2] as MeshInstance3D).mesh, to)
		var hold := Node3D.new(); hold.transform = to; var spin := Kit.node(((parts[1] as Node3D).get_child(0) as MeshInstance3D).mesh, Kit.solid_material(), false); spin.name = "Spin"; hold.add_child(spin); g.add_child(hold); one.free()
	g.add_child(k.done())
	if q.lit: g.add_child(glows.done_with(glow()))
	return g


# ---------- case ----------
static func pc_case() -> Node3D: return made("pc_case", _pc_case)
static func _pc_case() -> Node3D:
	var g := Node3D.new(); var k := Kit.new()
	var W := X1 - X0; var H := Y1 - Y0; var D := Z1 - Z0
	var cx := (X0 + X1) / 2; var cy := (Y0 + Y1) / 2; var cz := (Z0 + Z1) / 2
	# tray the board screws onto, with cable openings and rubber around them
	var ho := []; var grom := [[9.2, 26.0, 1.7, 7.0], [9.2, 15.0, 1.7, 5.4], [-12.7, 37.4, 3.4, 1.3], [-1.0, 37.4, 3.4, 1.3]]
	for q in grom: ho.append(_shift(Kit.rounded(q[2], q[3], 0.5, 4), q[0], q[1]))
	for y in range(8 if Y0 < 0 else 14, 40, 3): ho.append(_shift(Kit.rounded(0.35, 1.3, 0.16, 3), 12.4, y))
	k.add(Mat.INNER, Kit.plate(Kit.rect(cx, (SHROUD + 42.4) / 2, W - 1.0, 42.4 - SHROUD), ho, 0.24, 0.04), at(0, 0, TRAY + 0.86))
	for q in grom:
		k.add(Mat.RUBBER, Kit.plate(Kit.rounded(q[2] + 0.5, q[3] + 0.5, 0.7, 4), [Kit.rounded(q[2] - 0.3, q[3] - 0.3, 0.4, 4)], 0.22, 0.08), at(q[0], q[1], TRAY + 1.0))
		var tall: bool = q[3] > q[2]
		for i in 5:
			var t := (i / 4.0 - 0.5) * 0.8
			k.box(Mat.RUBBER, q[2] * (1.0 if tall else 0.12), q[3] * (0.12 if tall else 1.0), 0.05, q[0] + (0.0 if tall else t * q[2]), q[1] + (t * q[3] if tall else 0.0), TRAY + 1.02)
	for p in board_screws():
		if p != MISSING: k.cyl(Mat.GOLD, 0.34, 1.2, p.x, p.y, B.z - 0.75, "z", 6)
	for q in [[13.5, 39.5], [X1 - 3, 39.5], [X1 - 3, SHROUD + 3], [-19, 41]]: k.cyl(Mat.INNER, 0.4, 0.1, q[0], q[1], TRAY + 1.12, "z", 18, -1, 0.05)
	# floor, roof frame, roof slats
	k.box(Mat.SHELL, W, 0.6, D, cx, Y0 + 0.3, cz, 0.2)
	for z in [Z0 + 1, Z1 - 1.1]: k.box(Mat.SHELL, W, 0.9, 2.2, cx, Y1 - 0.45, z, 0.35)
	for x in [X0 + 1.2, X1 - 1.2]: k.box(Mat.SHELL, 2.4, 0.9, D, x, Y1 - 0.45, cz, 0.35)
	var box := Parts.of("case")
	if box.roof == 0: k.box(Mat.SHELL, W - 4, 0.42, D - 3.8, cx, Y1 - 0.4, cz)
	else: k.box(Mat.MESH, W - 4.4, 0.1, D - 3.8, cx, Y1 - 0.75, cz)
	for i in (int((W - 4.3) / 1.545) if box.roof > 0 else 0): k.box(Mat.SHELL, 0.7, 0.42, D - 4, X0 + 2.95 + i * 1.545, Y1 - 0.4, cz, 0.12)
	# front: pillars, and rails with the holes the fans are screwed to. The panel that covers them comes off, see front()
	for e in [-1, 1]: k.box(Mat.INNER, 0.22, H - 3, 1.5, X1 - 0.71, cy, e * fan_hole())
	for q in front_fans():
		for a in [-1, 1]:
			for b in [-1, 1]: k.cyl(Mat.HOLE, 0.3, 0.03, X1 - 0.6, q.y + a * fan_hole(), b * fan_hole(), "x", 14)
	for z in [Z0 + 0.9, Z1 - 1.0]: k.box(Mat.SHELL, 0.9, H, 2, X1 - 0.1, cy, z, 0.35)
	for y in [Y0 + 1.0, Y1 - 1.2]: k.box(Mat.SHELL, 0.9, 2, D, X1 - 0.1, y, cz, 0.35)
	# back wall: fan opening, ports, card slots, power supply
	var slots_all := 7 if Y0 < 0 else 4; var slot_low := 17.6 - (slots_all - 1) * 2.03 - 0.22 - (0.0 if Y0 < 0 else 0.4)
	var zc := func(z: float) -> float: return z - cz
	var wall := [Kit.circle(zc.call(1.8), 29.4 - cy, 5.75, 40), Kit.rect(zc.call(-7.0), 27.8 - cy, 3.5, 12.9), Kit.rect(zc.call(-1.6), (18.6 + slot_low) / 2 - cy, 13.4, 18.6 - slot_low), Kit.rect(zc.call(-1.5), PSU_AT.y - cy, 12.7, 8.2)]
	k.add(Mat.SHELL, Kit.plate(Kit.rounded(D, H, 0.3), wall, 0.3, 0.06), at(X0 + 0.15, cy, cz, 0, -PI / 2, 0))
	for i in range(Parts.of("gpu").slots, slots_all):
		var y := 17.6 - i * 2.03 # above these the card's own bracket goes
		k.add_part(slot_cover_shape(), at(X0, y, 0)).screw(X0 + 0.5, y, 5.08, "z", 0.36)
	for r in 5: k.add(Mat.STEEL, Kit.torus(1 + r * 1.15, 0.07, 40, 6), at(X0 - 0.1, 29.4, 1.8, 0, PI / 2, 0))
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
	if Parts.disk() == "hdd": # a cage for one hard drive, open at the back
		var q := disk_at()
		for e in [-1, 1]: k.box(Mat.INNER, 15.2, 0.14, 10.8, q.x, q.y + e * 1.62, q.z, 0.04)
		k.box(Mat.INNER, 15.2, 3.3, 0.14, q.x, q.y, q.z + 5.45)
	# ports on the roof, feet
	k.box(Mat.BLACK, 1.5, 0.1, 0.62, X1 - 2.4, Y1 + 0.0, 4.6, 0.03).box(Mat.TIN, 1.1, 0.12, 0.16, X1 - 2.4, Y1 + 0.01, 4.6).box(Mat.BLACK, 1.5, 0.1, 0.62, X1 - 2.4, Y1, 2.8, 0.03).box(Mat.TIN, 1.1, 0.12, 0.16, X1 - 2.4, Y1 + 0.01, 2.8).box(Mat.BLACK, 1.0, 0.1, 0.44, X1 - 2.4, Y1, 1.2, 0.03)
	match box.get("extra", ""):
		"handles": # bent tubes along both edges of the roof
			for z in [Z0 + 1.2, Z1 - 1.3]: k.add(Mat.BLACK, Kit.tube([Vector3(X0 + 2.5, Y1 - 0.4, z), Vector3(X0 + 3.2, Y1 + 2.6, z), Vector3(X0 + 6, Y1 + 3.6, z), Vector3(X1 - 9, Y1 + 3.6, z), Vector3(X1 - 6.2, Y1 + 2.6, z), Vector3(X1 - 5.5, Y1 - 0.4, z)], 0.62, 10))
		"feet": # two wooden rails
			for z in [Z0 + 3, 8.0]: k.box(Kit.mat(0x9a6a42, 0.5), W - 5, 1.1, 1.8, cx, Y0 - 0.45, z, 0.3)
	for x in ([-17.0, X1 - 4] if box.get("extra", "") != "feet" else []):
		for z in [Z0 + 3, 8.0]: k.cyl(Mat.DARK, 1.5, 0.8, x, Y0 - 0.4, z, "y", 28, -1, 0.1).cyl(Mat.RUBBER, 1.6, 0.3, x, Y0 - 0.85, z, "y", 28)
	var shell := k.done_wall(); shell.layers = 1; g.add_child(shell)
	# only the tray, the lower cover and the front throw shadows: a roof shadow would hide the work
	var t := Kit.new(); t.box(Mat.INNER, W - 1, 42 - SHROUD, 0.3, cx, (42 + SHROUD) / 2, TRAY + 0.5).box(Mat.SHELL, L - X0 - 1, 0.3, 21, (L + X0) / 2, SHROUD - 0.8, 1.2).box(Mat.SHELL, W - 1, 0.3, D - 1, cx, Y0 + 0.5, cz).box(Mat.SHELL, 0.4, H - 1, D - 1, X1 + 0.1, cy, cz)
	var caster := t.done(); caster.layers = 2; g.add_child(caster)
	var ring := Kit.new(); ring.add(Mat.CREAM, Kit.torus(1.1, 0.1, 40, 8), at(X1 - 2.4, Y1 + 0.1, 8.2, PI / 2, 0, 0)); g.add_child(ring.done_with(glow()))
	g.add_child(text(full("case"), 0.8, Color(0.42, 0.44, 0.43) if Color(Parts.of("case").shell * 256 + 255).get_luminance() > 0.4 else Color(0.8, 0.83, 0.84), at(11.0, SHROUD - 2.0, 12.37)))
	return g


## The front panel, which comes off so the fans can go in.
static func front() -> Node3D:
	var pane: MeshInstance3D
	var k := Kit.new(); var H := Y1 - Y0; var D := Z1 - Z0; var cy := (Y0 + Y1) / 2; var cz := (Z0 + Z1) / 2
	match Parts.of("case").style:
		"mesh":
			for i in int((H - 3.6) / 0.6): k.box(Mat.MESH, 0.1, 0.12, D - 3.6, X1, Y0 + 2.1 + i * 0.6, cz)
			for i in 31: k.box(Mat.MESH, 0.1, H - 4, 0.12, X1, cy, Z0 + 2 + i * 0.6)
		"wood":
			var wood := [Kit.mat(0x9a6a42, 0.5), Kit.mat(0x8c5d39, 0.5), Kit.mat(0xa5744a, 0.5)]
			for i in 9: k.box(wood[i % 3], 0.8, H - 3.4, 1.55, X1 + 0.15, cy, Z0 + 3.0 + i * 2.53, 0.22)
			for y in [Y0 + 3, cy, Y1 - 3]: k.box(Mat.BLACK, 0.2, 0.8, D - 4, X1 - 0.3, y, cz)
		"bars": # narrow metal bars with air between them
			for i in 13: k.box(Mat.SHELL, 1.1, H - 3.4, 0.7, X1 + 0.2, cy, Z0 + 2.5 + i * 1.77, 0.2)
			for y in [Y0 + 3, cy, Y1 - 3]: k.box(Mat.BLACK, 0.2, 0.8, D - 4, X1 - 0.3, y, cz)
		"office": # a flat plastic face with a drive bay from the old days and one grille
			k.box(Mat.SHELL, 0.7, H - 2.4, D - 2.6, X1 + 0.2, cy, cz, 0.25)
			for i in 11: k.box(Mat.BLACK, 0.12, 0.42, 11.4, X1 + 0.56, 22.6 + i * 1.08, 0)
			k.box(Mat.INNER, 0.16, 3.6, 14.6, X1 + 0.56, Y1 - 4.8, 0, 0.1).box(Mat.BLACK, 0.06, 0.16, 13.6, X1 + 0.66, Y1 - 5.9, 0).box(Mat.TIN, 0.1, 0.3, 1.0, X1 + 0.64, Y1 - 6.1, 5.6)
		"honey": # six-sided holes
			var h := H - 4.0; var w := D - 3.8; var step := 2.5
			for row in int(h / (step * 0.866)) + 1:
				var y := cy - h / 2 + 0.3 + row * step * 0.866
				for i in int(w / step) + 1:
					var z := cz - w / 2 + (i + (0.5 if row % 2 else 0.0)) * step
					if z > cz + w / 2: continue
					k.box(Mat.SHELL, 0.4, 1.5, 0.34, X1, y, z)
					for e in [-1, 1]: # the two arms of a Y
						if absf(z + e * step * 0.25 - cz) < w / 2 and y + 1.0 < cy + h / 2: k.add(Mat.SHELL, Kit.rbox(0.4, 0.34, 1.5), Transform3D(Basis(Vector3(1, 0, 0), -e * PI / 6), Vector3(X1, y + 1.05, z + e * step * 0.26)))
			for y in [cy - h / 2, cy + h / 2]: k.box(Mat.SHELL, 0.6, 0.6, w, X1, y, cz)
			for z in [cz - w / 2, cz + w / 2]: k.box(Mat.SHELL, 0.6, h, 0.6, X1, cy, z)
		"rings": # one round opening for each fan
			var holes := front_fans().map(func(q): return _shift(Kit.circle(0, 0, 5.7, 44), -cz, q.y - cy))
			k.add(Mat.SHELL, Kit.plate(Kit.rounded(D - 2.6, H - 2.6, 1.2), holes, 0.5, 0.1), at(X1 + 0.1, cy, cz, 0, PI / 2, 0))
			for q in front_fans():
				k.add(Mat.CORAL, Kit.torus(5.75, 0.2, 44, 6), at(X1 + 0.4, q.y, 0, 0, PI / 2, 0))
				for i in 3: k.add(Mat.MESH, Kit.torus(1.5 + i * 1.4, 0.07, 36, 5), at(X1 + 0.1, q.y, 0, 0, PI / 2, 0))
				for i in 2: k.box(Mat.MESH, 0.1, 11.2 if i else 0.14, 0.14 if i else 11.2, X1 + 0.1, q.y, 0)
		"cloth": # thin cloth in a frame, with a leather tab at the top
			var weave := Kit.mat(0x767c7b, 0.95)
			for i in int((H - 4.4) / 0.42): k.box(weave if i % 2 else Kit.mat(0x868c8a, 0.95), 0.3, 0.38, D - 4.4, X1 + 0.12, Y0 + 2.4 + i * 0.42, cz)
			for y in [Y0 + 1.9, Y1 - 2.0]: k.box(Mat.SHELL, 0.9, 0.7, D - 3.2, X1 + 0.1, y, cz, 0.2)
			for z in [Z0 + 1.9, Z1 - 2.0]: k.box(Mat.SHELL, 0.9, H - 3.6, 0.7, X1 + 0.1, cy, z, 0.2)
			k.box(Kit.mat(0x9a6a42, 0.6), 0.3, 2.4, 1.6, X1 + 0.45, Y1 - 3.0, 7.5, 0.1)
		"wave": # upright fins whose depth runs in a wave
			for i in 17:
				var z := Z0 + 2.4 + i * 1.34; var deep := 1.3 + 0.8 * sin(i * 0.62)
				k.box(Mat.SHELL, deep, H - 3.4, 0.45, X1 - 0.4 + deep / 2, cy, z, 0.12)
			for y in [Y0 + 3, cy, Y1 - 3]: k.box(Mat.BLACK, 0.2, 0.8, D - 4, X1 - 0.3, y, cz)
		"solid": # a closed door; the air comes in through slits at both sides
			k.box(Mat.SHELL, 0.8, H - 2.6, D - 6.2, X1 + 0.35, cy, cz, 0.3)
			for z in [Z0 + 2.3, Z1 - 2.3]:
				k.box(Mat.BLACK, 0.3, H - 3.4, 1.7, X1 - 0.2, cy, z)
				for i in int((H - 5.0) / 1.1): k.box(Mat.SHELL, 0.5, 0.34, 1.7, X1 + 0.05, Y0 + 2.9 + i * 1.1, z)
		"grid": # big diamond holes
			var a := H / 2 - 1.8; var b := D / 2 - 1.7
			for e in [-1, 1]:
				for i in range(-17, 18):
					var from := Vector2(-b, i * 2.6 - e * b); var to := Vector2(b, i * 2.6 + e * b) # across, up
					var t0 := (clampf(from.y, -a, a) - from.y) / (to.y - from.y); var t1 := (clampf(to.y, -a, a) - from.y) / (to.y - from.y)
					if t1 - t0 < 0.02: continue
					var p := from.lerp(to, t0); var q := from.lerp(to, t1); var c := (p + q) / 2
					k.add(Mat.SHELL, Kit.rbox(0.4, 0.42, p.distance_to(q)), Transform3D(Basis(Vector3(1, 0, 0), -(q - p).angle()), Vector3(X1 + 0.05 + e * 0.1, cy + c.y, cz + c.x)))
			for y in [cy - a, cy + a]: k.box(Mat.SHELL, 0.5, 0.6, b * 2, X1, y, cz)
			for z in [cz - b, cz + b]: k.box(Mat.SHELL, 0.5, a * 2, 0.6, X1, cy, z)
		"glass": # you see the fans through it; air slips in along the edges
			var gm := ShaderMaterial.new(); gm.shader = preload("res://shaders/glass.gdshader"); gm.set_shader_parameter("lamps", Kit.lamps())
			pane = Kit.new().box(Mat.DARK, 0.4, H - 5.4, D - 5.4, X1 + 0.35, cy, cz, 0.12).done_with(gm)
			for y in [Y0 + 2.6, Y1 - 2.8]: k.box(Mat.GLOSS, 0.12, 0.7, D - 5.6, X1 + 0.1, y, cz)
			for z in [Z0 + 2.4, Z1 - 2.5]: k.box(Mat.GLOSS, 0.12, H - 5.4, 0.7, X1 + 0.1, cy, z)
			for y in [Y0 + 4, Y1 - 4.2]:
				for z in [Z0 + 3.4, Z1 - 3.5]: k.cyl(Mat.STEEL, 0.45, 0.9, X1 + 0.1, y, z, "x", 14)
		_:
			for i in int((H - 4.4) / 1.7): k.add(Mat.SHELL, Kit.rbox(1.5, 0.35, D - 3.4, 0.12), at(X1 + 0.1, Y0 + 3.0 + i * 1.7, cz, 0, 0, 0.5))
			for z in [Z0 + 2.1, Z1 - 2.1]: k.box(Mat.SHELL, 0.7, H - 3.4, 0.6, X1, cy, z, 0.1)
	var out := k.done()
	if pane: out.add_child(pane)
	return out


static func _shift(l: PackedVector2Array, x: float, y: float) -> PackedVector2Array:
	var o := PackedVector2Array()
	for p in l: o.append(p + Vector2(x, y))
	return o


## Tinted glass side, with the painted border real ones have.
static func glass() -> Node3D:
	var g := Node3D.new(); var w := X1 - X0 - 0.3; var h := Y1 - Y0 - 0.3
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/glass.gdshader"); m.set_shader_parameter("lamps", Kit.lamps())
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


# ---------- parts the player handles ----------
static func screw(r := 0.4, long := 0.8) -> Node3D:
	var k := Kit.new(); k.screw(0, 0, 0, "z", r).cyl(Mat.STEEL, r * 0.42, long, 0, 0, -long / 2, "z", 10)
	return k.done()


static func thumbscrew() -> Node3D:
	var k := Kit.new(); k.cyl(Mat.STEEL, 0.7, 0.8, 0, 0, 0.4, "z", 24, -1, 0.1).cyl(Mat.STEEL, 0.2, 0.9, 0, 0, -0.4, "z", 10)
	k.box(Mat.HOLE, 0.9, 0.16, 0.04, 0, 0, 0.8).box(Mat.HOLE, 0.16, 0.9, 0.04, 0, 0, 0.8)
	for i in 18: k.box(Mat.TIN, 0.08, 0.08, 0.6, cos(i * TAU / 18) * 0.7, sin(i * TAU / 18) * 0.7, 0.4)
	return k.done()


static func standoff() -> Node3D:
	return Kit.new().cyl(Mat.GOLD, 0.34, 1.2, 0, 0, 0, "z", 6).cyl(Mat.HOLE, 0.16, 0.02, 0, 0, 0.6, "z", 12).done()


static func lever() -> Node3D:
	return Kit.new().cyl(Mat.STEEL, 0.14, 5.6, 0, -2.8, 0.1, "y", 10).cyl(Mat.STEEL, 0.14, 1.0, 0.4, -5.6, 0.1, "x", 10).box(Mat.BLACK, 0.5, 1.1, 0.4, 0, -5.2, 0.1, 0.1).done()


## Metal frame that holds the processor down. Hinge at the origin.
static func cover() -> Node3D:
	var hole := Kit.rounded(3.5, 3.5, 0.2, 2) if Parts.socket() == "P" else Kit.rounded(3.0, 4.1, 0.2, 2)
	return Kit.new().add(Mat.STEEL, Kit.plate(Kit.rounded(5.2, 5.6, 0.3), [hole], 0.14, 0.04), at(0, -2.75, 0)).box(Mat.STEEL, 1.4, 0.5, 0.1, 0.9, -5.7, 0.07).done()


static func cap() -> Node3D:
	var g := Kit.new().box(Mat.BLACK, 4.3, 4.3, 0.3, 0, -2.75, 0.25, 0.1).box(Mat.SLOT, 2, 0.5, 0.3, 0, -4.6, 0.4, 0.08).done()
	g.add_child(text("DO NOT TOUCH PINS", 0.34, Color(0.8, 0.84, 0.84), at(0, -2.75, 0.42)))
	return g


static func cpu() -> Node3D:
	var k := Kit.new(); var kind := Parts.socket(); var half := Vector2(2.0, 2.0)
	if kind == "P":
		k.box(Kit.mat(0x1f6650, 0.42), 4, 4, 0.16, 0, 0, 0.08)
		var o := PackedVector2Array(); var q := 1.8; var n := 0.42
		for i in 4:
			var a := i * PI / 2
			for v in [[-q + 0.2, -q], [-0.62, -q], [-0.45, -q + n], [0.45, -q + n], [0.62, -q], [q - 0.2, -q]]: o.append(Vector2(v[0], v[1]).rotated(a))
		k.add(Mat.ALU, Kit.plate(o, [], 0.28, 0.06), at(0, 0, 0.18))
		for i in 4:
			for j in 4:
				var p := Vector2(-0.3 + j * 0.2, -1.6).rotated(i * PI / 2); k.box(Mat.BROWN if j % 3 else Mat.TIN, 0.12, 0.12, 0.1, p.x, p.y, 0.2)
		k.box(Mat.GOLD, 3.7, 3.7, 0.03, 0, 0, -0.01)
	elif kind == "O": # this one has the pins itself
		k.box(Kit.mat(0x2b6a4a, 0.42), 4, 4, 0.16, 0, 0, 0.08).add(Mat.ALU, Kit.plate(Kit.rounded(3.7, 3.7, 0.25), [], 0.28, 0.06), at(0, 0, 0.18))
		for a in 21:
			for b in 21:
				if maxi(absi(a - 10), absi(b - 10)) > 4: k.box(Mat.GOLD, 0.05, 0.05, 0.3, -1.8 + a * 0.18, -1.8 + b * 0.18, -0.15)
	else: # taller than it is wide, with two notches in each long side
		half = Vector2(1.875, 2.25)
		k.add(Kit.mat(0x2f6b3c, 0.42), Kit.plate(PackedVector2Array([Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, 1.0), Vector2(half.x - 0.18, 1.1), Vector2(half.x - 0.18, 1.3), Vector2(half.x, 1.4), Vector2(half.x, half.y), Vector2(-half.x, half.y), Vector2(-half.x, 1.4), Vector2(-half.x + 0.18, 1.3), Vector2(-half.x + 0.18, 1.1), Vector2(-half.x, 1.0)]), [], 0.16), at(0, 0, 0.0))
		k.add(Mat.ALU, Kit.plate(Kit.rounded(3.5, 3.4, 0.2), [], 0.1, 0.03), at(0, 0, 0.16)).add(Mat.ALU, Kit.plate(Kit.rounded(2.9, 3.9, 0.3), [], 0.28, 0.06), at(0, 0, 0.18))
		k.box(Mat.GOLD, 3.4, 4.1, 0.03, 0, 0, -0.01)
	k.add(Mat.GOLD, Kit.plate(PackedVector2Array([Vector2(0.03, 0.03), Vector2(0.6, 0.03), Vector2(0.03, 0.6)]), [], 0.03), at(-half.x, -half.y, 0.155))
	var g := k.done(); var ink := Color(0.28, 0.31, 0.32)
	g.add_child(text(name_of("cpu")[0], 0.62, ink, at(0, 0.62, 0.47))); g.add_child(text(name_of("cpu")[1], minf(0.36 if kind == "P" else 0.3, (4.3 if kind == "P" else 5.0) / (name_of("cpu")[1] as String).length()), ink, at(0, 0.02, 0.47))); g.add_child(text("100-000PCB", 0.22, ink, at(0, -0.5, 0.47)))
	return g


static func ssd() -> Node3D:
	var how := Parts.of("drive"); var paper := Color(how.get("label", 0xe9e6dc) * 256 + 255)
	var k := Kit.new(); k.box(Mat.PCB if not how.has("pcb") else Kit.mat(how.pcb, 0.4), 8, 2.2, 0.1, -4, 0, 0).box(Mat.CHIP, 1.6, 1.5, 0.14, -5.7, 0, 0.12, 0.03).box(Mat.CHIP, 1.6, 1.5, 0.14, -3.8, 0, 0.12, 0.03).box(Mat.TIN, 1.1, 1.1, 0.12, -1.9, 0, 0.11, 0.03)
	for i in 18:
		if i != 13: k.box(Mat.GOLD, 0.36, 0.07, 0.12, -0.15, -0.95 + i * 0.11, 0)
	for i in 12: k.box(Mat.BROWN, 0.1, 0.16, 0.08, -0.9 - (i % 4) * 0.18, -0.7 + (i >> 2) * 0.6, 0.08)
	k.cyl(Mat.GOLD, 0.34, 0.11, -7.95, 0, 0, "z", 18)
	k.box(Mat.CREAM if not how.has("label") else Kit.mat(how.label, 0.6), 3.7, 1.5, 0.02, -4.75, 0, 0.2)
	var g := k.done(); g.add_child(text("\n".join(PackedStringArray(name_of("drive"))), 0.42, Color(0.13, 0.15, 0.16) if paper.get_luminance() > 0.35 else Color(0.95, 0.94, 0.9), at(-4.75, 0, 0.215)))
	return g


## The second drive. Its origin is its middle; a SATA SSD hangs flat behind the board, a hard drive lies in the cage.
static func disk_at() -> Vector3: return Vector3(-12, 19.5, -10.72) if Parts.disk() != "hdd" else Vector3(9.0, Y0 + 3.0, -3.4)
static func disk() -> Node3D:
	var k := Kit.new(); var g: Node3D; var kind := Parts.disk(); var word := name_of("disk"); var sheet := Kit.mat(0xe9e6dc, 0.6)
	if kind != "hdd": # on its little sled
		k.box(Mat.DARK, 12.4, 7.6, 0.14, -0.6, 0, 0.42, 0.05).box(Mat.DARK, 1.2, 2.2, 0.14, -6.3, 0, 0.42, 0.05)
		for e in [-1, 1]: k.box(Mat.DARK, 10.4, 0.14, 0.5, 0, e * 3.72, 0.2, 0.04)
		if kind == "none":
			for e in [-1, 1]:
				for x in [-3.6, 3.6]: k.cyl(Mat.HOLE, 0.22, 0.02, x, e * 2.6, 0.34, "z", 14)
			return k.done()
		k.box(Kit.mat(0x23282c, 0.4, 0.6, Kit.BRUSHED), 10.0, 6.98, 0.68, 0, 0, 0, 0.12).box(sheet, 6.6, 4.4, 0.02, -0.4, 0, -0.35).box(Mat.CORAL, 6.6, 0.5, 0.022, -0.4, -1.95, -0.352)
		for q in [[1.75, 1.3], [-0.75, 2.4]]: k.box(Mat.BLACK, 0.1, q[1], 0.42, 4.98, q[0], 0).box(Mat.GOLD, 0.06, q[1] - 0.25, 0.06, 5.02, q[0], 0.02)
		g = k.done()
		for i in 2: g.add_child(text(word[i], 0.62 if i == 0 else 0.9, Color(0.13, 0.15, 0.16), at(-0.4, 1.1 - i * 1.4, -0.365, 0, PI, 0)))
		return g
	k.box(Mat.ALU, 14.7, 1.9, 10.16, 0, -0.3, 0, 0.14).box(Mat.TIN, 14.3, 0.7, 9.8, 0, 0.95, 0, 0.12).box(sheet, 9.6, 0.02, 7.4, 0.6, 1.31, 0).box(Mat.CORAL, 9.6, 0.022, 0.7, 0.6, 1.312, 3.3)
	k.box(Mat.DARK, 14.9, 2.5, 0.5, 0, 0, -5.15, 0.12).box(Mat.CORAL, 2.6, 1.0, 0.3, 5.4, 0, -5.45, 0.1) # the sled's grip
	for q in [[-2.4, 1.3], [0.1, 2.4]]: k.box(Mat.BLACK, 0.1, 0.42, q[1], -7.36, -0.5, q[0]).box(Mat.GOLD, 0.06, 0.06, q[1] - 0.25, -7.4, -0.48, q[0])
	g = k.done(); g.add_child(text(" ".join(PackedStringArray(word)), 0.85, Color(0.9, 0.92, 0.92), at(-1.6, 0, -5.42, 0, PI, 0)))
	for i in 2: g.add_child(text(word[i], 1.0, Color(0.13, 0.15, 0.16), at(0.6, 1.33, 0.4 - i * 1.7, -PI / 2, PI, 0)))
	return g

## Where its two plugs go: [data, power], each with the plug's own axes.
static func disk_plugs() -> Array:
	var q := disk_at()
	if Parts.disk() == "hdd":
		var b := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)); return [Transform3D(b, q + Vector3(-7.42, -0.5, -2.4)), Transform3D(b, q + Vector3(-7.42, -0.5, 0.1))]
	return [Transform3D(EDGE, q + Vector3(5.04, 1.75, 0)), Transform3D(EDGE, q + Vector3(5.04, -0.75, 0))]
const EDGE := Basis(Vector3(0, 1, 0), Vector3(0, 0, 1), Vector3(1, 0, 0)) ## a plug that points towards the back of the case


## The drive's heatsink. Its origin is the middle of its underside.
static func ssd_cover() -> Node3D:
	var k := Kit.new(); k.box({"white": Kit.mat(0xe6e4de, 0.46, 0.1, Kit.BRUSHED), "black": Kit.mat(0x1d2023, 0.36, 0.7, Kit.BRUSHED), "silver": Mat.ALU}.get(Parts.of("board").look, Mat.ANOD), 10.6, 2.6, 0.5, 0, 0, 0.35, 0.14)
	for i in 16: k.box(Mat.HOLE, 0.12, 1.5, 0.04, -4.4 + i * 0.36, 0, 0.6)
	k.box(Kit.mat(0x9aa3a6, 0.85), 7.6, 1.9, 0.12, -0.2, 0, 0.05)
	return k.done()


static func latch() -> Node3D:
	return Kit.new().box(Mat.CREAM, 0.7, 0.8, 1.3, 0, 0, 0.65, 0.12).done()


## Plastic clip the board comes with, and the metal bar that replaces it.
static func clip() -> Node3D:
	return Kit.new().box(Mat.BLACK, 8.8, 1.5, 1.0, 0, 0, 0.5, 0.2).box(Mat.SLOT, 2.2, 0.7, 0.5, 0, -0.6, 1.1, 0.1).done()


static func bar() -> Node3D:
	var k := Kit.new(); k.box(Mat.STEEL, 8.8, 1.3, 0.24, 0, 0, 0.12, 0.1)
	for e in [-1, 1]: k.cyl(Mat.HOLE, 0.3, 0.02, e * 3.6, 0, 0.25, "z", 16).cyl(Mat.TIN, 0.4, 1.66, e * 2.8, 0, 0.95, "z", 18, -1, 0.06).cyl(Mat.HOLE, 0.2, 0.02, e * 2.8, 0, 1.79, "z", 12)
	return k.done()


## For boards without a plate of their own: a plate that sits behind the board, with four posts that stick through it.
static func back_plate() -> Node3D:
	var k := Kit.new(); k.add(Mat.GUNMETAL, Kit.plate(Kit.rounded(9.4, 9.4, 1.0), [Kit.rounded(5.2, 5.2, 0.8)], 0.22, 0.05), at(0, 0, -0.3))
	for p in MOUNTS_BARE: k.cyl(Mat.TIN, 0.3, 1.25, p.x, p.y, 0.35, "z", 16).cyl(Mat.HOLE, 0.16, 0.02, p.x, p.y, 0.985, "z", 12).cyl(Mat.TIN, 0.62, 0.12, p.x, p.y, -0.42, "z", 6)
	return k.done()


## The bar for those boards. Its holes sit closer in than its posts.
static func bar_wide() -> Node3D:
	var k := Kit.new(); k.box(Mat.STEEL, 9.2, 1.2, 0.24, 0, 0, 0.12, 0.1)
	for e in [-1, 1]: k.box(Mat.STEEL, 1.1, 3.9, 0.24, e * 2.8, 1.75, 0.12, 0.1).cyl(Mat.HOLE, 0.3, 0.02, e * 3.9, 0, 0.25, "z", 16).cyl(Mat.TIN, 0.4, 0.84, e * 2.8, 3.2, 0.66, "z", 18, -1, 0.06).cyl(Mat.HOLE, 0.2, 0.02, e * 2.8, 3.2, 1.09, "z", 12)
	return k.done()


static func psu() -> Node3D:
	var k := Kit.new(); var L := 15.0; var pale: bool = Parts.of("psu").skin == "white"; var body: Array = Mat.DARK if not pale else Kit.mat(0xe4e2dc, 0.5, 0.0, Kit.POWDER)
	k.box(body, L, 8.6, 15, L / 2, 0, 0, 0.2)
	for j in 9:
		for i in 11: k.add(Mat.HOLE, Kit.cylinder(0.34, 0.34, 0.05, 6), Transform3D(Kit._axis("x"), Vector3(-0.01, -3.3 + j * 0.8, -6.0 + i * 0.78 + (j % 2) * 0.39)))
	k.box(Mat.BLACK, 0.3, 2.2, 2.9, -0.05, -1.6, 4.4, 0.1).box(Mat.HOLE, 0.1, 1.5, 2.2, -0.2, -1.6, 4.4)
	for q in [[-1.9, 3.8], [-1.9, 5.0], [-1.2, 4.4]]: k.box(Mat.TIN, 0.3, 0.4, 0.12, -0.2, q[0], q[1])
	k.box(Mat.BLACK, 0.3, 1.7, 1.2, -0.05, 1.6, 4.4, 0.08)
	for i in 9: k.add(Mat.TIN, Kit.torus(0.7 + i * 0.72, 0.05, 44, 5), at(L / 2, -4.36, 0, PI / 2, 0, 0))
	k.cyl(Mat.HOLE, 6.6, 0.06, L / 2, -4.3, 0, "y", 44)
	for i in 8: k.box(Mat.HOLE, 0.1, 1.1, 2.6, L + 0.02, 1.7 if i > 3 else -1.2, -4.6 + (i % 4) * 3.0)
	var g := Node3D.new(); g.add_child(k.done_wall())
	var sw := Kit.new().box(Mat.CORAL, 0.24, 1.2, 0.8, 0, 0, 0, 0.06).done(); sw.name = "Switch"; sw.position = Vector3(-0.22, 1.6, 4.4); sw.rotation.z = 0.14; g.add_child(sw)
	for e in [-1, 1]: g.add_child(text(full("psu"), minf(1.7, 23.0 / full("psu").length()), Color(0.93, 0.92, 0.88) if not pale else Color(0.25, 0.29, 0.31), at(L / 2, 0.4, e * 7.53, 0, PI if e < 0 else 0.0, 0)))
	return g


static func slot_cover_shape() -> Kit:
	var k := Kit.new(); k.box(Mat.STEEL, 0.14, 1.75, 13.2, -0.1, 0, -1.6, 0.04).box(Mat.STEEL, 1.1, 1.75, 0.14, 0.4, 0, 5, 0.04)
	for j in 9: k.box(Mat.HOLE, 0.18, 0.34, 0.85, -0.1, 0, -6 + j * 1.05)
	return k


static func power_button() -> Node3D:
	return Kit.new().cyl(Mat.STEEL, 0.95, 0.4, 0, 0, 0, "y", 36, -1, 0.1).done()


## Solid panel on the cable side, seen from behind.
static func back_panel() -> Node3D:
	return Kit.new().box(Mat.SHELL, X1 - X0 - 0.3, Y1 - Y0 - 0.3, 0.3, 0, 0, 0, 0.12).done_wall()


## Cables that run behind the tray, tied down in the last step.
static func back_cables() -> Node3D:
	var k := Kit.new(); var z := TRAY - 0.1
	var runs := [[[-3, -1], [4, 0], [7.5, 6], [9.0, 16], [9.2, 25]], [[-3, 0.6], [2, 2], [4, 8], [3.5, 20], [-4, 32], [-12.7, 37.2]], [[-3, -2], [6, -1.5], [9.4, 1.5], [9.6, 4]], [[22, 41], [14, 36], [10.5, 24], [9.4, 15.6]], [[22, 36], [12, 37.5], [4, 38], [-1, 37.4]]]
	for q in runs:
		for w in q: w[0] = minf(w[0], X1 - 3.0); w[1] = low(w[1])
	for r in runs.size():
		var fat: float = [0.55, 0.42, 0.5, 0.3, 0.16][r]
		for w in (3 if r < 3 else 1):
			var pts := []
			for p in runs[r]: pts.append(Vector3(p[0] + (w - 1) * 0.42 * (1 if r < 3 else 0), p[1] - (w - 1) * 0.2, z - fat * 0.5 - r * 0.12))
			k.add(Mat.RUBBER if (w + r) % 2 else Kit.mat(0x2b3236, 0.6, 0.0, Kit.PLASTIC), Kit.tube(pts, fat * 0.42, 8, 7))
	return k.done()


static func tie() -> Node3D:
	return Kit.new().box(Mat.CORAL, 3.0, 0.36, 0.16, 0, 0, -0.75, 0.05).box(Mat.CORAL, 0.16, 0.36, 0.9, 1.45, 0, -0.35, 0.05).box(Mat.CORAL, 0.16, 0.36, 0.9, -1.45, 0, -0.35, 0.05).box(Mat.CORAL, 0.6, 0.6, 0.4, 0.9, 0, -0.9, 0.08).done()


static func film(w: float, h: float) -> Node3D:
	var m := ShaderMaterial.new(); m.shader = preload("res://shaders/film.gdshader"); m.set_shader_parameter("size", Vector2(w, h))
	var p := PlaneMesh.new(); p.orientation = PlaneMesh.FACE_Z; p.size = Vector2(w, h); p.subdivide_width = 40
	var o := Kit.node(p, m, false); o.custom_aabb = AABB(Vector3(-w, -h, -4), Vector3(w * 3, h * 2, 8))
	return o


static func syringe() -> Node3D:
	var k := Kit.new(); k.cyl(Mat.TIN, 0.14, 1.2, 0, 0, 0.6, "z", 12, 0.3).cyl(Mat.CREAM, 0.75, 6.0, 0, 0, 4.2, "z", 28, -1, 0.1).cyl(Kit.mat(0xaeb6b8, 0.3), 0.76, 3.4, 0, 0, 3.4, "z", 28).box(Mat.CREAM, 2.8, 0.9, 0.24, 0, 0, 7.2, 0.1)
	var g := k.done(); var p := Kit.new().cyl(Mat.CORAL, 0.55, 4.0, 0, 0, 9.0, "z", 20).cyl(Mat.CORAL, 0.95, 0.3, 0, 0, 11.0, "z", 24, -1, 0.08).done(); p.name = "Plunger"; g.add_child(p)
	return g


## The working end is at the origin and the handle runs along +z.
static func screwdriver() -> Node3D:
	var k := Kit.new(); k.cyl(Mat.TIN, 0.1, 0.5, 0, 0, 0.25, "z", 8, 0.24).cyl(Mat.TIN, 0.25, 7.4, 0, 0, 4.2, "z", 16)
	k.cyl(Mat.DARK, 0.75, 0.7, 0, 0, 8, "z", 24, 0.95).cyl(Mat.CORAL, 0.95, 5.6, 0, 0, 11, "z", 24, 1.12).cyl(Mat.DARK, 1.12, 0.7, 0, 0, 14.1, "z", 24, 0.85).cyl(Mat.TIN, 0.4, 0.06, 0, 0, 14.5, "z", 20)
	for i in 8: k.add(Mat.DARK, Kit.rbox(0.34, 0.34, 4.8, 0.12), at(cos(i * PI / 4) * 1.03, sin(i * PI / 4) * 1.03, 11, 0, 0, i * PI / 4))
	return k.done()


## Every other plug. Front face at the origin, pushes in towards -z.
static func plug_of(kind: String) -> Node3D:
	var k := Kit.new(); var body := Kit.mat(0x1a1e20, 0.45, 0.0, Kit.PLASTIC); var g := Node3D.new(); var label := ""
	match kind:
		"main":
			k.box(body, 1.0, 5.2, 0.7, 0, 0, 0.3, 0.05).box(body, 1.25, 5.45, 1.3, 0, 0, 1.2, 0.1).box(body, 0.16, 0.8, 1.7, 0.72, 0, 0.9, 0.05)
			for i in 24: k.box(Mat.HOLE, 0.3, 0.3, 0.03, -0.25 + (i % 2) * 0.5, -2.4 + (i >> 1) * 0.436, -0.06)
		"cpu", "pcie":
			k.box(body, 2.2, 1.0, 0.7, 0, 0, 0.3, 0.05).box(body, 2.45, 1.25, 1.3, 0, 0, 1.2, 0.1).box(body, 0.6, 0.16, 1.7, 0, 0.72, 0.9, 0.05)
			k.box(Mat.HOLE, 0.05, 1.27, 1.3, 0.0 if kind == "cpu" else 0.6, 0, 1.2) # splits 4+4 or 6+2
			for i in 8: k.box(Mat.HOLE, 0.34, 0.34, 0.03, -0.78 + (i % 4) * 0.52, -0.25 + (i >> 2) * 0.5, -0.06)
			label = "CPU" if kind == "cpu" else "PCIe"
		"fan":
			k.box(body, 1.05, 0.34, 1.1, 0, -0.04, 0.55, 0.05).box(body, 0.6, 0.1, 0.9, 0, 0.2, 0.5, 0.03)
			for i in 4: k.box(Mat.HOLE, 0.13, 0.13, 0.03, (i - 1.5) * 0.27, 0, -0.01)
		"panel":
			k.box(body, 0.58, 0.26, 1.3, 0, 0, 0.65, 0.04)
			for e in [-1, 1]: k.box(Mat.HOLE, 0.13, 0.13, 0.03, e * 0.135, 0, -0.01)
		"sata":
			k.box(body, 1.45, 0.5, 1.5, 0, 0, 0.75, 0.06).box(Mat.TIN, 0.5, 0.05, 1.1, 0, 0.27, 0.6, 0.02).box(Mat.HOLE, 1.1, 0.2, 0.03, 0, 0, -0.01)
		"satapower":
			k.box(body, 2.6, 0.55, 1.3, 0, 0, 0.65, 0.06).box(Mat.HOLE, 2.2, 0.22, 0.03, 0, 0, -0.01)
			for e in [-1, 1]: k.box(Mat.CORAL, 0.3, 0.1, 0.8, e * 0.9, 0.3, 0.6, 0.03)
		"audio":
			k.box(body, 1.45, 0.62, 1.2, 0, 0, 0.6, 0.05); label = "AUDIO"
		"usb":
			k.box(Kit.mat(0x2457a8, 0.45, 0.0, Kit.PLASTIC), 0.62, 2.8, 0.6, 0, 0, 0.25, 0.04).box(body, 0.95, 3.3, 1.2, 0, 0, 1.1, 0.1)
		"screen":
			k.box(Mat.TIN, 1.5, 0.45, 0.9, 0, 0, -0.35, 0.05).box(body, 2.1, 1.05, 3.2, 0, 0, 1.7, 0.2).cyl(body, 0.42, 1.0, 0, 0, 3.7, "z", 16)
		"mains":
			k.box(body, 2.1, 1.4, 0.9, 0, 0, -0.2, 0.1).box(body, 2.8, 2.1, 3.0, 0, 0, 1.6, 0.4).cyl(body, 0.6, 1.4, 0, 0, 3.6, "z", 18)
	g.add_child(k.done())
	if label != "": g.add_child(text(label, 0.42, Color(0.9, 0.92, 0.92), at(0, 0.8 if kind != "audio" else 0.32, 1.2, -PI / 2, 0, 0)))
	return g


# ---------- the workbench ----------
static func bench() -> Node3D:
	var m := Kit.lit_material(preload("res://shaders/bench.gdshader")); m.set_shader_parameter("wood", preload("res://assets/wood.png"))
	var n := Kit.node(Kit.new().box(Mat.DARK, 190, 4, 124, 0, 0, 0, 0.8).mesh(), m, false); n.position = Vector3(2, -8.2, 2); return n


## The box the board came in. People build on it because it is flat, clean and does not conduct.
static func pad() -> Node3D:
	var k := Kit.new(); var card := Kit.mat(0xa07c58, 0.85, 0.0, Kit.POWDER)
	k.box(card, 28.5, 0.62, 34.5, 0, 0, 0, 0.12).box(Kit.mat(0x7e5f42, 0.9), 28.52, 0.05, 34.52, 0, -0.1, 0)
	return k.done()


## A small dish of loose screws and the box the graphics card waits in, so the bench looks used.
static func clutter() -> Node3D:
	var k := Kit.new(); var rnd := RandomNumberGenerator.new(); rnd.seed = 5; var y := -6.2
	k.add(Mat.CREAM, Kit.lathe([Vector2(0, 0), Vector2(4.2, 0), Vector2(5.0, 1.3), Vector2(4.75, 1.3), Vector2(4.0, 0.3), Vector2(0, 0.3)], 36), at(-27, y, 24, -PI / 2, 0, 0))
	for i in 16:
		var a := rnd.randf() * TAU; var r := rnd.randf() * 3.2; var s := Kit.new(); s.screw(0, 0, 0, "z", 0.4).cyl(Mat.STEEL, 0.17, 0.9, 0, 0, -0.45, "z", 8)
		k.add_part(s, at(-27 + cos(a) * r, y + 0.65 + rnd.randf() * 0.25, 24 + sin(a) * r, rnd.randf_range(-0.7, 0.7) + PI / 2 * float(i % 3), a, 0))
	var box := Kit.mat(0x232b30, 0.6); k.box(box, 38, 9, 22, -46, y + 4.5, -26, 0.2).box(Mat.CORAL, 38.05, 0.5, 22.05, -46, y + 7.4, -26).box(Kit.mat(0xa07c58, 0.85), 30, 6.5, 24, -45, y + 12.3, -25, 0.2)
	var roll := Kit.new(); roll.add(Mat.RUBBER, Kit.lathe([Vector2(1.6, -1), Vector2(3.0, -1), Vector2(3.0, 1), Vector2(1.6, 1)], 36, true)).add(Mat.CREAM, Kit.lathe([Vector2(1.4, -1), Vector2(1.62, -1), Vector2(1.62, 1), Vector2(1.4, 1)], 36, true))
	k.add_part(roll, at(-30, y + 1.0, 14, PI / 2, 0, 0))
	return k.done()
