class_name Field
extends Node3D
## La alfombra de chicle: miles de pegotes en MultiMesh por trozos, y la mancha pegajosa del suelo.
const CH := 6.0
var zones := []      # {rect, sp, nx, nz, pos, chunk, slot, img, tex, chunks, seek, gold}
var near: ArrayMesh
var far: ArrayMesh
var gmat: ShaderMaterial
var fly_mm: MultiMesh
var flies := []
var free_slots := []
var t := 0.0
const FLY := 260

func build() -> void:
	near = M.blob(14, 7); far = M.blob(6, 3)
	gmat = ShaderMaterial.new(); gmat.shader = load("res://gum.gdshader")
	for z in G.nz: zones.append({}); _floor(z)
	for z in mini(G.nz, G.zone + 2): await _zone(z, false)
	fly_mm = _mm(near, FLY); fly_mm.instance_count = FLY
	var mi := MultiMeshInstance3D.new(); mi.multimesh = fly_mm; mi.material_override = gmat; mi.custom_aabb = AABB(Vector3(-60, -5, -130), Vector3(120, 60, 180)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi)
	for i in FLY: free_slots.append(i); fly_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO))

func _mm(mesh: Mesh, _n: int) -> MultiMesh:
	var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.mesh = mesh; return m

func ready_z(z: int) -> bool: return not zones[z].is_empty()
func ensure(z: int) -> void: # prepara la zona siguiente poco a poco, sin tirones
	if z < G.nz and not ready_z(z) and not _busy: _busy = true; await _zone(z, true); _busy = false
var _busy := false
var floors := []
func _floor(z: int) -> void:
	var r: Rect2 = Data.ZONES[z][1]
	var g := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = r.size + Vector2(1.2, 4.0); g.mesh = pm; g.position = Vector3(r.get_center().x, .01, r.get_center().y)
	var gm := ShaderMaterial.new(); gm.shader = load("res://ground.gdshader"); gm.set_shader_parameter("rect", Vector4(r.position.x, r.position.y, r.size.x, r.size.y)); gm.set_shader_parameter("kind", [0, 1, 3, 4, 2, 5][z])
	var pal: Array = [["d8653f", "c95532", "ffffff"], ["cfc8bb", "aba596", "6f6a60"], ["5d6070", "4c4f5e", "4c4f5e"], ["4fae3e", "3f9632", "ffffff"], ["f0dcb8", "cf5c46", "8a5a48"], ["f6dfa6", "e8c987", "d9b878"]][z]
	gm.set_shader_parameter("ca", Color(pal[0])); gm.set_shader_parameter("cb", Color(pal[1])); gm.set_shader_parameter("joint", Color(pal[2]))
	g.material_override = gm; add_child(g); floors.append(gm)
