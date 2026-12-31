extends Node
## Desktop only. ICONS=folder draws every part once and writes icons.webp and icons.json there. Run it again when parts or models change.

## Where the camera stands for each kind of part, and which way is up.
const FROM := {"cpu": [Vector3(0.3, -0.55, 1.0), Vector3.UP], "board": [Vector3(-0.35, 0.2, 1.0), Vector3.UP], "ram": [Vector3(1.0, 0.45, 0.42), Vector3.BACK], "cooler": [Vector3(1.0, -0.75, 0.5), Vector3.BACK],
	"gpu": [Vector3(0.3, -1.0, 0.62), Vector3.BACK], "psu": [Vector3(-0.62, 0.45, 1.0), Vector3.UP], "case": [Vector3(0.72, 0.28, 1.0), Vector3.UP], "roof": [Vector3(0.42, 0.5, -1.0), Vector3.UP], "disk": [Vector3(0.5, 0.42, -1.0), Vector3.UP], "drive": [Vector3(0.12, -0.75, 1.0), Vector3.UP], "fan": [Vector3(0.42, 0.22, -1.0), Vector3.UP], "cables": [Vector3(0.1, 0.3, 1.0), Vector3.UP]}
const BIG := 3 ## drawn this many times larger, then shrunk for clean edges

var g: Node3D


