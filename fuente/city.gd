class_name City
extends Node3D
## El barrio: sol, cielo, edificios de KayKit, árboles, mar y la Torre de Hércules al fondo.
var machines := []
var gates := []
var clumps := []
var env: Environment
var sun: DirectionalLight3D
var evaristo: Node3D
var brais: Node3D
var leaf: ShaderMaterial
var fl: Font
func _box(p: Vector3, s: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; c.shape = x; b.add_child(c); b.position = p; add_child(b); return b
func _kk(n: String, p: Vector3, ry := 0.0, s := 5.0) -> Node3D:
	var o: Node3D = load("res://city/%s.gltf" % n).instantiate(); o.position = p; o.rotation_degrees.y = ry; o.scale = Vector3.ONE * s; add_child(o); return o
func build() -> void:
	fl = load("res://fonts/lilita.woff2")
	leaf = ShaderMaterial.new(); leaf.shader = load("res://leaf.gdshader")
	var we := WorldEnvironment.new(); env = Environment.new(); we.environment = env; add_child(we)
	var sm := ShaderMaterial.new(); sm.shader = load("res://sky.gdshader"); var sky := Sky.new(); sky.sky_material = sm; sky.radiance_size = Sky.RADIANCE_SIZE_128; sky.process_mode = Sky.PROCESS_MODE_QUALITY
	env.background_mode = Environment.BG_SKY; env.sky = sky; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("b9d4ff"); env.ambient_light_energy = .42 if RenderingServer.get_current_rendering_method() != "gl_compatibility" else .55; env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = .92; env.tonemap_white = 2.6
	env.glow_enabled = true; env.glow_intensity = .35; env.glow_bloom = .04; env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true; var fw := RenderingServer.get_current_rendering_method() != "gl_compatibility"; env.adjustment_saturation = 1.42 if fw else 1.18; env.adjustment_contrast = 1.14 if fw else 1.05
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_DEPTH; env.fog_light_color = Color("bfe4f7"); env.fog_depth_begin = 110; env.fog_depth_end = 700; env.fog_density = .75; env.fog_sky_affect = 0.0
	quality()
	sun = DirectionalLight3D.new(); sun.rotation_degrees = Vector3(-44, 142, 0); sun.light_color = Color("fff0d2"); sun.light_energy = .95; sun.shadow_enabled = true; sun.directional_shadow_max_distance = 48; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.shadow_blur = 1.2; sun.shadow_opacity = .86; add_child(sun)
	# suelo general
	_plane(Vector3(0, -.03, -96), Vector2(240, 258), M.mat(Color("a9c46a"), .95)); _plane(Vector3(0, -.04, -244), Vector2(300, 50), M.mat(Color("f3dca4"), .95))
	_box(Vector3(0, -.5, -130), Vector3(300, 1, 330))
	for s in [-1, 1]:
		_plane(Vector3(s * 33.2, .0, -94), Vector2(9, 252), M.mat(Color("6d7080"), .9)); _plane(Vector3(s * 39.6, .02, -94), Vector2(3.8, 252), M.mat(Color("d9d2c4"), .9))
		for i in 41: _plane(Vector3(s * 33.2, .012, 28 - i * 6), Vector2(.22, 2.6), M.mat(Color("f6efe0"), .8))
		for z in G.nz - 1:
			var r: Rect2 = Data.ZONES[z][1]; var x0 := r.size.x * .5; _plane(Vector3(s * (x0 + 28.7) * .5, -.005, r.get_center().y), Vector2(28.7 - x0, r.size.y + 4), M.mat(Color("d9d2c4"), .9))
	_edges(); _school(); _avenue(); _pitch(); _beach(); _sea(); _tower()
	var bl := ["building_D_withoutBase", "building_A_withoutBase", "building_F_withoutBase", "building_C_withoutBase", "building_H_withoutBase", "building_B_withoutBase", "building_G_withoutBase", "building_E_withoutBase"]
	for s in [-1, 1]:
		var z := 22.0; var i := 0 if s < 0 else 3
		while z > -208:
			var n: String = bl[i % 8]; var w: float = {"A": 1.2, "B": 1.6, "C": 1.2, "D": 1.6}.get(n[9], 2.0) * 5.6
			_kk(n, Vector3(s * 45.4, -.5, z - w * .5), 90.0 if s < 0 else -90.0, 5.6); z -= w + .15; i += 1
	for i in 19:
		_kk(["car_taxi", "car_hatchback", "car_sedan", "car_police", "car_stationwagon"][i % 5], Vector3((-35.6 if i % 2 else 35.6), .36, 12 - i * 11.7), 0 if i % 2 else 180, 5.0)
	for z in [8, -8, -22, -36, -50, -66, -80, -94, -108, -122, -164, -182, -198, -212]:
		for s in [-1, 1]:
			var hx: float = Data.ZONES[_zof(z)][1].size.x * .5 + 2.2
			_kk("streetlight", Vector3(hx * s, 0, z), 0.0 if s > 0 else 180.0, 5.2)
	for p in [[14.8, 2], [-14.8, -3], [22.9, -30], [-22.9, -44], [22.9, -52]]: _kk("bench", Vector3(p[0], 0, p[1]), 90 if p[0] < 0 else -90, 5)
	for p in [[-15.4, 9, "dumpster"], [15.4, 9.4, "dumpster"], [23, -20, "trash_A"], [-15.2, 5.5, "box_A"], [15, -9, "firehydrant"], [-23, -28, "firehydrant"]]: _kk(p[2], Vector3(p[0], 0, p[1]), randf() * 40, 5)
	for p in [[-16.5, 0], [17, 5.5], [-17, 12], [16.8, -7], [-25.5, -20], [25.3, -26], [-25.6, -36], [25.6, -42], [-25.4, -52], [25, -56.5], [-24.6, 4], [25, 6], [-21, 20], [21, 21], [-41, -30], [41.2, -64], [-41, -78], [41, -14], [13, 21], [-12, 21], [24, -70], [-24, -78], [24, -90], [-24, -100], [-41, -110], [41, -120], [-41, -136], [41, -150], [-41, -160], [41, -176], [-41, -190], [41, -204]]: _tree(Vector3(p[0], 0, p[1]), randf_range(.9, 1.25))
	_flush()
	for z in G.nz:
		var m := Chars.machine(); m.position = Data.ZONES[z][5]; m.rotation_degrees.y = [218, 150, 215, 150, 215, 150][z]; add_child(m); machines.append(m)
	evaristo = Chars.person(Color("efc19c"), Color("e9e4d6"), Color("3c6fb5"), Color("b9b5b8"), "conserje"); evaristo.position = Vector3(-9.6, 0, 6.6); evaristo.rotation_degrees.y = -118; add_child(evaristo)
	var br := Node3D.new(); evaristo.add_child(br); br.position = Vector3(.42, 0, -.22); M.add(br, M.cyl(.022, .022, 1.5, 10), M.mat(Color("b46a35")), Vector3(0, .82, 0)); M.add(br, M.rbox(Vector3(.34, .20, .12), .05), M.mat(Color("ffd23f")), Vector3(0, .12, 0))
	evaristo.get_node("body/arm1").rotation.x = .7
	brais = Chars.person(Color("f0b58a"), Color("3fbf8f"), Color("3a4a7a"), Color("8a4a22"), "brais"); add_child(brais); npcs()

func _zof(z: float) -> int:
	for i in G.nz:
		if z > Data.ZONES[i][1].position.y - 2.0: return i
	return G.nz - 1
func quality() -> void:
	env.ssao_enabled = G.high; env.ssao_radius = .7; env.ssao_intensity = 2.6; env.ssao_power = 1.4; env.ssao_light_affect = .18
	env.ssil_enabled = G.high; env.ssil_radius = 2.5; env.ssil_intensity = .55
	get_viewport().msaa_3d = Viewport.MSAA_4X if G.high else Viewport.MSAA_2X
	get_viewport().scaling_3d_scale = 1.0 if G.high else .8
	if sun: sun.directional_shadow_max_distance = 48 if G.high else 28
func _plane(p: Vector3, s: Vector2, m: Material) -> void:
	var i := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = s; i.mesh = q; i.material_override = m; i.position = p; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(i)
func _hedge(a: Vector3, b: Vector3) -> void:
	var L := a.distance_to(b); var c := (a + b) * .5; var along := absf(a.x - b.x) > absf(a.z - b.z)
	M.add(self, M.rbox(Vector3(L + .3 if along else .8, .55, .8 if along else L + .3), .08), M.mat(Color("efe6d6"), .8), c + Vector3.UP * .27)
	_box(c + Vector3.UP * 30, Vector3(L if along else .8, 60, .8 if along else L)) # altas: con el cañón se salta mucho
	var n := int(L / .62)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(1, n)); clumps.append(Transform3D(Basis().scaled(Vector3(.52, .50, .52) * randf_range(.9, 1.2)), p + Vector3(randf_range(-.08, .08), .82, randf_range(-.08, .08))))
