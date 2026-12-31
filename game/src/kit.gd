class_name Kit
extends RefCounted
## Collects simple shapes into one mesh. Everything solid shares one shader, so a detailed part is one draw call.
## One unit is one centimetre.

const SMOOTH := 0.0
const PLASTIC := 1.0
const BRUSHED := 2.0
const POWDER := 3.0

static var _cache := {}
static var _made := {}
static var _solid: ShaderMaterial

var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _u := PackedVector2Array()
var _i := PackedInt32Array()


## A finish: colour, roughness, metal, grain.
static func mat(hex: int, rough: float, metal := 0.0, grain := SMOOTH) -> Array:
	return [Color(((hex >> 16) & 255) / 255.0, ((hex >> 8) & 255) / 255.0, (hex & 255) / 255.0, rough), Vector2(metal, grain)]


## Every material that is lit shares the same lamps, shadow picture and state. They are kept here so a change reaches all of them.
static var lit: Array[ShaderMaterial] = [] ## for good
static var lit_now: Array[ShaderMaterial] = [] ## only while the current parts exist (cables)
static var light := {}

static func lit_material(shader: Shader, for_good := true) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = shader
	if not light.has("lamps"): light["lamps"] = lamps()
	for k in light: m.set_shader_parameter(k, light[k])
	(lit if for_good else lit_now).append(m)
	return m


## The studio as parts reflect it, blurred more in each smaller copy. Drawn by tools/make_lamps.py.
static func lamps() -> Cubemap:
	if light.has("lamps"): return light["lamps"]
	var raw := FileAccess.get_file_as_bytes("res://assets/lamps.bin"); var one := raw.size() / 6; var six: Array[Image] = []
	for i in 6: six.append(Image.create_from_data(64, 64, true, Image.FORMAT_RGBAH, raw.slice(i * one, (i + 1) * one)))
	var c := Cubemap.new(); c.create_from_images(six); light["lamps"] = c; return c


static func set_light(key: String, value: Variant) -> void:
	if light.has(key) and typeof(light[key]) == typeof(value) and light[key] == value: return
	light[key] = value
	for m in lit: m.set_shader_parameter(key, value)
	for m in lit_now: m.set_shader_parameter(key, value)


static var _wall: ShaderMaterial

static func solid_material() -> ShaderMaterial:
	if _solid == null: _solid = lit_material(preload("res://shaders/surface.gdshader")); _solid.set_shader_parameter("grain", preload("res://assets/grain.png"))
	return _solid

## For wide flat faces.
static func wall_material() -> ShaderMaterial:
	if _wall == null: _wall = lit_material(preload("res://shaders/wall.gdshader")); _wall.set_shader_parameter("grain", preload("res://assets/grain.png"))
	return _wall


func add(m: Array, shape: Array, xf := Transform3D.IDENTITY) -> Kit:
	var v: PackedVector3Array = shape[0]
	var base := _v.size()
	var count := v.size()
	_v.append_array(xf * v)
	_n.append_array(Transform3D(xf.basis.orthonormalized(), Vector3.ZERO) * (shape[1] as PackedVector3Array))
	var c := PackedColorArray(); c.resize(count); c.fill(m[0]); _c.append_array(c)
	var u := PackedVector2Array(); u.resize(count); u.fill(m[1]); _u.append_array(u)
	var ix: PackedInt32Array = (shape[2] as PackedInt32Array).duplicate()
	for k in ix.size():
		ix[k] += base
	_i.append_array(ix)
	return self


static func at(x: float, y: float, z: float, rx := 0.0, ry := 0.0, rz := 0.0) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(rx, ry, rz)), Vector3(x, y, z))


## Box, with rounded edges when r is set.
func box(m: Array, w: float, h: float, d: float, x: float, y: float, z: float, r := 0.0) -> Kit:
	return add(m, rbox(w, h, d, r), Transform3D(Basis.IDENTITY, Vector3(x, y, z)))


## Cylinder along an axis. top is the far radius, bevel softens both rims.
func cyl(m: Array, r: float, h: float, x: float, y: float, z: float, axis := "z", seg := 24, top := -1.0, bevel := 0.0) -> Kit:
	return add(m, cylinder(r, r if top < 0.0 else top, h, seg, bevel), Transform3D(_axis(axis), Vector3(x, y, z)))


