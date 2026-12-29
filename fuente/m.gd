class_name M
## Fábrica de mallas redondeadas y materiales. Todo lo que no es de KayKit sale de aquí.
static var _mats := {}
static var _rough: Texture2D
static var _norm: Texture2D
static func mat(c: Color, rough := 0.55, metal := 0.0, emi := 0.0) -> StandardMaterial3D:
	var k := "%s%s%s%s" % [c.to_html(), rough, metal, emi]
	if _mats.has(k): return _mats[k]
	var m := StandardMaterial3D.new(); m.albedo_color = c; m.roughness = rough; m.metallic = metal
	if c.a < 1.0: m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if emi > 0.0: m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = emi
	m.rim_enabled = metal < .5; m.rim = .25; m.rim_tint = .6
	if c.a >= 1.0 and emi <= 0.0: # desgaste fino para que no parezca plástico liso
		if _rough == null: _rough = _noise(false); _norm = _noise(true)
		m.uv1_triplanar = true; m.uv1_scale = Vector3.ONE * 2.6; m.roughness_texture = _rough; m.roughness = minf(1.0, rough * 1.35)
		m.normal_enabled = true; m.normal_texture = _norm; m.normal_scale = .16
		if rough < .46 and metal < .5: m.clearcoat_enabled = true; m.clearcoat = .55; m.clearcoat_roughness = .18
	_mats[k] = m; return m
static func rbox(s: Vector3, r := 0.05, n := 6) -> ArrayMesh:
	r = minf(r, minf(s.x, minf(s.y, s.z)) * .499)
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var h := s * .5; var q := h - Vector3.ONE * r; var base := 0
	for f in 6:
		var ax := f / 2; var sg := 1.0 if f % 2 == 0 else -1.0
		var a := (ax + 1) % 3; var b := (ax + 2) % 3
		var ga := _steps(h[a], r, n); var gb := _steps(h[b], r, n)
		for i in ga.size():
			for j in gb.size():
				var p := Vector3.ZERO; p[ax] = h[ax] * sg; p[a] = ga[i]; p[b] = gb[j]
				var c := p.clamp(-q, q); var nn := (p - c).normalized()
				st.set_normal(nn); st.set_uv(Vector2(float(i) / ga.size(), float(j) / gb.size())); st.add_vertex(c + nn * r)
		var w := gb.size()
		for i in ga.size() - 1:
			for j in w - 1:
				var v := base + i * w + j
				for t in ([v, v + 1, v + w, v + w, v + 1, v + w + 1] if sg > 0 else [v, v + w, v + 1, v + w, v + w + 1, v + 1]): st.add_index(t)
		base += ga.size() * w
	return st.commit()
static func _steps(h: float, r: float, n: int) -> Array:
	var o := []; var k := maxi(2, n / 2)
	for i in k + 1: o.append(-h + r * i / k)
	for i in k + 1: o.append(h - r + r * i / k)
	return o
static func cyl(r1: float, r2: float, h: float, seg := 20) -> CylinderMesh:
	var c := CylinderMesh.new(); c.bottom_radius = r1; c.top_radius = r2; c.height = h; c.radial_segments = seg; c.rings = 1; return c