func _edges() -> void:
	_hedge(Vector3(-12.6, 0, 12.6), Vector3(12.6, 0, 12.6))
	for z in G.nz:
		var r: Rect2 = Data.ZONES[z][1]; var x := r.size.x * .5 + .6; var z0 := r.position.y - 1.2; var z1 := r.end.y + (1.2 if z > 0 else 0.0)
		if z < G.nz - 1:
			for s in [-1, 1]: _hedge(Vector3(x * s, 0, z1), Vector3(x * s, 0, z0))
			var w := maxf(x, Data.ZONES[z + 1][1].size.x * .5 + .6); var gz := r.position.y - 2.0
			for s in [-1, 1]: _hedge(Vector3(3.6 * s, 0, gz), Vector3(w * s, 0, gz))
			_gate(gz)
	for s in [-1, 1]: _box(Vector3(30.8 * s, 30, -242), Vector3(.8, 60, 46))
	_box(Vector3(0, 30, -262.6), Vector3(64, 60, .4))
func _gate(gz: float) -> void:
	var g := Node3D.new(); g.position = Vector3(0, 0, gz); add_child(g)
	for s in [-1, 1]: M.add(self, M.rbox(Vector3(.8, 2.6, .8), .12), M.mat(Color("fff3e0"), .6), g.position + Vector3(3.1 * s, 1.3, 0)); M.add(self, M.sph(.34), M.mat(Color("ff5fa2"), .3), g.position + Vector3(3.1 * s, 2.85, 0))
	for i in 9: M.add(g, M.rbox(Vector3(.12, 1.9, .10), .04), M.mat(Color("17b3a3"), .4), Vector3(-2.4 + i * .6, 1.0, 0))
	for y in [.45, 1.6]: M.add(g, M.rbox(Vector3(5.5, .14, .12), .05), M.mat(Color("17b3a3"), .4), Vector3(0, y, 0))
	var sg := M.add(g, M.rbox(Vector3(2.7, .72, .10), .08), M.mat(Color("ffd23f"), .5), Vector3(0, 1.32, .12)); sg.rotation_degrees.z = -2
	var l := Label3D.new(); l.name = "l"; l.font = fl; l.font_size = 56; l.pixel_size = .0048; l.modulate = Color("3b1736"); l.outline_size = 0; l.position = Vector3(0, 1.32, .19); g.add_child(l)
	gates.append({"n": g, "b": _box(g.position + Vector3(0, 30, 0), Vector3(8, 60, .5)), "open": false})
