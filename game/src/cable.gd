class_name Cable
extends Node3D
## A sleeved cable that behaves like a real one: it keeps its length, resists sharp bends,
## holds the shape you give it and slides around parts instead of through them.

const N := 22
const ROUNDS := 10

var src := Vector3.ZERO ## where it comes out of the case
var src_dir := Vector3.UP
var plug_at := Vector3.ZERO ## front face of the plug
var plug_out := Vector3(0, 0, 1) ## the direction the wires leave the plug
var tail := 2.4 ## plug length
var straight := 2.0 ## with the plug this makes the 35 mm that should not bend on a real 12V-2x6 cable
var length := 20.0
var thick := 0.55
var stiff := 0.42
var down := Vector3(0, -1, 0)
var slack := 8.5
var side0 := Vector3.RIGHT ## which way the row of wires lies at the plug
var solids: Array[AABB] = []
var front := 12.9 ## the glass: nothing may stick out past this
var awake := 0

var p := PackedVector3Array()
var _side := PackedVector3Array()
var _mat: ShaderMaterial
var _combs: Array[Node3D] = []
var _wire: MeshInstance3D


func setup(wires_across: int, rows: int, radius: float, gap: float, tint := Color("23292d"), tint2 := Color("f0552f"), combs := true) -> void:
	thick = maxf(rows * gap * 0.5 + radius, 0.3)
	_mat = Kit.lit_material(preload("res://shaders/cable.gdshader"), false)
	_mat.set_shader_parameter("radius", radius)
	_mat.set_shader_parameter("tint", tint)
	_mat.set_shader_parameter("tint2", tint2)
	var id := "%d %d %.3f %.3f" % [wires_across, rows, radius, gap]
	if not _shapes.has(id): _shapes[id] = _wires(wires_across, rows, gap)
	_wire = Kit.node(_shapes[id], _mat); add_child(_wire)
	if combs: _add_combs(wires_across, rows, gap)


static var _shapes := {}
static func _wires(wires_across: int, rows: int, gap: float) -> ArrayMesh:
	var v := PackedVector3Array(); var n := PackedVector3Array(); var u := PackedVector2Array(); var ix := PackedInt32Array()
	var rings := (N - 1) * 2; var seg := 6 if wires_across * rows > 1 else 9
	for w in wires_across:
		for r in rows:
			var base := v.size()
			var ox := (w - (wires_across - 1) / 2.0) * gap; var oy := (r - (rows - 1) / 2.0) * gap
			var accent := 1.0 if (w == 1 or w == wires_across - 2) else 0.0
			for i in rings + 1:
				for j in seg + 1:
					var a := TAU * j / seg
					v.append(Vector3(float(i) / rings, ox, oy)); n.append(Vector3(cos(a), sin(a), 0)); u.append(Vector2(float(j) / seg, accent))
			for i in rings:
				for j in seg:
					var a := base + i * (seg + 1) + j
					ix.append_array([a, a + 1, a + seg + 1, a + 1, a + seg + 2, a + seg + 1])
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_INDEX] = ix
	# simpler versions for when the wires are small on the screen: every second ring, then also three sides instead of six
	var less := {}
	for q in [[2, 1, 0.03], [2, seg / 3, 0.07]]:
		var few := PackedInt32Array(); var up: int = q[0]; var on: int = q[1]
		for base in range(0, v.size(), (rings + 1) * (seg + 1)):
			for i in range(0, rings, up):
				for j in range(0, seg, on):
					var a := base + i * (seg + 1) + j; var b := a + up * (seg + 1)
					few.append_array([a, a + on, b, a + on, b + on, b])
		less[q[2]] = few
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], less)
	m.custom_aabb = AABB(Vector3(-60, -40, -40), Vector3(120, 120, 120))
	return m


func _add_combs(wires_across: int, rows: int, gap: float) -> void:
	# combs keep the wires side by side
	var k := Kit.new(); var cw := wires_across * gap; var ch := rows * gap
	k.box(Mat.BLACK, cw + 0.26, 0.12, 0.42, 0, ch / 2 + 0.05, 0, 0.05).box(Mat.BLACK, cw + 0.26, 0.12, 0.42, 0, -ch / 2 - 0.05, 0, 0.05).box(Mat.BLACK, 0.12, ch + 0.2, 0.42, cw / 2 + 0.08, 0, 0, 0.05).box(Mat.BLACK, 0.12, ch + 0.2, 0.42, -cw / 2 - 0.08, 0, 0, 0.05).box(Mat.BLACK, cw, 0.06, 0.4, 0, 0, 0)
	var cm := k.mesh()
	for i in 3:
		var c := Kit.node(cm, Kit.solid_material()); add_child(c); _combs.append(c)