func _zone(z: int, slow: bool) -> void:
	var d: Array = Data.ZONES[z]; var r: Rect2 = d[1]; var sp: float = d[4]
	var rng := RandomNumberGenerator.new(); rng.seed = 77 + z
	var nx := int(r.size.x / sp); var nz := int(r.size.y / sp); var n := nx * nz
	var patch := FastNoiseLite.new(); patch.seed = 5 + z; patch.frequency = .16
	var hill := FastNoiseLite.new(); hill.seed = 9 + z; hill.frequency = .22
	var pos := PackedVector3Array(); pos.resize(n); var chunk := PackedInt32Array(); chunk.resize(n); var slot := PackedInt32Array(); slot.resize(n)
	var cx := int(ceil(r.size.x / CH)); var cz := int(ceil(r.size.y / CH)); var lists := []; for i in cx * cz: lists.append([])
	var saved = G.saved_alive(z, n); var al := PackedByteArray(); al.resize(n); var tot := 0; var lf := 0
	var cols := PackedColorArray(); cols.resize(n); var trs := []; trs.resize(n); var gold := {}
	var spots := [d[5], Vector3(0, 0, r.end.y - 1.0)]
	for i in n:
		if slow and i % 260 == 259: await get_tree().process_frame
		var ix := i % nx; var iz := i / nx
		var p := Vector3(r.position.x + (ix + .5 + rng.randf_range(-.3, .3)) * sp, 0, r.position.y + (iz + .5 + rng.randf_range(-.3, .3)) * sp)
		var hy := maxf(0.0, hill.get_noise_2d(p.x, p.z) * .55 + .08)
		var s := rng.randf_range(.85, 1.3)
		p.y = hy * rng.randf_range(.55, 1.0)
		pos[i] = p
		var pn := patch.get_noise_2d(p.x, p.z)
		var c: Color = Data.GUM[0]
		if pn > .25: c = Data.GUM[3]
		elif pn < -.32: c = Data.GUM[4]
		elif absf(pn) < .035: c = Data.GUM[5]
		if rng.randf() < .22: c = Data.GUM[rng.randi() % Data.GUM.size()]
		var is_gold := rng.randf() < .0009
		if is_gold: c = Color(2.2, 1.55, .25); s = 1.7; p.y += .16; pos[i] = p
		cols[i] = Color(c.r * rng.randf_range(.9, 1.08), c.g * rng.randf_range(.9, 1.08), c.b * rng.randf_range(.9, 1.08)) if not is_gold else c
		trs[i] = Transform3D(Basis.from_euler(Vector3(rng.randf_range(-.35, .35), rng.randf() * TAU, rng.randf_range(-.35, .35))).scaled(Vector3(.235, .235 + hy * .15, .235) * s), p)
		var ok := true
		for q in spots:
			if Vector2(p.x - q.x, p.z - q.z).length() < (2.3 if q == d[5] else 1.5): ok = false
		var a := 0
		if ok:
			tot += 1; a = 1 if saved == null else saved[i]
			if is_gold: gold[i] = true
		al[i] = a; lf += a
		var ck := mini(cx - 1, int((p.x - r.position.x) / CH)) + mini(cz - 1, int((p.z - r.position.y) / CH)) * cx
		chunk[i] = ck; slot[i] = -1
		if a: slot[i] = lists[ck].size(); lists[ck].append(i)
	var chunks := []
	for k in lists.size():
		if slow: await get_tree().process_frame
		var mm := _mm(far, 0); mm.instance_count = lists[k].size()
		for j in lists[k].size(): mm.set_instance_transform(j, trs[lists[k][j]]); mm.set_instance_color(j, cols[lists[k][j]])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = gmat; add_child(mi)
		var c := Vector3(r.position.x + (k % cx + .5) * CH, 0, r.position.y + (k / cx + .5) * CH)
		mi.custom_aabb = AABB(c - Vector3(CH * .55, .2, CH * .55), Vector3(CH * 1.1, 1.6, CH * 1.1)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunks.append({"mm": mm, "mi": mi, "c": c, "near": false, "n": lists[k].size()})
	var img := Image.create(nx, nz, false, Image.FORMAT_R8)
	for i in n: img.set_pixel(i % nx, i / nx, Color(al[i], 0, 0))
	var tex := ImageTexture.create_from_image(img)
	floors[z].set_shader_parameter("mask", tex)
	G.alive[z] = al; G.totals[z] = tot; G.left[z] = lf
	zones[z] = ({"rect": r, "sp": sp, "nx": nx, "nz": nz, "n": n, "pos": pos, "chunk": chunk, "slot": slot, "img": img, "tex": tex, "chunks": chunks, "cols": cols, "dirty": false, "gold": gold, "shy": _shy(z, n, al)})
	_bosses(z); _hidden(z)

func zone_at(p: Vector3) -> int:
	for z in G.nz:
		if Data.ZONES[z][1].grow(2.0).has_point(Vector2(p.x, p.z)): return z
	return -1

## Arranca pegotes en un círculo. Devuelve cuántos ha quitado y su valor.
func scrape(c: Vector3, rad: float, maxn: int, to: Node3D, off := Vector3.ZERO, boom := false, low := false, bot := false) -> Array:
	var out := 0; var val := 0.0; var gold := 0; var vis := 0
	for z in G.zone + 1:
		if not ready_z(z): continue
		var Z: Dictionary = zones[z]; var r: Rect2 = Z.rect
		if not r.grow(rad).has_point(Vector2(c.x, c.z)): continue
		var al: PackedByteArray = G.alive[z]; var sp: float = Z.sp
		var x0 := maxi(0, int((c.x - rad - r.position.x) / sp) - 1); var x1 := mini(Z.nx - 1, int((c.x + rad - r.position.x) / sp) + 1)
		var z0 := maxi(0, int((c.z - rad - r.position.y) / sp) - 1); var z1 := mini(Z.nz - 1, int((c.z + rad - r.position.y) / sp) + 1)
		var hit := []
		for iz in range(z0, z1 + 1):
			for ix in range(x0, x1 + 1):
				var i: int = iz * Z.nx + ix
				if al[i] == 0 or (bot and Z.shy.has(i)): continue
				var p: Vector3 = Z.pos[i]; var d := Vector2(p.x - c.x, p.z - c.z).length()
				if d < rad: hit.append([d, i])
		if hit.is_empty(): continue
		if hit.size() > maxn - out: hit.sort_custom(func(a, b): return a[0] < b[0])
		for h in hit:
			if out >= maxn: break
			var i: int = h[1]; out += 1
			if not (bot and G.guest): al[i] = 0; G.left[z] -= 1
			var v: float = Data.ZONES[z][3]
			if Z.gold.has(i): v *= 40.0 * (1.0 + .3 * G.ups.luck); gold += 1
			val += v
			if to != null and vis < 46: vis += 1; launch(Z.pos[i], to, off, Z.cols[i], c if boom else Vector3.INF, -1.0 if low else 0.0)
			if bot and G.guest: continue # el robot del invitado es de adorno
			if Net.on(): Net.cut(z, i, bot)
			var ck: Dictionary = Z.chunks[Z.chunk[i]]
			ck.mm.set_instance_transform(Z.slot[i], Transform3D(Basis().scaled(Vector3.ZERO), Z.pos[i])); ck.n -= 1
			if ck.n <= 0: ck.mi.visible = false
			Z.img.set_pixel(i % Z.nx, i / Z.nx, Color.BLACK)
		G.alive[z] = al; Z.dirty = true
	return [out, val, gold]

## Cooperativo: chicles que ha arrancado otro jugador
func remote_cut(z: int, idx: PackedInt32Array, to: Node3D) -> void:
	var Z: Dictionary = zones[z]; var al: PackedByteArray = G.alive[z]; var vis := 0
	for i in idx:
		if i < 0 or i >= al.size() or al[i] == 0: continue
		al[i] = 0; G.left[z] -= 1; var ck: Dictionary = Z.chunks[Z.chunk[i]]
		ck.mm.set_instance_transform(Z.slot[i], Transform3D(Basis().scaled(Vector3.ZERO), Z.pos[i])); ck.n -= 1
		if ck.n <= 0: ck.mi.visible = false
		Z.img.set_pixel(i % Z.nx, i / Z.nx, Color.BLACK)
		if to and vis < 10: vis += 1; launch(Z.pos[i], to, Vector3(0, 1.0, -.6), Z.cols[i])
	G.alive[z] = al; Z.dirty = true
func remote_hid(id: String) -> void:
	G.hid[id] = true
	for h in hidden: if h.id == id: hidden.erase(h); h.n.queue_free(); break
	count_hidden()
func remote_boss(id: String, s: float) -> void:
	if s == INF: G.bosses[id] = true
	for b in boss:
		if b.id != id or b.hp <= 0: continue
		b.hp -= maxf(0, s); b.w = 1.0
		if b.hp <= 0: _burst_boss(b, b.n)
func launch(p: Vector3, to: Node3D, off: Vector3, col: Color, boom := Vector3.INF, dur := 0.0) -> void:
	if free_slots.is_empty(): return
	var k: int = free_slots.pop_back(); fly_mm.set_instance_color(k, col)
	var v := Vector3(randf_range(-1, 1), randf_range(2.0, 4.2), randf_range(-1, 1))
	if dur < 0: v *= .25; dur = 0.0
	if boom != Vector3.INF: v = (p - boom).normalized() * randf_range(1, 4) + Vector3(0, randf_range(4, 9), 0)
	flies.append({"k": k, "p": p, "v": v, "to": to, "off": off, "t": 0.0, "d": dur if dur > 0 else randf_range(.38, .62) + (.35 if boom != Vector3.INF else 0.0), "r": randf() * TAU, "s": randf_range(.17, .24)})

func nearest(z: int, from: Vector3, tries := 26, bot := false) -> Vector3:
	var Z: Dictionary = zones[z]; var al: PackedByteArray = G.alive[z]; var best := Vector3.INF; var bd := INF
	if G.left[z] <= 0: return best
	for i in tries:
		var k: int
		if i < tries / 2: # cerca
			var q := from + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4)); var ix := int((q.x - Z.rect.position.x) / Z.sp); var iz := int((q.z - Z.rect.position.y) / Z.sp)
			if ix < 0 or iz < 0 or ix >= Z.nx or iz >= Z.nz: continue
			k = iz * Z.nx + ix
		else: k = randi() % int(Z.n)
		if al[k] and not (bot and Z.shy.has(k)):
			var d: float = from.distance_squared_to(Z.pos[k])
			if d < bd: bd = d; best = Z.pos[k]
	if best == Vector3.INF:
		var f := al.find(1, randi() % int(Z.n))
		if f < 0: f = al.find(1)
		var q := 0
		while bot and f >= 0 and Z.shy.has(f) and q < 60: f = al.find(1, f + 1); q += 1
		if f >= 0 and not (bot and Z.shy.has(f)): best = Z.pos[f]
	return best