func _avenue() -> void:
	for p in [[-18.2, -66, 0], [18.2, -72, 180], [-18.2, -92, 0], [18.2, -88, 180], [18.2, -102, 180], [-18.2, -104, 0]]:
		_kk(["car_taxi", "car_hatchback", "car_sedan"][int(absf(p[1])) % 3], Vector3(p[0], .36, p[1]), p[2]); _box(Vector3(p[0], .8, p[1]), Vector3(2.1, 1.6, 4.6))
	for s in [-1, 1]: _kk("trafficlight_A", Vector3(20.9 * s, 0, -69.5), 0 if s > 0 else 180, 5.2); _kk("trafficlight_A", Vector3(20.9 * s, 0, -100.5), 0 if s > 0 else 180, 5.2)
func _pitch() -> void:
	var wh := M.mat(Color("ffffff"), .4)
	for s in [-1, 1]:
		var z: float = -143 + 26.0 * s
		for x in [-3.6, 3.6]: M.add(self, M.cyl(.07, .07, 2.5, 12), wh, Vector3(x, 1.25, z)); _box(Vector3(x, 1.2, z), Vector3(.2, 2.4, .2))
		M.add(self, M.cyl(.07, .07, 7.3, 12), wh, Vector3(0, 2.5, z), Vector3(0, 0, 90))
		for i in 13: M.add(self, M.cyl(.012, .012, 2.8, 5), M.mat(Color(1, 1, 1, .7)), Vector3(-3.6 + i * .6, 1.25, z + .7 * s), Vector3(28 * -s, 0, 0))
		for k in 5: # gradas
			M.add(self, M.rbox(Vector3(1.3, .7 + k * .7, 46), .08), M.mat(Color("cfcad8"), .8), Vector3(s * (29.2 + k * 1.25) - s * .6, .35 + k * .35, -143))
			_box(Vector3(s * (29.2 + k * 1.25) - s * .6, .35 + k * .35, -143), Vector3(1.3, .7 + k * .7, 46))
			for q in 3: M.add(self, M.rbox(Vector3(.55, .42, 13.6), .12), M.mat([Color("3d7bf0"), Color("fdfdfd"), Color("3d7bf0")][q], .5), Vector3(s * (28.7 + k * 1.25), .92 + k * .7, -158 + q * 15))
		for z2 in [-118, -168]:
			M.add(self, M.cyl(.22, .16, 15, 12), M.mat(Color("c9ced8"), .4), Vector3(27.6 * s, 7.5, z2)); M.add(self, M.rbox(Vector3(.5, 2.2, 3.6), .12), M.mat(Color("8b90a0"), .4), Vector3(27.4 * s, 15.6, z2))
			for a in 6: M.add(self, M.sph(.42, 12), M.mat(Color("fff6cf"), .3, 0, 1.3), Vector3(27.1 * s, 15.0 + (a / 3) * 1.1, z2 - 1.1 + (a % 3) * 1.1))