func _ready() -> void:
	RenderingServer.render_loop_enabled = false; await get_tree().process_frame
	var where := OS.get_environment("ICONS"); var only := OS.get_environment("ONLY"); var n := 0
	for r in Parts.LIST: n += Parts.LIST[r].size()
	var sheet := Image.create_empty(Icons.SIDE * Icons.ACROSS, Icons.SIDE * ceili(float(n) / Icons.ACROSS), false, Image.FORMAT_RGBA8); var at := {}
	var v := SubViewport.new(); v.own_world_3d = true; v.transparent_bg = true; v.msaa_3d = Viewport.MSAA_4X; v.size = Vector2i.ONE * Icons.SIDE * BIG; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v)
	var cam := Camera3D.new(); cam.fov = 18; cam.far = 1000; v.add_child(cam); cam.cull_mask = 1; cam.current = true
	get_viewport().disable_3d = true
	for q in [["shade_on", 0.0], ["in_case", 0.0], ["power", 0.0], ["card_at", Vector3(0, 0, 4000)], ["room", Vector3(4000, -4000, -4000)]]: Kit.set_light(q[0], q[1])
	for role in Parts.LIST:
		for id in Parts.LIST[role]:
			at[id] = at.size()
			if only != "" and only != role: continue
			var b := Parts.READY.duplicate(); b[role] = id
			if role == "cpu": b.board = Parts.LIST.board.keys().filter(func(q): return Parts.LIST.board[q].socket == Parts.LIST.cpu[id].socket)[0]
			Parts.apply(b); Kit.set_light("room", Vector3(4000, -4000, -4000))
			var p := _part(role); v.add_child(p); _look(cam, p, role)
			# turn part and camera together, so the lamp shines on the side you see
			var lit := Transform3D(Basis.looking_at(-Vector3(-0.25, 0.30, 1.0).normalized()) * cam.transform.basis.inverse(), Vector3.ZERO); p.transform = lit; cam.transform = lit * cam.transform
			RenderingServer.render_loop_enabled = true
			for i in 2: await RenderingServer.frame_post_draw
			RenderingServer.render_loop_enabled = false
			var pic := v.get_texture().get_image(); pic.convert(Image.FORMAT_RGBA8); pic.resize(Icons.SIDE, Icons.SIDE, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(pic, Rect2i(0, 0, Icons.SIDE, Icons.SIDE), Vector2i(at[id] % Icons.ACROSS, at[id] / Icons.ACROSS) * Icons.SIDE); v.remove_child(p); p.free()
	sheet.save_webp(where + "/icons.webp", true, 0.9)
	var f := FileAccess.open(where + "/icons.json", FileAccess.WRITE); f.store_string(JSON.stringify(at) + "\n"); f.close()
	print("ICONS OK, %d" % at.size()); get_tree().quit()


func _part(role: String) -> Node3D:
	var o := Node3D.new(); var M := Models
	match role:
		"cpu": o.add_child(M.cpu())
		"board": o.add_child(M.board())
		"ram":
			for i in 2: var s := M.ram(); s.position = Vector3(-i * 2.2, i * 1.6, 0); o.add_child(s)
		"cooler":
			o.add_child(M.cooler())
			if Parts.liquid(): # with its radiator beside it, joined by the hoses
				var r := M.radiator(); r.transform = Transform3D(Basis(Vector3(0.6, 0.8, 0), Vector3(-0.8, 0.6, 0), Vector3(0, 0, 1)), Vector3(-9, 7, 6.5)); o.add_child(r)
				for q in M.hose_ends(): var a: Vector3 = r.transform * ((q[0] as Vector3) - M.rad_at()); var b: Vector3 = q[1]; o.add_child(Kit.new().add(Mat.RUBBER, Kit.tube([b, b + Vector3(3, 0.5, 0.2), (a + b) / 2 + Vector3(5, -2, -2), a + Vector3(2.4, -1.8, -0.5), a], 0.55, 10)).done())
		"gpu": o.add_child(M.gpu())
		"psu": o.add_child(M.psu())
		"case":
			o.add_child(M.pc_case()); o.add_child(M.front())
			for q in M.front_fans(): var f := M.fan(); f.transform = Transform3D(Basis(Vector3.UP, -PI / 2), q); o.add_child(f)
		"drive": o.add_child(M.ssd())
		"roof":
			for i in Parts.of("roof").n: var f := M.roof_fan(); f.position.x = i * 12.4; o.add_child(f)
			if Parts.of("roof").n == 0: # the bare grille
				var k := Kit.new(); k.box(Mat.SHELL, 25, 1.2, 0.9, 0, 6.4, 0, 0.3).box(Mat.SHELL, 25, 1.2, 0.9, 0, -6.4, 0, 0.3)
				for i in 14: k.box(Mat.SHELL, 0.8, 12, 0.5, -11.7 + i * 1.8, 0, 0, 0.12)
				o.add_child(k.done())
		"disk": o.add_child(M.disk())
		"fan": o.add_child(M.fan())
		"cables":
			var c := Cable.new(); c.setup(12, 2, 0.15, 0.4, Color(Parts.of("cables").tint * 256 + 255), Color(Parts.of("cables").tint2 * 256 + 255)); c.src = Vector3(-7, -7, -4); c.src_dir = Vector3(0, 1, 0); c.plug_at = Vector3(5, -2.5, 0); c.plug_out = Vector3(0, 1, 0); c.side0 = Vector3(1, 0, 0.25).normalized(); c.straight = 1.6; c.tail = 1.9; c.slack = 7.0; c.fit_length(c.plug_at)
			o.add_child(c); c.reset()
			for i in 200: c.step()
			c.draw(); var plug := M.plug_of("main"); plug.transform = Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, -1, 0)).inverse() , c.plug_at); o.add_child(plug)
	return o


## Fills the picture with the part, whatever its size.
func _look(cam: Camera3D, p: Node3D, role: String) -> void:
	var box: AABB = Acts.Act.shape_of(p)
	if role == "cables": box = AABB(Vector3(-9.5, -7, -4), Vector3(17.5, 16, 6))
	var mid := box.get_center(); var d: Vector3 = (FROM[role][0] as Vector3).normalized(); var b := Basis.looking_at(-d, FROM[role][1]); var most := 0.0; var away := 0.0
	var lo := Vector2(1e9, 1e9); var hi := -lo
	for i in 8:
		var q := b.inverse() * (box.get_endpoint(i) - mid); lo = lo.min(Vector2(q.x, q.y)); hi = hi.max(Vector2(q.x, q.y)); away = maxf(away, q.z)
	most = maxf(hi.x - lo.x, hi.y - lo.y) * 0.53; var c := (lo + hi) / 2
	cam.transform = Transform3D(b, mid + b * Vector3(c.x, c.y, 0) + d * (most / tan(deg_to_rad(9.0)) + away * 0.6)); cam.near = 1.0