# ---------- la búsqueda final ----------
const HIDE := [ # sitios raros donde se esconde un chicle, por zona
	[Vector3(.55, 3.55, -10.93), Vector3(.12, 1.25, 11.18), Vector3(-9.6, 1.86, 6.55), Vector3(-12.15, 1.15, -5.5), Vector3(3.1, 3.22, -13.95), Vector3(-6.0, 2.6, 5.9)],
	[Vector3(-3.05, 1.7, -14.45), Vector3(20.1, 1.15, -47.5), Vector3(-20.15, .45, -26), Vector3(7.5, 2.62, -34.3), Vector3(-.9, 1.75, -57.8), Vector3(12.5, .5, -57.55)],
	[Vector3(-18.2, 1.98, -66), Vector3(18.2, 1.98, -101.6), Vector3(17.05, .75, -72.8), Vector3(-20.1, 1.1, -79), Vector3(-7.7, 2.62, -84.6), Vector3(3.1, 3.22, -111.9)],
	[Vector3(2.1, 2.58, -117), Vector3(-1.0, 1.2, -169.75), Vector3(-3.6, 1.5, -168.93), Vector3(26.1, 1.1, -150), Vector3(-26.15, .5, -128), Vector3(9.6, 2.6, -135.3)],
	[Vector3(-28.1, 1.15, -203), Vector3(28.15, .5, -186), Vector3(-8.7, 2.62, -196.6), Vector3(3.1, 3.22, -217.9), Vector3(-16, 1.2, -217.55), Vector3(-3.05, 1.5, -175.5)],
	[Vector3(-25.4, 3.2, -258.7), Vector3(-24.55, .9, -258.1), Vector3(8.6, 2.62, -239.4), Vector3(14, .5, -218.45), Vector3(-10.5, 1.15, -218.5), Vector3(-3.05, 1.6, -218.45)],
]
const LAST := 30 # por debajo de esto empieza la búsqueda
var hidden := []
func _shy(z: int, n: int, al: PackedByteArray) -> Dictionary: # los que los robots no ven
	var rng := RandomNumberGenerator.new(); rng.seed = 900 + z; var d := {}
	while d.size() < 14:
		var i := rng.randi() % n
		if al[i] or rng.randf() < .02: d[i] = true
	return d