static func _axis(axis: String) -> Basis:
	match axis:
		"x": return Basis(Vector3(0, 0, -1), Vector3(0, 1, 0), Vector3(1, 0, 0))
		"y": return Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))
	return Basis.IDENTITY


## Cross-head screw with its head pointing along the axis.
func screw(x: float, y: float, z: float, axis := "z", r := 0.3, m: Array = Mat.STEEL) -> Kit:
	var b := _axis(axis)
	var o := Vector3(x, y, z)
	add(m, lathe([Vector2(r, 0), Vector2(r, r * 0.2), Vector2(r * 0.86, r * 0.46), Vector2(r * 0.5, r * 0.56), Vector2(0, r * 0.58)], 20), Transform3D(b, o))
	add(Mat.HOLE, rbox(r * 1.2, r * 0.24, r * 0.1, 0), Transform3D(b, o + b.z * r * 0.55))
	add(Mat.HOLE, rbox(r * 0.24, r * 1.2, r * 0.1, 0), Transform3D(b, o + b.z * r * 0.55))
	return self


## Adds everything from another collection, moved into place.
func add_part(other: Kit, xf: Transform3D) -> Kit:
	var base := _v.size()
	_v.append_array(xf * other._v); _n.append_array(Transform3D(xf.basis, Vector3.ZERO) * other._n)
	_c.append_array(other._c); _u.append_array(other._u)
	for q in other._i: _i.append(q + base)
	return self