func fit_length(to: Vector3) -> void:
	length = maxf(src.distance_to(to) * 1.08 + slack, slack * 1.4)


func reset() -> void:
	p.resize(N)
	for i in N:
		var t := float(i) / (N - 1)
		p[i] = src.lerp(plug_at, t) + (src_dir * 3.0 + plug_out * 2.0) * sin(t * PI)
	for i in 40: step()
	draw()


func step() -> void:
	var seg := length / (N - 1)
	var last := N - 1
	var held := clampi(int(ceil(straight / seg)), 1, 4)
	var hit: Array[AABB] = []
	var reach := AABB(p[0], Vector3.ZERO)
	for q in p: reach = reach.expand(q)
	reach = reach.grow(2.0)
	for b in solids:
		if b.intersects(reach): hit.append(b.grow(thick))
	for i in range(2, last - held): p[i] += down * 0.05
	for k in ROUNDS:
		_pin(seg, held)
		for i in range(2, last - held):
			# stiff over a short and a longer stretch, so it bends in wide curves and never folds
			var far := (p[maxi(i - 3, 0)] + p[mini(i + 3, last)]) * 0.5
			var near := (p[i - 1] + p[i + 1]) * 0.5
			p[i] = p[i].lerp(near + (near - far) * 0.12, stiff)
		for i in last:
			var d := p[i + 1] - p[i]; var l := maxf(d.length(), 0.001)
			d *= (l - seg) / l * 0.5
			p[i] += d; p[i + 1] -= d
		if k % 2:
			for i in range(2, last - held):
				p[i].z = minf(p[i].z, front - thick)
				for b in hit:
					if b.has_point(p[i]): p[i] = _out(p[i], b)
	_pin(seg, held)


func _pin(seg: float, held: int) -> void:
	p[0] = src; p[1] = src + src_dir * seg
	var e := plug_at + plug_out * tail
	for i in held + 1: p[N - 1 - i] = e + plug_out * seg * i


static func _out(q: Vector3, b: AABB) -> Vector3:
	var a := q - b.position; var c := b.end - q
	var m := minf(minf(minf(a.x, c.x), minf(a.y, c.y)), c.z)
	if m == c.z: q.z = b.end.z
	elif m == a.y: q.y = b.position.y
	elif m == c.y: q.y = b.end.y
	elif m == a.x: q.x = b.position.x
	else: q.x = b.end.x
	return q


## The sharpest corner, measured over a centimetre or so.
func bend() -> float:
	var m := 0.0
	for i in range(1, N - 1): m = maxf(m, (p[i] - p[i - 1]).angle_to(p[i + 1] - p[i]) / maxf(length / (N - 1), 0.5))
	return m


func draw() -> void:
	_side.resize(N)
	# carry a sideways direction along the cable without twist, then turn it to match the plug
	var s := side0
	for i in range(N - 1, -1, -1):
		var d := (p[mini(i + 1, N - 1)] - p[maxi(i - 1, 0)]).normalized()
		s = (s - d * s.dot(d)).normalized()
		_side[i] = s
	_mat.set_shader_parameter("pts", p)
	var room := AABB(p[0], Vector3.ZERO)
	for q in p: room = room.expand(q)
	_wire.custom_aabb = room.grow(3.0) # where the wires really are
	_mat.set_shader_parameter("side", _side)
	_mat.set_shader_parameter("len", length)
	for k in _combs.size():
		var i := [5, 10, 15][k] as int
		var d := (p[i + 1] - p[i - 1]).normalized()
		_combs[k].transform = Transform3D(Basis(_side[i], d.cross(_side[i]), d), p[i])


## Once the cable has come to rest it costs nothing.
var _ahead := 0.0
var still := true

func _process(dt: float) -> void:
	if awake <= 0 or not is_visible_in_tree(): still = true; return
	still = false; _ahead = minf(_ahead + dt, 0.034)
	while _ahead > 0.0:
		_ahead -= 1.0 / 60.0; awake -= 1
		var was := p.duplicate(); step()
		var most := 0.0
		for i in N: most = maxf(most, was[i].distance_squared_to(p[i]))
		if most < 0.000016 and awake < 60: awake = 0; break
	var seg := length / (N - 1); _pin(seg, clampi(int(ceil(straight / seg)), 1, 4)) # the plug end follows its plug exactly
	draw()