func _beach() -> void:
	for i in 10:
		var s := -1 if i % 2 else 1; var p := Vector3(s * (33.5 + (i * 7) % 5), 0, -226 - i * 3.6); var c: Color = [Color("ea4335"), Color("ffd23f"), Color("17b3a3"), Color("4b7bff")][i % 4]
		M.add(self, M.cyl(.05, .05, 2.6, 10), M.mat(Color("ffffff"), .5), p + Vector3(0, 1.3, 0), Vector3(0, 0, 6)); M.add(self, M.cyl(1.7, .05, .75, 10), M.mat(c, .6), p + Vector3(-.13, 2.65, 0), Vector3(0, 0, 6)); M.add(self, M.rbox(Vector3(1.0, .05, 2.0), .02), M.mat(c.lightened(.35), .9), p + Vector3(1.7, .04, .4), Vector3(0, 14, 0))
	var o := Vector3(-25.5, 0, -259); var w := M.mat(Color("fffaf0"), .6); var r := M.mat(Color("ea4335"), .5) # socorrista
	for x in [-1, 1]:
		for z in [-1, 1]: M.add(self, M.cyl(.07, .07, 2.8, 8), w, o + Vector3(.8 * x, 1.4, .8 * z), Vector3(6 * z, 0, -6 * x))
	M.add(self, M.rbox(Vector3(1.9, .14, 1.9), .05), r, o + Vector3(0, 2.8, 0)); M.add(self, M.rbox(Vector3(1.0, 1.0, .14), .05), w, o + Vector3(0, 3.4, .6)); M.add(self, M.rbox(Vector3(1.0, .14, .9), .05), w, o + Vector3(0, 3.1, .1)); M.add(self, M.cyl(1.5, .05, .7, 8), r, o + Vector3(0, 5.0, 0)); M.add(self, M.cyl(.04, .04, 2.2, 8), w, o + Vector3(0, 3.9, .7)); _box(o + Vector3.UP, Vector3(1.9, 3, 1.9))
func npcs() -> void: # van contigo de zona en zona
	var m: Vector3 = Data.ZONES[G.zone][5]; var s := signf(m.x)
	if G.zone > 0: evaristo.position = m + Vector3(2.9 * s, 0, 1.2); evaristo.rotation_degrees.y = 60.0 * s + 180
	brais.position = m + Vector3(3.0 * s, 0, 2.9) if G.zone > 0 else Vector3(-9.0, 0, 9.4); brais.rotation_degrees.y = 60.0 * s + 200