func add_mesh(m: Mesh, xf: Transform3D) -> Kit:
	var a := m.surface_get_arrays(0); var base := _v.size()
	_v.append_array(xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)); _n.append_array(Transform3D(xf.basis, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	_c.append_array(a[Mesh.ARRAY_COLOR]); _u.append_array(a[Mesh.ARRAY_TEX_UV])
	for q in a[Mesh.ARRAY_INDEX] as PackedInt32Array: _i.append(q + base)
	return self


func mesh() -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _v; a[Mesh.ARRAY_NORMAL] = _n; a[Mesh.ARRAY_COLOR] = _c; a[Mesh.ARRAY_TEX_UV] = _u; a[Mesh.ARRAY_INDEX] = _i
	if _i.size() < 1500: # too small to be worth it
		var out := ArrayMesh.new(); out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); return out
	# Bigger parts also get simpler versions of themselves. The engine takes one whenever the difference is smaller than a pixel or so, see Phone.
	# Working them out takes a moment, and the scene is often made anew with the same parts, so they are kept.
	var key := hash([_v, _c, _u, _i])
	if _made.has(key): return _made[key]
	var maker := ImporterMesh.new(); maker.add_surface(Mesh.PRIMITIVE_TRIANGLES, a); maker.generate_lods(25.0, 0.0, [])
	if _made.size() > 120: _made.clear()
	_made[key] = maker.get_mesh(); return _made[key]


func done(shadow := true) -> MeshInstance3D:
	return node(mesh(), solid_material(), shadow)


func done_with(material: Material, shadow := false) -> MeshInstance3D:
	return node(mesh(), material, shadow)


## Layer 1 is what the player sees, layer 2 is what throws a shadow.
static func node(m: Mesh, material: Material, shadow := true) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = m
	o.material_override = material
	o.layers = 3 if shadow else 1
	o.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	return o


func done_wall() -> MeshInstance3D: return node(mesh(), wall_material())


# ---------- shapes: [points, normals, triangles] ----------

## Makes every triangle face the way its normals point.
static func _finish(v: PackedVector3Array, n: PackedVector3Array, ix: PackedInt32Array) -> Array:
	var out := PackedInt32Array()
	for k in range(0, ix.size(), 3):
		var a := ix[k]; var b := ix[k + 1]; var c := ix[k + 2]
		var f := (v[b] - v[a]).cross(v[c] - v[a])
		if f.length_squared() < 1e-14:
			continue
		if f.dot(n[a] + n[b] + n[c]) > 0.0:
			out.append_array([a, c, b])
		else:
			out.append_array([a, b, c])
	return [v, n, out]


static func rbox(w: float, h: float, d: float, r := 0.0) -> Array:
	var key := "b%.3f,%.3f,%.3f,%.3f" % [w, h, d, r]
	if _cache.has(key):
		return _cache[key]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	var half := Vector3(w, h, d) * 0.5
	r = minf(r, minf(half.x, minf(half.y, half.z)) * 0.98)
	var inner := half - Vector3(r, r, r)
	# steps across a face: the rounded edge, the flat part, the rounded edge
	var steps: Array = [[-1.0, 0.0], [1.0, 0.0]]
	if r > 0.0:
		var arc: Array = [PI / 4, 0.0] if r < 0.12 else [PI / 4, PI / 8, 0.0]
		steps = []
		for q in arc: steps.append([-1.0, q])
		for k in range(arc.size() - 1, -1, -1): steps.append([1.0, arc[k]])
	var s := steps.size()
	for face in 6:
		var ax := face >> 1
		var sg := 1.0 if face & 1 else -1.0
		var bx := (ax + 1) % 3; var cx := (ax + 2) % 3
		var base := v.size()
		for j in s:
			for i in s:
				var p := Vector3.ZERO; var q := Vector3.ZERO
				q[ax] = sg
				q[bx] = steps[i][0] * tan(steps[i][1]); q[cx] = steps[j][0] * tan(steps[j][1])
				q = q.normalized()
				p[ax] = sg * inner[ax]; p[bx] = steps[i][0] * inner[bx]; p[cx] = steps[j][0] * inner[cx]
				v.append(p + q * r); n.append(q)
		for j in s - 1:
			for i in s - 1:
				var a := base + j * s + i
				ix.append_array([a, a + 1, a + s, a + 1, a + s + 1, a + s])
	return _keep(key, _finish(v, n, ix))


## Spins an outline of (radius, height) points around z. Corners stay crisp.
static func lathe(profile: Array, seg := 24, closed := false) -> Array:
	var key := "l%s,%d,%s" % [profile, seg, closed]
	if _cache.has(key):
		return _cache[key]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	var last := profile.size() if closed else profile.size() - 1
	for k in last:
		var a: Vector2 = profile[k]; var b: Vector2 = profile[(k + 1) % profile.size()]
		var t := (b - a).normalized()
		var base := v.size()
		for i in seg + 1:
			var c := cos(TAU * i / seg); var s := sin(TAU * i / seg)
			var q := Vector3(t.y * c, t.y * s, -t.x)
			v.append(Vector3(a.x * c, a.x * s, a.y)); n.append(q)
			v.append(Vector3(b.x * c, b.x * s, b.y)); n.append(q)
		for i in seg:
			var o := base + i * 2
			ix.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
	return _keep(key, _finish(v, n, ix))


static func cylinder(r: float, top: float, h: float, seg := 24, bevel := 0.0) -> Array:
	var z := h * 0.5
	if bevel > 0.0:
		return lathe([Vector2(0, -z), Vector2(r - bevel, -z), Vector2(r, -z + bevel), Vector2(top, z - bevel), Vector2(top - bevel, z), Vector2(0, z)], seg)
	return lathe([Vector2(0, -z), Vector2(r, -z), Vector2(top, z), Vector2(0, z)], seg)


static func torus(big: float, small: float, seg := 48, ring := 8) -> Array:
	seg = mini(seg, 48); ring = mini(ring, 6)
	var key := "t%.3f,%.3f,%d,%d" % [big, small, seg, ring]
	if _cache.has(key):
		return _cache[key]
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	for i in seg + 1:
		var a := TAU * i / seg
		for j in ring + 1:
			var b := TAU * j / ring
			var q := Vector3(cos(a) * cos(b), sin(a) * cos(b), sin(b))
			v.append(Vector3(cos(a), sin(a), 0) * big + q * small); n.append(q)
	_grid(ix, 0, seg, ring + 1)
	return _keep(key, _finish(v, n, ix))


static func _grid(ix: PackedInt32Array, base: int, rows: int, wide: int) -> void:
	for i in rows:
		for j in wide - 1:
			var a := base + i * wide + j
			ix.append_array([a, a + 1, a + wide, a + 1, a + wide + 1, a + wide])


## Round tube through points. The points are smoothed first.
static func tube(points: Array, r: float, seg := 10, detail := 6) -> Array:
	var p: Array[Vector3] = []
	for i in points.size() - 1:
		var p0: Vector3 = points[maxi(i - 1, 0)]; var p1: Vector3 = points[i]; var p2: Vector3 = points[i + 1]; var p3: Vector3 = points[mini(i + 2, points.size() - 1)]
		for k in detail:
			p.append(p1.cubic_interpolate(p2, p0, p3, float(k) / detail))
	p.append(points[-1])
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	var side := Vector3.ZERO
	for i in p.size():
		var d := (p[mini(i + 1, p.size() - 1)] - p[maxi(i - 1, 0)]).normalized()
		if side == Vector3.ZERO:
			side = d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
		side = (side - d * side.dot(d)).normalized()
		var up := d.cross(side)
		for j in seg + 1:
			var a := TAU * j / seg
			var q := side * cos(a) + up * sin(a)
			v.append(p[i] + q * r); n.append(q)
	_grid(ix, 0, p.size() - 1, seg + 1)
	return _finish(v, n, ix)


static func rounded(w: float, h: float, r: float, seg := 5) -> PackedVector2Array:
	var o := PackedVector2Array()
	for k in 4:
		var c := Vector2((w * 0.5 - r) * (1 if k == 0 or k == 3 else -1), (h * 0.5 - r) * (1 if k < 2 else -1))
		for i in seg + 1:
			var a := (k + float(i) / seg) * PI / 2
			o.append(c + Vector2(cos(a), sin(a)) * r)
	return o


static func circle(x: float, y: float, r: float, seg := 32) -> PackedVector2Array:
	var o := PackedVector2Array()
	for i in seg:
		o.append(Vector2(x + cos(TAU * i / seg) * r, y + sin(TAU * i / seg) * r))
	return o


static func rect(x: float, y: float, w: float, h: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x + w / 2, y - h / 2), Vector2(x + w / 2, y + h / 2), Vector2(x - w / 2, y + h / 2), Vector2(x - w / 2, y - h / 2)])