func _hidden(z: int) -> void:
	for i in HIDE[z].size():
		var id := "%d_%d" % [z, i]
		if G.hid.has(id): continue
		var n := Node3D.new(); add_child(n); n.position = HIDE[z][i]; var c: Color = Data.GUM[[0, 3, 4, 5, 6, 7][i]]
		var mm := _mm(M.blob(16, 8, 2), 1); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3.ONE * .17), Vector3.ZERO)); mm.set_instance_color(0, c); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var gm := ShaderMaterial.new(); gm.shader = load("res://gum.gdshader"); mi.material_override = gm; n.add_child(mi)
		for s in [-1, 1]: M.add(n, M.sph(.038, 12), M.mat(Color.WHITE, .2), Vector3(.052 * s, .07, -.135)); M.add(n, M.sph(.020, 10), M.mat(Color("2a1630"), .2), Vector3(.050 * s, .07, -.163))
		hidden.append({"n": n, "p": HIDE[z][i], "z": z, "id": id, "c": c, "sq": randf() * 3})
	count_hidden()
func count_hidden() -> void: G.hid_left = hidden.size()
func hid_in(z: int) -> int: return hidden.filter(func(h): return h.z == z).size()
func boss_near(p: Vector3) -> bool: return boss.any(func(b): return b.hp > 0 and b.hp < b.max and b.p.distance_to(p) < 8)
func boss_in(z: int) -> int: return boss.filter(func(b): return b.z == z and b.hp > 0).size()
func remaining(z: int) -> int: return G.left[z] + hid_in(z) + boss_in(z)
func searching(z: int) -> bool: return ready_z(z) and G.left[z] <= LAST and remaining(z) > 0
## Prueba a coger un escondido con la mirada (origen, dirección). Devuelve su zona o -1.
func grab(o: Vector3, f: Vector3, reach: float, to: Node3D) -> int:
	for h in hidden:
		if h.z > G.zone: continue
		var v: Vector3 = h.p + Vector3(0, .05, 0) - o; var t := v.dot(f)
		if t < 0 or t > reach or (v - f * t).length() > .42: continue
		G.hid[h.id] = true; hidden.erase(h); h.n.queue_free(); count_hidden(); launch(h.p, to, Vector3.ZERO, h.c); return h.z
	return -1