func open_gate(k: int, now := false) -> void:
	var g: Dictionary = gates[k]
	if g.open: return
	g.open = true; g.b.queue_free()
	if now: g.n.visible = false
	else: create_tween().tween_property(g.n, "position:y", -2.6, 1.4).set_trans(Tween.TRANS_CUBIC)
func _tree(p: Vector3, s: float) -> void:
	var m := M.mat(Color("8a5a38"), .9); M.add(self, M.cyl(.24 * s, .15 * s, 2.6 * s, 10), m, p + Vector3(0, 1.3 * s, 0)); M.add(self, M.cyl(.12 * s, .07 * s, 1.2 * s, 8), m, p + Vector3(.32 * s, 2.3 * s, 0), Vector3(0, 0, -38))
	_box(p + Vector3.UP, Vector3(.5, 3, .5))
	clumps.append(Transform3D(Basis().scaled(Vector3.ONE * 1.45 * s), p + Vector3(0, 3.7 * s, 0)))
	for i in 7:
		var a := i * TAU / 6.0 + randf(); clumps.append(Transform3D(Basis().scaled(Vector3.ONE * randf_range(.8, 1.1) * s), p + (Vector3(cos(a) * 1.05, 3.2 + randf_range(-.2, .5), sin(a) * 1.05) if i < 6 else Vector3(.1, 4.7, 0)) * s))
func _flush() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = M.sph(1.0, 18); mm.instance_count = clumps.size()
	for i in clumps.size(): mm.set_instance_transform(i, clumps[i])
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = leaf; add_child(mi)
func _school() -> void:
	var w := M.mat(Color("ffe2b8"), .8); var r := M.mat(Color("d1583f"), .7); var g := M.mat(Color("7fd0f0"), .15, .1); var c := M.mat(Color("fffaf0"), .6)
	M.add(self, M.rbox(Vector3(34, 9, 7), .15), w, Vector3(0, 4.5, 29)); M.add(self, M.rbox(Vector3(34.8, .7, 7.8), .15), r, Vector3(0, 9.2, 29)); M.add(self, M.rbox(Vector3(8, 11.5, 7.8), .15), M.mat(Color("ff9d5c"), .8), Vector3(0, 5.75, 28.8)); M.add(self, M.rbox(Vector3(8.8, .7, 8.6), .15), r, Vector3(0, 11.8, 28.8))
	for y in [2.6, 6.2]:
		for x in [-14.5, -11.3, -8.1, 8.1, 11.3, 14.5]: M.add(self, M.rbox(Vector3(2.4, 2.1, .3), .08), c, Vector3(x, y, 25.5)); M.add(self, M.rbox(Vector3(2.0, 1.7, .3), .04), g, Vector3(x, y, 25.42)); M.add(self, M.rbox(Vector3(.12, 1.7, .32), .03), c, Vector3(x, y, 25.40))
	M.add(self, M.rbox(Vector3(3.4, 3.4, .4), .1), M.mat(Color("17807a"), .5), Vector3(0, 1.7, 24.9)); M.add(self, M.rbox(Vector3(.1, 3.2, .42), .03), c, Vector3(0, 1.7, 24.88))
	M.add(self, M.cyl(1.0, 1.0, .2, 30), c, Vector3(0, 9.6, 24.9), Vector3(90, 0, 0)); M.add(self, M.rbox(Vector3(.1, .7, .1), .03), M.mat(Color("2c2140")), Vector3(0, 9.85, 24.75)); M.add(self, M.rbox(Vector3(.5, .1, .1), .03), M.mat(Color("2c2140")), Vector3(-.2, 9.6, 24.75))
	var l := Label3D.new(); l.text = "IES AS PEGAS"; l.font = fl; l.font_size = 170; l.outline_size = 40; l.outline_modulate = Color("3b1736"); l.pixel_size = .0075; l.position = Vector3(0, 6.4, 24.8); l.rotation_degrees.y = 180; add_child(l)
	# canastas del patio
	for s in [-1, 1]:
		var z: float = 11.3 * s; M.add(self, M.cyl(.08, .08, 3.2, 10), M.mat(Color("4b7bff"), .4), Vector3(0, 1.6, z)); M.add(self, M.rbox(Vector3(1.8, 1.1, .08), .04), c, Vector3(0, 3.3, z - .25 * s)); M.add(self, M.rbox(Vector3(.6, .42, .1), .03), r, Vector3(0, 3.1, z - .26 * s)); M.add(self, M.tor(.20, .25), M.mat(Color("ff7a1f"), .4), Vector3(0, 2.85, z - .55 * s)); _box(Vector3(0, 1.5, z), Vector3(.3, 3, .3))