## A flat plate with holes, from z = 0 to z = depth, with softened edges on the front.
static func plate(outline: PackedVector2Array, holes: Array, depth: float, bevel := 0.0) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	if Geometry2D.is_polygon_clockwise(outline):
		outline.reverse()
	var loops := [outline]
	for h: PackedVector2Array in holes:
		var q := h.duplicate()
		if not Geometry2D.is_polygon_clockwise(q):
			q.reverse()
		loops.append(q)
	var small := []
	for l: PackedVector2Array in loops:
		small.append(_inset(l, bevel) if bevel > 0.0 else l)
	for back in 2:
		var flat := _bridge(small if back == 0 else loops)
		var tri := Geometry2D.triangulate_polygon(flat)
		var rnd := RandomNumberGenerator.new(); rnd.seed = 5
		for tries in 6: # points in one line can stop the cutting: nudge them by a hair and try again
			if not tri.is_empty(): break
			var near := flat.duplicate()
			for i in near.size(): near[i] += Vector2(rnd.randf_range(-1, 1), rnd.randf_range(-1, 1)) * 0.0004 * (tries + 1)
			tri = Geometry2D.triangulate_polygon(near)
		if tri.is_empty():
			push_error("plate could not be cut into triangles")
		var base := v.size()
		for p in flat:
			v.append(Vector3(p.x, p.y, 0.0 if back else depth)); n.append(Vector3(0, 0, -1 if back else 1))
		for t in tri:
			ix.append(base + t)
	for li in loops.size():
		var l: PackedVector2Array = loops[li]; var s: PackedVector2Array = small[li]; var m := l.size()
		for i in m:
			var j := (i + 1) % m
			var e := (l[j] - l[i]).normalized(); var q := Vector2(e.y, -e.x)
			var q0 := q; var q1 := q
			var before := (l[i] - l[(i + m - 1) % m]).normalized(); var after := (l[(j + 1) % m] - l[j]).normalized()
			if before.dot(e) > 0.8: q0 = (q + Vector2(before.y, -before.x)).normalized()
			if after.dot(e) > 0.8: q1 = (q + Vector2(after.y, -after.x)).normalized()
			var b := v.size()
			v.append_array([Vector3(l[i].x, l[i].y, 0), Vector3(l[j].x, l[j].y, 0), Vector3(l[i].x, l[i].y, depth - bevel), Vector3(l[j].x, l[j].y, depth - bevel)])
			n.append_array([Vector3(q0.x, q0.y, 0), Vector3(q1.x, q1.y, 0), Vector3(q0.x, q0.y, 0), Vector3(q1.x, q1.y, 0)])
			ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
			if bevel > 0.0:
				b = v.size()
				v.append_array([Vector3(l[i].x, l[i].y, depth - bevel), Vector3(l[j].x, l[j].y, depth - bevel), Vector3(s[i].x, s[i].y, depth), Vector3(s[j].x, s[j].y, depth)])
				for k in 2:
					n.append(Vector3(q0.x, q0.y, 0.35 + k * 1.3).normalized()); n.append(Vector3(q1.x, q1.y, 0.35 + k * 1.3).normalized())
				ix.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	return _finish(v, n, ix)