## El pegote pendiente más cercano: de suelo, escondido o gigante
func closest_left(z: int, from: Vector3) -> Vector3:
	var best := Vector3.INF; var bd := INF; var Z: Dictionary = zones[z]
	if G.left[z] <= LAST:
		var i: int = G.alive[z].find(1)
		while i >= 0:
			var d: float = from.distance_to(Z.pos[i]); if d < bd: bd = d; best = Z.pos[i]
			i = G.alive[z].find(1, i + 1)
	for h in hidden:
		if h.z == z and from.distance_to(h.p) < bd: bd = from.distance_to(h.p); best = h.p
	for b in boss:
		if b.z == z and b.hp > 0 and from.distance_to(b.p) < bd: bd = from.distance_to(b.p); best = b.p
	return best
func _hid_anim(d: float, cp: Vector3) -> void:
	for h in hidden:
		var dd: float = h.p.distance_to(cp)
		if dd > 16: continue
		if dd > .3 and absf((cp - h.p).normalized().y) < .98: h.n.look_at(cp, Vector3.UP)
		var w := .06 * sin(t * 9.0 + h.p.x * 5.0) if dd < 5 else 0.0; h.n.scale = Vector3(1 + w, 1 - w, 1 + w)
		if G.left[h.z] <= LAST and dd < 9:
			h.sq -= d
			if h.sq <= 0: h.sq = randf_range(1.6, 3.2); Sfx.play("stick", lerpf(-7.0, -24.0, dd / 9.0), 2.1, 0) # chillidito

var _lod := 0.0
var _mk := 0.0
func _process(d: float) -> void:
	t += d; _lod -= d; _mk -= d
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	_boss_anim(d, cam.global_position); _hid_anim(d, cam.global_position)
	if _lod <= 0.0:
		_lod = .25; var cp := cam.global_position
		for Z in zones:
			if Z.is_empty(): continue
			for c in Z.chunks:
				if c.n <= 0: c.mi.visible = false; continue
				var dd: float = Vector2(c.c.x - cp.x, c.c.z - cp.z).length(); var nr: bool = dd < 11.0
				if nr != c.near:
					c.near = nr; c.mm.mesh = near if nr else far
					c.mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if nr else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if _mk <= 0.0:
		_mk = .07
		for Z in zones:
			if not Z.is_empty() and Z.dirty: Z.dirty = false; Z.tex.update(Z.img)
	var i := flies.size() - 1
	while i >= 0:
		var f: Dictionary = flies[i]; f.t += d
		var u: float = f.t / f.d
		if u >= 1.0 or not is_instance_valid(f.to):
			fly_mm.set_instance_transform(f.k, Transform3D(Basis().scaled(Vector3.ZERO), Vector3.ZERO)); free_slots.append(f.k); flies.remove_at(i)
		else:
			f.v.y -= 9.0 * d; f.p += f.v * d
			var e: float = u * u * u; var g: Vector3 = f.to.global_transform * f.off
			fly_mm.set_instance_transform(f.k, Transform3D(Basis.from_euler(Vector3(f.t * 9 + f.r, f.t * 7, 0)).scaled(Vector3.ONE * f.s * (1.0 - e * .65)), f.p.lerp(g, e)))
		i -= 1