static func cap(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new(); c.radius = r; c.height = maxf(h, r * 2.0); c.radial_segments = 16; c.rings = 5; return c
static func sph(r: float, seg := 20) -> SphereMesh:
	var c := SphereMesh.new(); c.radius = r; c.height = r * 2; c.radial_segments = seg; c.rings = seg / 2; return c
static func tor(r1: float, r2: float) -> TorusMesh:
	var c := TorusMesh.new(); c.inner_radius = r1; c.outer_radius = r2; c.rings = 24; c.ring_segments = 10; return c
static func add(p: Node3D, mesh: Mesh, m: Material, pos := Vector3.ZERO, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = mesh; i.material_override = m; i.position = pos; i.rotation_degrees = rot; i.scale = sc; p.add_child(i); return i
## Pegote de chicle: esfera aplastada con bultos
static func blob(seg: int, rings: int, seed_ := 1) -> ArrayMesh:
	var n := FastNoiseLite.new(); n.seed = seed_; n.frequency = 1.25; n.noise_type = FastNoiseLite.TYPE_SIMPLEX
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings + 1:
		var a := lerpf(0.0, PI * .72, float(r) / rings)
		for s in seg:
			var b := TAU * s / seg + r * .3
			var d := Vector3(sin(a) * cos(b), cos(a), sin(a) * sin(b))
			var k := 1.0 + n.get_noise_3dv(d * 1.2) * .36
			st.set_smooth_group(0); st.add_vertex(Vector3(d.x * k, d.y * k * .62 + .12, d.z * k))
	for r in rings:
		for s in seg:
			var v := r * seg + s; var v2 := r * seg + (s + 1) % seg
			for t in [v, v + seg, v2, v2, v + seg, v2 + seg]: st.add_index(t)
	st.generate_normals(); return st.commit()

static func _noise(nm: bool) -> NoiseTexture2D:
	var f := FastNoiseLite.new(); f.frequency = .03 if not nm else .05; f.fractal_octaves = 4; f.seed = 7
	var t := NoiseTexture2D.new(); t.width = 256; t.height = 256; t.seamless = true; t.noise = f; t.as_normal_map = nm; t.bump_strength = 3.0
	if not nm: var g := Gradient.new(); g.set_color(0, Color(.55, .55, .55)); g.set_color(1, Color.WHITE); t.color_ramp = g
	return t
## Tubo por una lista de puntos (mangueras, cables)
static func tube(pts: Array, r: float, seg := 10, ribs := 0) -> ArrayMesh:
	var c := Curve3D.new()
	for i in pts.size():
		var a: Vector3 = pts[maxi(0, i - 1)]; var b: Vector3 = pts[mini(pts.size() - 1, i + 1)]; var t := (b - a) * .18; c.add_point(pts[i], -t, t)
	var n := maxi(8, pts.size() * 7) if ribs == 0 else ribs * 2; var L := c.get_baked_length(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var up := Vector3.UP
	for i in n + 1:
		var o := L * i / n; var p := c.sample_baked(o); var d := (c.sample_baked(minf(L, o + .004)) - c.sample_baked(maxf(0, o - .004))).normalized()
		var x := d.cross(up if absf(d.dot(up)) < .95 else Vector3.RIGHT).normalized(); var y := x.cross(d); var rr := r * (1.0 if ribs == 0 or i % 2 == 0 else .78)
		for s in seg: var a := TAU * s / seg; var q := x * cos(a) + y * sin(a); st.set_normal(q); st.add_vertex(p + q * rr)
	for i in n:
		for s in seg: var v := i * seg + s; var w := i * seg + (s + 1) % seg; for t in [v, v + seg, w, w, v + seg, w + seg]: st.add_index(t)
	return st.commit()
## Chapa en trapecio: ancho atrás, ancho delante, largo y grosor. Filo afilado delante.
static func plate(w0: float, w1: float, l: float, th: float) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var h := th * .5; var k := l * .86; var wk := lerpf(w0, w1, .86)
	var v := [Vector3(-w0 / 2, h, 0), Vector3(w0 / 2, h, 0), Vector3(wk / 2, h, -k), Vector3(-wk / 2, h, -k), Vector3(w1 / 2, 0, -l), Vector3(-w1 / 2, 0, -l), Vector3(-w0 / 2, -h, 0), Vector3(w0 / 2, -h, 0), Vector3(wk / 2, -h, -k), Vector3(-wk / 2, -h, -k)]
	for f in [[0, 3, 2, 1], [3, 5, 4, 2], [7, 8, 9, 6], [8, 4, 5, 9], [0, 1, 7, 6], [1, 2, 8, 7], [3, 0, 6, 9]]:
		var n: Vector3 = -(v[f[1]] - v[f[0]]).cross(v[f[2]] - v[f[0]]).normalized()
		for t in [0, 1, 2, 0, 2, 3]: st.set_normal(n); st.add_vertex(v[f[t]])
	return st.commit()
static func tag(p: Node3D, s: String, pos: Vector3, rot: Vector3, size := 1.0, c := Color("3b1736"), bg := Color("ffd23f")) -> void:
	var l := Label3D.new(); l.text = s; l.font = load("res://fonts/lilita.woff2"); l.font_size = 48; l.pixel_size = .00055 * size; l.outline_size = 0; l.modulate = c; l.position = pos; l.rotation_degrees = rot; l.shaded = true; l.double_sided = false
	p.add_child(l); var w := l.font.get_string_size(s, 0, -1, 48) * l.pixel_size
	var b := add(p, rbox(Vector3(w.x + .014 * size, w.y * .86, .003), .0014, 2), mat(bg, .5)); b.position = pos - Basis.from_euler(Vector3(deg_to_rad(rot.x), deg_to_rad(rot.y), deg_to_rad(rot.z))) * Vector3(0, 0, .0022); b.rotation_degrees = rot
static func bolt(p: Node3D, pos: Vector3, rot := Vector3.ZERO, r := .008) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation_degrees = rot; p.add_child(n)
	add(n, cyl(r, r * .85, r * .7, 6), mat(Color("c4ccd6"), .25, .85)); add(n, cyl(r * 1.5, r * 1.5, r * .2, 14), mat(Color("9aa3b0"), .3, .8), Vector3(0, -r * .3, 0))
static func gauge(p: Node3D, pos: Vector3, rot: Vector3, r := .035) -> void:
	var n := Node3D.new(); n.position = pos; n.rotation_degrees = rot; p.add_child(n)
	add(n, cyl(r, r, r * .7, 24), mat(Color("2c2140"), .35)); add(n, tor(r * .85, r * 1.12), mat(Color("d5dde6"), .2, .85), Vector3(0, r * .35, 0)); add(n, cyl(r * .86, r * .86, r * .08, 24), mat(Color("fffaf0"), .5), Vector3(0, r * .34, 0))
	for i in 7: var a := deg_to_rad(-120 + i * 40.0); add(n, rbox(Vector3(r * .07, r * .05, r * .2), r * .02, 2), mat(Color("ea4335") if i > 4 else Color("2c2140")), Vector3(sin(a) * r * .66, r * .40, -cos(a) * r * .66), Vector3(0, -rad_to_deg(a), 0))
	var nd := Node3D.new(); nd.name = "needle"; nd.position.y = r * .44; nd.rotation_degrees.y = -40; n.add_child(nd); nd.add_to_group("needle"); add(nd, rbox(Vector3(r * .09, r * .06, r * .7), r * .02, 2), mat(Color("ea4335"), .4), Vector3(0, 0, -r * .24))