static func _inset(l: PackedVector2Array, by: float) -> PackedVector2Array:
	var o := PackedVector2Array(); var m := l.size()
	for i in m:
		var a := (l[i] - l[(i + m - 1) % m]).normalized(); var b := (l[(i + 1) % m] - l[i]).normalized()
		var q := Vector2(-a.y, a.x) + Vector2(-b.y, b.x)
		o.append(l[i] + q / maxf(q.length_squared() * 0.5, 0.3) * by)
	return o


## Joins holes to the outline with hairline cuts, so the whole thing is one loop.
static func _bridge(loops: Array) -> PackedVector2Array:
	var out: PackedVector2Array = loops[0].duplicate()
	var rest := loops.slice(1)
	rest.sort_custom(func(a, b): return _right(a) > _right(b))
	for h: PackedVector2Array in rest:
		var hi := 0
		for i in h.size():
			if h[i].x > h[hi].x: hi = i
		var best := -1; var bd := INF
		for i in out.size():
			var d := out[i].distance_squared_to(h[hi])
			if d < bd and _inside(out, i, h[hi]) and _clear(out[i], h[hi], [out] + rest):
				bd = d; best = i
		if best < 0:
			push_error("no room to join a hole"); continue
		var joined := out.slice(0, best + 1)
		for i in h.size() + 1:
			joined.append(h[(hi + i) % h.size()])
		joined.append_array(out.slice(best))
		out = joined
	return out


## A corner can appear twice once holes are joined. Only the copy whose inner side faces the hole will do.
static func _inside(l: PackedVector2Array, i: int, to: Vector2) -> bool:
	var a := l[(i + l.size() - 1) % l.size()] - l[i]; var c := l[(i + 1) % l.size()] - l[i]; var d := to - l[i]
	if c.cross(a) > 0.0:
		return c.cross(d) > 0.0 and d.cross(a) > 0.0
	return not (a.cross(d) >= 0.0 and d.cross(c) >= 0.0)


static func _right(l: PackedVector2Array) -> float:
	var x := -INF
	for p in l: x = maxf(x, p.x)
	return x


static func _clear(a: Vector2, b: Vector2, loops: Array) -> bool:
	for l: PackedVector2Array in loops:
		for i in l.size():
			var p: Vector2 = l[i]; var q: Vector2 = l[(i + 1) % l.size()]
			if p.is_equal_approx(a) or q.is_equal_approx(a) or p.is_equal_approx(b) or q.is_equal_approx(b):
				continue
			if Geometry2D.segment_intersects_segment(a, b, p, q) != null:
				return false
	return true


## Fan blades: thin curved solids with rounded tips. Air moves along +z.
static func blades(count: int, r0: float, r1: float, pitch: float, sweep: float) -> Array:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var ix := PackedInt32Array()
	var cols := 8; var rows := 9
	for i in count:
		for sd in 2:
			var base := v.size()
			var pts := []
			for j in rows:
				for c in cols:
					var u := float(c) / (cols - 1); var w := float(j) / (rows - 1)
					var tip := 1.0 - pow((w - 0.82) / 0.18, 2.0) * 0.22 if w > 0.82 else 1.0
					var r := r0 + (r1 - r0) * w
					var a := float(i) / count * TAU + (u - 0.5) * TAU / count * 0.9 * tip * (0.78 + 0.22 * w) + sweep * w * w
					pts.append(Vector3(cos(a) * r, sin(a) * r, (u - 0.5) * pitch * (1.1 - 0.25 * w) + 0.28 * sin(u * PI) - sd * 0.09 * sin(u * PI)))
			for j in rows:
				for c in cols:
					var du: Vector3 = pts[j * cols + mini(c + 1, cols - 1)] - pts[j * cols + maxi(c - 1, 0)]
					var dw: Vector3 = pts[mini(j + 1, rows - 1) * cols + c] - pts[maxi(j - 1, 0) * cols + c]
					var q := du.cross(dw).normalized()
					if q.z < 0.0: q = -q
					v.append(pts[j * cols + c]); n.append(-q if sd else q)
			_grid(ix, base, rows - 1, cols)
	return _finish(v, n, ix)


static func _keep(key: String, shape: Array) -> Array:
	_cache[key] = shape
	return shape