func _sea() -> void:
	var m := ShaderMaterial.new(); m.shader = load("res://sea.gdshader"); _plane(Vector3(0, -.22, -566), Vector2(1600, 600), m); _plane(Vector3(0, -.12, -264), Vector2(300, 10), M.mat(Color("f3dca4"), .95))
	for i in 6: # veleros
		var p := Vector3(-100 + i * 38, -.3, -310 - (i * 53) % 90); M.add(self, M.rbox(Vector3(5, 1.2, 1.8), .5), M.mat([Color("ea4335"), Color("fffaf0"), Color("ffd23f")][i % 3], .5), p + Vector3.UP * .5)
		var s := PrismMesh.new(); s.size = Vector3(3.6, 6, .1); s.left_to_right = .1; M.add(self, s, M.mat(Color("ffffff"), .8), p + Vector3(.3, 4.4, 0))
func _tower() -> void:
	var o := Vector3(26, -3, -400); var a := M.mat(Color("e8d3a4"), .85); var b := M.mat(Color("c9ae78"), .85); var dk := M.mat(Color("6d5636"), .9)
	M.add(self, M.sph(1.0, 40), M.mat(Color("6fae4a"), .95), o, Vector3.ZERO, Vector3(100, 17, 48)); M.add(self, M.sph(1.0, 40), M.mat(Color("5c9a44"), .95), o + Vector3(-95, 0, -40), Vector3.ZERO, Vector3(80, 12, 40)); M.add(self, M.sph(1.0, 40), M.mat(Color("7f9a86"), .95), o + Vector3(150, 0, -120), Vector3.ZERO, Vector3(140, 24, 40))
	o.y += 14.0
	M.add(self, M.rbox(Vector3(15, 2, 15), .2), b, o + Vector3(0, .8, 0)); M.add(self, M.rbox(Vector3(10, 32, 10), .15), a, o + Vector3(0, 17, 0))
	for k in 4: # la rampa en espiral de la fachada
		for f in 4:
			var h := 5.5 + k * 7.6 + f * 1.9; var r := M.add(self, M.rbox(Vector3(11, .55, .7), .1), b, o + Vector3(0, h, 0) + Vector3(0, 0, 5.05).rotated(Vector3.UP, f * PI / 2)); r.rotation = Vector3(0, f * PI / 2, deg_to_rad(9.5))
	for f in 4:
		for k in 4:
			for s in ([-1, 1] if k % 2 else [0]): M.add(self, M.rbox(Vector3(1.3, 2.3, .4), .1), dk, o + Vector3(0, 8.6 + k * 7.2, 0) + Vector3(s * 2.4, 0, 5.0).rotated(Vector3.UP, f * PI / 2), Vector3(0, f * 90, 0))
	M.add(self, M.rbox(Vector3(11.2, 1, 11.2), .2), b, o + Vector3(0, 33.2, 0)); M.add(self, M.cyl(3.8, 3.6, 6, 8), a, o + Vector3(0, 36.4, 0)); M.add(self, M.cyl(4.2, 4.2, .7, 8), b, o + Vector3(0, 39.6, 0)); M.add(self, M.cyl(2.2, 2.0, 5, 8), a, o + Vector3(0, 42.2, 0)); M.add(self, M.cyl(1.5, 1.5, 2.2, 12), M.mat(Color("ffe9a0"), .2, 0, 1.0), o + Vector3(0, 45.6, 0)); M.add(self, M.cyl(1.9, .1, 1.6, 12), b, o + Vector3(0, 47.4, 0))
func _process(_d: float) -> void:
	var t := Time.get_ticks_msec() * .001
	for m in machines: m.get_node("g").rotation.z = t * 2.0
	if brais: brais.get_node("body/head").rotation.x = absf(sin(t * 4.2)) * .16; brais.get_node("body").rotation.z = sin(t * 2.1) * .05
	if evaristo: evaristo.get_node("body").rotation.y = sin(t * .8) * .12; evaristo.get_node("body/head").rotation.x = sin(t * 1.7) * .05