# ---------- pegotones: chicles gigantes con ojos ----------
var boss := []
func _bosses(z: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 300 + z; var r: Rect2 = Data.ZONES[z][1]; var big := M.blob(30, 15, 4)
	for i in int(Data.ZONES[z][7]):
		var id := "%d_%d" % [z, i]; var p := Vector3.ZERO
		for q in 30:
			var inx := 6.0 if z == 2 else 3.0; p = Vector3(rng.randf_range(r.position.x + inx, r.end.x - inx), 0, rng.randf_range(r.position.y + 3, r.end.y - 5)); var ok: bool = p.distance_to(Data.ZONES[z][5]) > 5.5
			for b in boss: ok = ok and p.distance_to(b.p) > 6.0
			if ok: break
		if G.bosses.has(id): continue
		var n := Node3D.new(); add_child(n); n.position = p; n.rotation.y = rng.randf() * TAU
		var c: Color = Data.GUM[[0, 3, 6, 5, 4, 7][(z + i) % 6]]; var m := ShaderMaterial.new(); m.shader = load("res://gum.gdshader"); m.set_shader_parameter("detail", .3)
		var mm := _mm(big, 1); mm.instance_count = 1; mm.set_instance_transform(0, Transform3D()); mm.set_instance_color(0, c); var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; n.add_child(mi); mi.scale = Vector3(1.15, 1.7, 1.15); mi.position.y = .1
		var eyes := Node3D.new(); n.add_child(eyes)
		for s in [-1, 1]: M.add(eyes, M.sph(.19), M.mat(Color.WHITE, .2), Vector3(.25 * s, .88, -.80)); M.add(eyes, M.sph(.10), M.mat(Color("2a1630"), .2), Vector3(.24 * s, .87, -.94)); M.add(eyes, M.rbox(Vector3(.40, .10, .20), .045), M.mat(c.darkened(.35), .4), Vector3(.25 * s, 1.05, -.86), Vector3(12, 0, -10 * s))
		var l := Label3D.new(); l.font = load("res://fonts/lilita.woff2"); l.font_size = 64; l.outline_size = 22; l.outline_modulate = Color("3b1736"); l.pixel_size = .0055; l.position.y = 1.95; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; n.add_child(l)
		var jefe: bool = i == 0; var hp: float = Data.ZONES[z][6] * [130, 190, 240, 280, 320, 360][z] * (2.4 if jefe else 1.0); var sz := 1.55 if jefe else 1.0
		if jefe: # corona de papel de chicle
			for q in 7: M.add(eyes, M.plate(.17, .02, .34, .03), M.mat(Color("ffd23f"), .25, .7), Vector3(sin(q * TAU / 7) * .42, 1.32, cos(q * TAU / 7) * .42), Vector3(-90 + 180, rad_to_deg(q * TAU / 7), 0))
			M.add(eyes, M.tor(.36, .46), M.mat(Color("ffd23f"), .25, .7), Vector3(0, 1.32, 0))
		boss.append({"n": n, "eyes": eyes, "l": l, "p": p, "hp": hp, "max": hp, "z": z, "id": id, "w": 0.0, "c": c, "jefe": jefe, "sz": sz, "cd": 1.5, "turn": 0, "air": 0.0, "jv": Vector3.ZERO, "half": false})
func hit_boss(c: Vector3, rad: float, s: float, to: Node3D) -> float: # devuelve el premio si revienta
	var prize := 0.0
	for b in boss:
		if b.hp <= 0 or b.z > G.zone or Vector2(b.p.x - c.x, b.p.z - c.z).length() > rad + .85 * b.sz: continue
		b.hp -= s; b.w = 1.0; G.tell("pegoton"); Net.push({"k": "boss", "id": b.id, "s": s})
		if randf() < .5: launch(b.p + Vector3(randf_range(-.8, .8), .9, randf_range(-.8, .8)), to, Vector3.ZERO, b.c)
		if b.hp <= 0: prize += Data.ZONES[b.z][3] * (700.0 if b.jefe else 160.0); _burst_boss(b, to)
	return prize
func _burst_boss(b: Dictionary, to: Node3D) -> void:
	b.hp = 0; G.bosses[b.id] = true; b.n.queue_free(); Sfx.play("pop", 0.0, .6)
	for i in 40: launch(b.p + Vector3(randf_range(-1, 1), randf_range(.2, 1.4), randf_range(-1, 1)), to, Vector3.ZERO, b.c, b.p)
func _boss_anim(d: float, cp: Vector3) -> void:
	for b in boss:
		if b.hp <= 0: continue
		b.w = maxf(0, b.w - d * 4); var k: float = (.62 + .38 * b.hp / b.max) * b.sz; var br := sin(t * 2.0 + b.p.x) * .03
		b.n.scale = Vector3(k * (1 + br + b.w * .12), k * (1 - br - b.w * .18), k * (1 + br + b.w * .12)); b.l.text = ("JEFE  " if b.jefe else "") + "%d %%" % int(ceil(100.0 * b.hp / b.max)); b.l.visible = b.hp < b.max or b.jefe
		if b.p.distance_to(cp) < 14: b.n.rotation.y = lerp_angle(b.n.rotation.y, atan2(-(cp.x - b.p.x), -(cp.z - b.p.z)), d * 3)
