class_name Factory
extends Node3D
## La fábrica: cinta elevada, grúas, carrito y la cadena amasar > sabor > empaquetar. Se avería y la reparas tú.
signal broke(name_)
signal fixed(name_)
signal sold(v, pos)
const H := 2.95
const KIND := { # nombre, icono, precio, crecimiento, texto, nivel máximo
	"belt": ["Cinta", "control-knobs", 15.0, 1.0, "Por metro. Sale de la máquina o de otra cinta", 1],
	"crane": ["Grúa", "building-construction", 4500.0, 2.6, "Arranca chicle a 9 m y lo echa a la cinta", 6],
	"ball": ["Amasadora", "crystal-ball", 8000.0, 2.6, "Sobre una cinta. Hace bolas: +30 %", 6],
	"flav": ["Saborizador", "lollipop", 70000.0, 2.6, "Sobre una cinta. Da sabor: +35 %", 6],
	"pack": ["Empaquetadora", "package", 450000.0, 2.6, "Sobre una cinta. Mete en cajas: +60 %", 6],
	"gun": ["Torreta", "droplet", 9000.0, 2.4, "Moja a los chicles malos", 6],
	"flam": ["Flamenco", "flamingo", 800.0, 3.0, "No hace nada. Bueno, un 1 % más de todo", 1],
}
const ORDER := ["belt", "crane", "ball", "flav", "pack", "gun", "flam"]
const BIT := {"ball": 1, "flav": 2, "pack": 4}
var field: Field
var player: Player
var city: City
var story: Story
var foes: Enemies
var zone := -1
var items := []          # {s: id de cinta, d, val, n, m: procesos hechos, c, r, x, in}
var nodes := {}          # id de pieza -> nodo y datos vivos
var units := []          # máquinas que se rompen
var cranes := []
var guns := []
var cart: Node3D
var cart_s := 0          # 0 espera, 1 va a por ti, 2 vuelve
var cart_n := 0
var cart_v := 0.0
var root: Node3D
var extra: Node3D
var mms: Array[MultiMesh] = []
var smat: ShaderMaterial
var sig := ""
var acc_v := 0.0
var acc_t := 0.0
var mech: Node3D
var jet: MeshInstance3D
var _cache := {}
const CAP := 260

func _ready() -> void:
	smat = ShaderMaterial.new(); smat.shader = load("res://belt.gdshader")
	for i in 4:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true
		mm.mesh = [M.blob(12, 6), M.sph(.17, 14), M.sph(.19, 14), M.rbox(Vector3(.42, .30, .34), .035)][i]; mm.instance_count = CAP; mm.visible_instance_count = 0; mms.append(mm)
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.custom_aabb = AABB(Vector3(-60, -5, -300), Vector3(120, 60, 340))
		if i < 3: mi.material_override = field.gmat if i == 0 else _cmat(.22)
		else: mi.material_override = _cmat(.6)
		add_child(mi)
func _cmat(r: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.vertex_color_is_srgb = true; m.roughness = r; return m

# ---------- piezas: G.placed guarda las colocadas {id, t, lv, paid, ...}; G.store las que tienes sin poner ----------
func has(k: String) -> bool: return G.placed.any(func(p): return p.t == k)
func built(k: String) -> int: return G.placed.filter(func(p): return p.t == k).size() + G.store.filter(func(p): return p.t == k).size()
func piece(id: int) -> Dictionary:
	for p in G.placed: if int(p.id) == id: return p
	return {}
func working() -> bool: return zone >= 0 and has("belt") and not _bad("motor")
func _unit(id: String) -> Dictionary:
	for u in units: if u.id == id: return u
	return {}
func _bad(id: String) -> bool: var u := _unit(id); return not u.is_empty() and u.bad
func _boost(id: String) -> float: var u := _unit(id); return 1.5 if not u.is_empty() and u.boost > 0 else 1.0
func speed() -> float: return 4.5 * (1.0 + .22 * G.ups.motor) * _boost("motor")
func mult(p: Dictionary) -> float: return {"ball": 1.30, "flav": 1.35, "pack": 1.60}[p.t] + .06 * (int(p.lv) - 1)
func thru(p: Dictionary) -> float: return 12.0 * pow(1.75, int(p.lv) - 1) # pegotes por segundo
func price(k: String, len_ := 1.0) -> float: return ceil(KIND[k][2] * len_ * pow(KIND[k][3], 0 if k == "belt" else built(k)))
func up_price(p: Dictionary) -> float: return ceil(KIND[p.t][2] * .7 * pow(2.7, int(p.lv) - 1)) if int(p.lv) < KIND[p.t][5] else INF
func sell_price(p: Dictionary) -> float: return floor(float(p.paid) * .75)
func stored(k: String) -> int: return G.store.filter(func(p): return p.t == k).size()

func V(a: Array) -> Vector3: return Vector3(a[0], H, a[1])
func seg_len(p: Dictionary) -> float: return V(p.a).distance_to(V(p.b))
func at(p: Dictionary, d: float) -> Vector3: return V(p.a).lerp(V(p.b), clampf(d / maxf(.01, seg_len(p)), 0, 1))
func near_belt(q: Vector3) -> Array: # [distancia en planta, metro, id de cinta]
	var bd := INF; var bs := 0.0; var bi := -1
	for p in G.placed:
		if p.t != "belt": continue
		var a := Vector2(p.a[0], p.a[1]); var c := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), a, Vector2(p.b[0], p.b[1])); var d := c.distance_to(Vector2(q.x, q.z))
		if d < bd: bd = d; bs = c.distance_to(a); bi = int(p.id)
	return [bd, bs, bi]
func belt_pos(nb: Array) -> Vector3: return at(piece(nb[2]), nb[1])
func _new(t: String, paid: float) -> Dictionary: G.next_id += 1; return {"id": G.next_id, "t": t, "lv": 1, "paid": paid}
func _take(t: String, len_ := 1.0) -> Dictionary: # del almacén o pagando; {} si no llega
	for p in G.store: if p.t == t and t != "belt": G.store.erase(p); return p
	var c := price(t, len_)
	if t == "belt" and G.belt_m > 0: c = price(t, maxf(0, len_ - G.belt_m))
	if G.money < c: return {}
	if t == "belt": G.belt_m = maxf(0, G.belt_m - len_)
	G.money -= c; return _new(t, c if t != "belt" else price(t, len_))
## ¿Se puede poner aquí? Devuelve los datos de la pieza o {"err": motivo}
func plan(t: String, g: Vector3, from = null) -> Dictionary:
	var r: Rect2 = Data.ZONES[G.zone][1]; var m: Vector3 = Data.ZONES[G.zone][5]
	if not r.grow(.5).has_point(Vector2(g.x, g.z)): return {"err": "Fuera de la zona"}
	match t:
		"belt":
			var nb := near_belt(g); var dm := Vector2(g.x - m.x, g.z - m.z).length()
			if from == null: # primer clic: enganchar
				if dm < 3.2: return {"hook": m, "to": -1, "td": 0.0}
				if nb[0] < 1.8: return {"hook": belt_pos(nb), "to": nb[2], "td": nb[1]}
				return {"err": "Empieza en la Rechicladora o en otra cinta"}
			var h: Vector3 = from.hook; var v := g - h; v.y = 0
			if absf(v.x) > absf(v.z): v.z = 0
			else: v.x = 0
			v = v.snapped(Vector3(.5, .5, .5)); var e := h + v; e.x = clampf(e.x, r.position.x + .8, r.end.x - .8); e.z = clampf(e.z, r.position.y + .8, r.end.y - .8)
			if Vector2(e.x - h.x, e.z - h.z).length() < 3: return {"err": "Aléjate un poco más"}
			var hh := h + (e - h).normalized() * .35 * (1.0 if from.to == -1 else 0.0)
			return {"a": [e.x, e.z], "b": [hh.x, hh.z], "to": from.to, "td": from.td, "len": Vector2(e.x - hh.x, e.z - hh.z).length()}
		"ball", "flav", "pack":
			var nb := near_belt(g)
			if nb[0] > 2.2: return {"err": "Tiene que ir encima de una cinta"}
			var s := piece(nb[2]); var L := seg_len(s); if L < 4: return {"err": "Esa cinta es muy corta"}
			var d := clampf(snappedf(nb[1], .5), 1.4, L - (2.2 if int(s.to) == -1 else 1.4))
			for p in G.placed: if BIT.has(p.t) and int(p.on) == nb[2] and absf(float(p.d) - d) < 2.7: return {"err": "Muy pegada a otra máquina"}
			return {"on": nb[2], "d": d}
		_:
			for p in G.placed: if p.has("p") and Vector2(p.p[0] - g.x, p.p[1] - g.z).length() < (2.0 if t != "flam" else 1.0): return {"err": "Aquí ya hay algo"}
			if Vector2(g.x - m.x, g.z - m.z).length() < 2.4: return {"err": "Muy pegado a la Rechicladora"}
			var nb := near_belt(g)
			if t == "crane" and nb[0] > 8.4: return {"err": "La grúa no llega a ninguna cinta"}
			if t == "crane" and nb[0] < 1.6: return {"err": "Un poco más lejos de la cinta"}
			return {"p": [snappedf(g.x, .25), snappedf(g.z, .25)]}
func place(t: String, pl: Dictionary) -> String: # "" si va bien
	if pl.has("err"): return pl.err
	var p := _take(t, pl.get("len", 1.0))
	if p.is_empty(): return "Te faltan " + G.eur(price(t, maxf(0.0, pl.get("len", 1.0) - (G.belt_m if t == "belt" else 0.0))) - G.money)
	for k in ["a", "b", "to", "td", "on", "d", "p"]: if pl.has(k): p[k] = pl[k]
	G.placed.append(p); _make(p); Sfx.play("buy", -5.0, .8); if t == "belt": G.tell("belt")
	if t == "pack": G.tell("pack")
	return ""
func remove(p: Dictionary, sell: bool) -> String:
	if p.t == "belt":
		for q in G.placed: if (q.t == "belt" and int(q.to) == int(p.id)): return "Quita antes la cinta que cuelga de esta"
		for q in G.placed.duplicate(): if BIT.has(q.t) and int(q.on) == int(p.id): remove(q, false)
		for it in items.duplicate(): if it.s == int(p.id): acc_v += it.val; items.erase(it)
	G.placed.erase(p); _unmake(int(p.id))
	if sell: G.money += sell_price(p)
	elif p.t == "belt": G.belt_m += seg_len(p)
	else: G.store.append(p)
	return ""
func upgrade(p: Dictionary) -> String:
	var c := up_price(p); if c == INF: return "Ya está al máximo"
	if G.money < c: return "Te faltan " + G.eur(c - G.money)
	G.money -= c; p.paid = float(p.paid) + c; p.lv = int(p.lv) + 1; _unmake(int(p.id)); _make(p); Sfx.play("buy", -5.0); return ""
func pick(g: Vector3) -> Dictionary: # la pieza que estás mirando
	var best := {}; var bd := 1.7
	for p in G.placed:
		var q: Vector3 = Vector3.INF
		if p.has("p"): q = Vector3(p.p[0], 0, p.p[1])
		elif p.has("on"): q = at(piece(int(p.on)), float(p.d)) * Vector3(1, 0, 1)
		if q != Vector3.INF and Vector2(q.x - g.x, q.z - g.z).length() < bd: bd = Vector2(q.x - g.x, q.z - g.z).length(); best = p
	if best.is_empty():
		var nb := near_belt(g); if nb[0] < 1.3: best = piece(nb[2])
	return best
## Coloca solo lo que tengas (y las cintas que hagan falta) con un trazado que funciona
func auto_build() -> String:
	var r: Rect2 = Data.ZONES[G.zone][1]; var m: Vector3 = Data.ZONES[G.zone][5]; var xa := -m.x; var z0 := r.end.y - 3.0; var z1 := r.position.y + 2.5
	if not has("belt"):
		var pts := [m, Vector3(m.x, 0, z1), Vector3(xa, 0, z1), Vector3(xa, 0, z0)]; var hook := {"hook": m, "to": -1, "td": 0.0}
		for i in 3:
			var pl := plan("belt", pts[i + 1], hook); var e := place("belt", pl); if e != "": return e if i == 0 else "Montada hasta donde llega el dinero"
			hook = {"hook": V(pl.a), "to": G.next_id, "td": 0.0}
	var main := {}
	for p in G.placed: if p.t == "belt" and int(p.to) == -1 and (main.is_empty() or seg_len(p) > seg_len(main)): main = p
	for p in G.store.duplicate():
		if BIT.has(p.t):
			var off: float = {"ball": 11.5, "flav": 8.0, "pack": 4.4}[p.t]
			for k in 6: var pl := plan(p.t, at(main, seg_len(main) - off - k * 3.0)); if not pl.has("err") and off + k * 3 < seg_len(main) - 1: _put(p, pl); break
		elif p.t == "crane":
			for q in 40: var b: Dictionary = G.placed.filter(func(x): return x.t == "belt").pick_random(); var c := at(b, randf() * seg_len(b)) + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)); var pl := plan("crane", c); if not pl.has("err") and G.placed.all(func(x): return x.t != "crane" or Vector2(x.p[0] - c.x, x.p[1] - c.z).length() > 8.0 - q * .15): _put(p, pl); break
		else:
			for q in 30: var pl := plan(p.t, m + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6))); if not pl.has("err") and near_belt(Vector3(pl.p[0], 0, pl.p[1]))[0] > 1.2: _put(p, pl); break
	return ""
func _put(p: Dictionary, pl: Dictionary) -> void:
	G.store.erase(p)
	for k in ["on", "d", "p"]: if pl.has(k): p[k] = pl[k]
	G.placed.append(p); _make(p)
func reload() -> void: # el otro ha construido algo
	if zone == G.zone:
		var ids := {}
		for p in G.placed: ids[int(p.id)] = p
		for id in nodes.keys(): if not ids.has(id) or JSON.stringify(ids[id]) != sigs.get(id, ""): _unmake(id)
		for id in ids: if not nodes.has(id): _make(ids[id])
	else: _rebuild()
var sigs := {}
func remote_bad(l: Array) -> void:
	for u in units:
		var b: bool = u.id in l
		if b and not u.bad and u.get("grace", 0) < Time.get_ticks_msec(): u.bad = true; u.fix = 0.0; broke.emit(u.name)
		elif u.bad and not b: u.bad = false; u.fix = 0.0; u.boost = 60.0; fixed.emit(u.name)
func remote_fix(id: String) -> void:
	for u in units: if u.id == id and u.bad: u.bad = false; u.fix = 0.0; u.left = _life(); u.boost = 60.0; fixed.emit(u.name)
func pack_up() -> void: # al cambiar de zona se recoge todo en el almacén
	if G.guest: items.clear(); G.placed = []; return # lo recoge el anfitrión y llega solo
	for it in items: acc_v += it.val
	items.clear()
	for p in G.placed: if p.t == "belt": G.belt_m += seg_len(p)
	for p in G.placed: if p.t != "belt": G.store.append(p)
	G.placed.clear()

func drop(from: Vector3, n: int, val: float, nb = null) -> void: # echa pegotes a la cinta
	if nb == null: nb = near_belt(from)
	if nb[2] < 0: return
	var p := piece(nb[2]); var k := clampi(n, 1, 7); val *= 1.0 + .01 * built("flam")
	if items.size() + k > CAP: k = 1
	if items.size() >= CAP: items[-1].val += val; items[-1].n += n; return
	for i in k: items.append({"s": nb[2], "d": minf(nb[1], seg_len(p) - .5) - i * .42 - randf() * .15, "val": val / k, "n": float(n) / k, "m": 0, "c": Data.GUM[randi() % 8], "r": randf() * TAU, "x": randf_range(-.22, .22), "in": .0})
	for i in mini(k, 4): field.launch(from, self, to_local(belt_pos(nb)) + Vector3.UP * .1, Data.GUM[randi() % 8], Vector3.INF, .45)
func _rebuild() -> void:
	if root: root.queue_free()
	units = []; cranes = []; guns = []; nodes = {}; cart = null; mech = null; extra = null; root = Node3D.new(); add_child(root)
	if zone >= 0 and zone != G.zone: pack_up()
	zone = G.zone
	for p in G.placed: _make(p)
	_extras()
func _extras() -> void: # carrito, mecánico y motor
	if extra: extra.queue_free()
	extra = Node3D.new(); root.add_child(extra); cart = null; mech = null; var m: Vector3 = Data.ZONES[zone][5]
	units = units.filter(func(u): return u.id != "motor")
	if not has("belt"): return
	_add_unit("motor", "Motor de la cinta", m + Vector3(-2.3 * signf(m.x), 0, -1.6), extra)
	if G.ups.cart > 0: _cart(m + Vector3(3, 0, 3))
	if G.ups.mech > 0: mech = Chars.bot(Color("ea4335")); mech.position = m + Vector3(-2.5, 0, 2.5); extra.add_child(mech); M.add(mech, M.rbox(Vector3(.10, .10, .55), .03), M.mat(Color("cfd7e0"), .2, .85), Vector3(.42, .55, -.2), Vector3(-35, 0, 0))
func _unmake(id: int) -> void:
	if nodes.has(id): nodes[id].queue_free(); nodes.erase(id)
	units = units.filter(func(u): return u.id != str(id)); cranes = cranes.filter(func(c): return c.id != id); guns = guns.filter(func(c): return c.id != id)
	if not has("belt"): _extras()
func _make(p: Dictionary) -> void:
	var n := Node3D.new(); root.add_child(n); var id := int(p.id); nodes[id] = n; sigs[id] = JSON.stringify(p)
	match p.t:
		"belt":
			_belt(n, V(p.a), V(p.b), int(p.to) == -1)
			if _unit("motor").is_empty() and extra: _extras()
		"crane": var g := Vector3(p.p[0], 0, p.p[1]); _crane(n, id, g, int(p.lv)); _add_unit(str(id), "Grúa", g + Vector3(.9, 0, .9), n)
		"gun": _gun(n, id, Vector3(p.p[0], 0, p.p[1]), int(p.lv))
		"flam": _flam(n, Vector3(p.p[0], 0, p.p[1]))
		_:
			var s := piece(int(p.on)); var q := at(s, float(p.d)); var al := absf(p_dir(s).x) > .5; _proc(n, p.t, q, al, int(p.lv)); _add_unit(str(id), KIND[p.t][0], q * Vector3(1, 0, 1) + (Vector3(0, 0, 1.75) if al else Vector3(1.75, 0, 0)), n)
func p_dir(s: Dictionary) -> Vector3: return (V(s.b) - V(s.a)).normalized()
func _belt(n: Node3D, a: Vector3, b: Vector3, main: bool) -> void:
	var org := M.mat(Color("ff8a1f"), .35); var cr := M.mat(Color("fff3e0"), .4); var gy := M.mat(Color("8b8f9e"), .35, .6)
	var dir := (b - a).normalized(); var a2 := a - dir * .5; var l := a2.distance_to(b); var c := (a2 + b) * .5; var al := absf(dir.x) > .5
	var q := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(.92, l); q.mesh = pm; var sm: ShaderMaterial = smat.duplicate(); sm.set_shader_parameter("len", l); q.material_override = sm; q.position = c + Vector3(0, .02, 0); q.rotation.y = atan2(dir.x, dir.z); q.add_to_group("cinta"); n.add_child(q)
	M.add(n, M.rbox(Vector3(l if al else .96, .10, .96 if al else l), .03), M.mat(Color("2c2140"), .5), c - Vector3(0, .06, 0))
	var cb := _col(n, c - Vector3(0, .10, 0), Vector3(l if al else 1.16, .24, 1.16 if al else l)); cb.set_meta("dir", dir); cb.add_to_group("cinta_col")
	var lp := a2 + dir * .8 + (Vector3(0, 0, .72) if al else Vector3(.72, 0, 0)); lp.y = 0; _ladder(n, lp, H + .25, 0.0 if al else 90.0)
	var lr := l - (.0 if main else .55); var cs := c - dir * (.0 if main else .275)
	for s in [-1, 1]:
		var o := Vector3(0, .06, .54 * s) if al else Vector3(.54 * s, .06, 0); M.add(n, M.rbox(Vector3(lr if al else .10, .24, .10 if al else lr), .04), org, cs + o); M.add(n, M.rbox(Vector3(lr if al else .06, .05, .06 if al else lr), .02), cr, cs + o + Vector3(0, .15, 0))
	var m: Vector3 = Data.ZONES[zone][5]; var np := int(l / 5.0) + 1
	for k in np:
		var p := a2.lerp(b, (k + .5) / np); if Vector2(p.x - m.x, p.z - m.z).length() < 2.4: continue
		M.add(n, M.cyl(.09, .07, H - .1, 12), gy, Vector3(p.x, H * .5 - .05, p.z)); M.add(n, M.cyl(.24, .20, .10, 16), org, Vector3(p.x, .05, p.z)); M.add(n, M.rbox(Vector3(.16 if al else 1.2, .10, 1.2 if al else .16), .04), gy, Vector3(p.x, H - .16, p.z))
		for s in [-1, 1]: M.add(n, M.cyl(.03, .03, .62, 8), gy, Vector3(p.x, H - .42, p.z) + (Vector3(0, 0, .26 * s) if al else Vector3(.26 * s, 0, 0)), Vector3(45 * s, 0, 0) if al else Vector3(0, 0, -45 * s))
func _col(n: Node3D, p: Vector3, s: Vector3) -> StaticBody3D: # sólido: te puedes subir
	var b := StaticBody3D.new(); var c := CollisionShape3D.new(); var x := BoxShape3D.new(); x.size = s; c.shape = x; b.add_child(c); n.add_child(b); b.position = p; return b
func _ladder(n: Node3D, p: Vector3, h: float, ry := 0.0) -> void:
	var l := Node3D.new(); n.add_child(l); l.position = p; l.rotation_degrees.y = ry; var g := M.mat(Color("cfd7e0"), .25, .8)
	for s in [-1, 1]: M.add(l, M.cyl(.025, .025, h, 8), g, Vector3(.2 * s, h * .5, 0))
	for i in int(h / .3): M.add(l, M.cyl(.018, .018, .4, 6), g, Vector3(0, .2 + i * .3, 0), Vector3(0, 0, 90))
	l.add_to_group("escalera"); l.set_meta("h", h)
func _stars(n: Node3D, p: Vector3, lv: int) -> void: # galones de nivel
	for i in lv - 1: M.add(n, M.rbox(Vector3(.15, .15, .05), .03), M.mat(Color("ffd23f"), .25, .6), p + Vector3((i - (lv - 2) * .5) * .22, 0, 0), Vector3(0, 0, 45))
func _flam(n: Node3D, p: Vector3) -> void:
	n.position = p; var pk := M.mat(Color("ff7fb4"), .45); M.add(n, M.cyl(.02, .02, .9, 8), M.mat(Color("ff9d5c")), Vector3(0, .45, 0)); M.add(n, M.cap(.17, .55), pk, Vector3(0, 1.02, .05), Vector3(75, 0, 0)); M.add(n, M.tube([Vector3(0, 1.08, -.18), Vector3(0, 1.30, -.34), Vector3(0, 1.55, -.24), Vector3(0, 1.66, -.34)], .045), pk); M.add(n, M.sph(.085), pk, Vector3(0, 1.67, -.36)); M.add(n, M.cyl(.0, .04, .16, 8), M.mat(Color("2a1630")), Vector3(0, 1.61, -.47), Vector3(-120, 0, 0)); M.add(n, M.cyl(.3, .34, .06, 20), M.mat(Color("5cb8ff"), .2), Vector3(0, .03, 0))
	for s in [-1, 1]: M.add(n, M.sph(.018, 8), M.mat(Color("2a1630")), Vector3(.07 * s, 1.70, -.40))
func _add_unit(id: String, nm: String, p: Vector3, par: Node3D) -> void:
	var n := Node3D.new(); par.add_child(n); n.global_position = p
	M.add(n, M.cyl(.05, .05, .9, 10), M.mat(Color("8b8f9e"), .35, .6), Vector3(0, .45, 0)); M.add(n, M.rbox(Vector3(.46, .56, .24), .06), M.mat(Color("ffd23f"), .4), Vector3(0, 1.05, 0)); M.add(n, M.rbox(Vector3(.34, .22, .03), .01), M.mat(Color("2c2140"), .3), Vector3(0, 1.14, -.125))
	for s in 3: M.add(n, M.cyl(.026, .026, .03, 12), M.mat([Color("ea4335"), Color("3fd6ae"), Color("5ab4ff")][s], .4), Vector3(-.10 + s * .10, .92, -.13), Vector3(90, 0, 0))
	var lamp := M.add(n, M.sph(.09, 16), M.mat(Color("4fe08a"), .3, 0, 1.6), Vector3(0, 1.42, 0))
	var l := Label3D.new(); l.font = load("res://fonts/lilita.woff2"); l.font_size = 54; l.outline_size = 18; l.outline_modulate = Color("3b1736"); l.pixel_size = .0014; l.fixed_size = true; l.no_depth_test = true; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = 2.0; l.modulate = Color("ff5a4f"); l.visible = false; n.add_child(l)
	var sm := CPUParticles3D.new(); sm.mesh = M.sph(.16, 8); sm.material_override = M.mat(Color(.25, .22, .28, .5), .9); sm.amount = 16; sm.lifetime = 1.5; sm.direction = Vector3.UP; sm.spread = 14; sm.initial_velocity_min = 1; sm.initial_velocity_max = 1.8; sm.gravity = Vector3(0, .6, 0); sm.scale_amount_min = .5; sm.scale_amount_max = 1.6; sm.position.y = 1.3; sm.emitting = false; n.add_child(sm)
	units.append({"id": id, "name": nm, "p": p, "lamp": lamp, "lab": l, "sm": sm, "left": _life(), "bad": false, "fix": 0.0, "boost": 0.0})
func _life() -> float: return randf_range(150, 330) * (1.0 + .25 * G.ups.care)
func _proc(n: Node3D, k: String, p: Vector3, al: bool, lv: int) -> void:
	n.position = p; n.rotation.y = PI / 2 if al else 0.0; n.set_meta("k", k); _col(n, Vector3(0, 1.0, 0), Vector3(1.86, .4, 2.2)); _col(n, Vector3(-.82, .35, 0), Vector3(.28, 1.1, 2.2)); _col(n, Vector3(.82, .35, 0), Vector3(.28, 1.1, 2.2)); _ladder(n, Vector3(1.02, -H, -.8), H + 1.3, 90.0); _stars(n, Vector3(0, 1.22, 1.14), lv); var dk := M.mat(Color("2c2140"), .45); var cr := M.mat(Color("fff3e0"), .4); var col := M.mat({"ball": Color("ff5fa2"), "flav": Color("17b3a3"), "pack": Color("ffd23f")}[k], .35)
	for s in [-1, 1]:
		for z in [-1, 1]: M.add(n, M.cyl(.08, .08, H + .1, 10), M.mat(Color("8b8f9e"), .35, .6), Vector3(.86 * s, -H * .5, .85 * z))
		M.add(n, M.rbox(Vector3(.26, 1.35, 2.2), .10), col, Vector3(.80 * s, .45, 0)); M.add(n, M.rbox(Vector3(.05, .30, 1.7), .02), cr, Vector3(.94 * s, .35, 0))
	M.add(n, M.rbox(Vector3(1.86, .42, 2.2), .14), col, Vector3(0, 1.20, 0)); M.add(n, M.rbox(Vector3(1.9, .10, 2.26), .04), cr, Vector3(0, 1.02, 0))
	for z in [-1, 1]:
		for q in 5: M.add(n, M.rbox(Vector3(.24, .42, .03), .01), M.mat(Color("2c2140"), .8), Vector3(-.52 + q * .26, .72, 1.08 * z))
	var l := Label3D.new(); l.text = {"ball": "AMASADORA", "flav": "SABORIZADOR", "pack": "EMPAQUETADORA"}[k]; l.font = load("res://fonts/lilita.woff2"); l.font_size = 70; l.outline_size = 24; l.outline_modulate = Color("3b1736"); l.pixel_size = .0045; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.position.y = 2.75; n.add_child(l)
	var g := Node3D.new(); g.name = "mv"; n.add_child(g)
	match k:
		"ball":
			for s in [-1, 1]: var c := M.add(g, M.cyl(.36, .36, 1.5, 24), M.mat(Color("fff3e0"), .3), Vector3(0, 1.75, .42 * s), Vector3(0, 0, 90)); for q in 6: M.add(c, M.rbox(Vector3(.05, 1.45, .05), .02), col, Vector3(cos(q * TAU / 6) * .36, 0, sin(q * TAU / 6) * .36))
		"flav":
			for q in 3: M.add(n, M.cap(.24, .95), M.mat([Color(1, .37, .63, .6), Color(1, .82, .25, .6), Color(.25, .84, .68, .6)][q], .1), Vector3(-.55 + q * .55, 1.95, 0)); M.add(n, M.cyl(.20, .20, .5, 18), M.mat([Color("ff5fa2"), Color("ffd23f"), Color("3fd6ae")][q], .3, 0, .4), Vector3(-.55 + q * .55, 1.78, 0)); M.add(n, M.tor(.20, .27), cr, Vector3(-.55 + q * .55, 1.5, 0))
			M.add(n, M.tube([Vector3(-.55, 2.42, 0), Vector3(-.2, 2.7, .1), Vector3(.2, 2.7, -.1), Vector3(.55, 2.42, 0)], .05), dk)
		"pack":
			M.add(g, M.rbox(Vector3(.9, .20, .9), .06), dk, Vector3(0, 1.62, 0)); M.add(g, M.cyl(.10, .10, .8, 14), M.mat(Color("cfd7e0"), .2, .85), Vector3(0, 2.05, 0))
			for q in 5: M.add(n, M.rbox(Vector3(.52, .38, .42), .035), M.mat(Color("d9a566") if q % 2 else Color("ff86bd"), .7), Vector3([1.6, 1.6, 1.6, 1.62, 1.6][q] * -1.0, -H + .2 + [0, 0, .39, .39, .78][q], [-.3, .22, -.3, .22, -.05][q]))
func _crane(n: Node3D, id: int, p: Vector3, lv: int) -> void:
	var i := id; n.position = p; _stars(n, Vector3(0, .55, -.34), lv); var ye := M.mat(Color("ffd23f"), .35); var dk := M.mat(Color("2c2140"), .45); var gy := M.mat(Color("cfd7e0"), .25, .85)
	M.add(n, M.rbox(Vector3(1.3, .3, 1.3), .08), dk, Vector3(0, .15, 0))
	for a in 4: var q := Vector3(.26, 0, .26).rotated(Vector3.UP, a * PI / 2); M.add(n, M.rbox(Vector3(.10, 5.4, .10), .03), ye, q + Vector3(0, 2.9, 0))
	for k in 9:
		for a in 4: M.add(n, M.rbox(Vector3(.62, .05, .05), .015, 2), ye, Vector3(0, .6 + k * .6, .26).rotated(Vector3.UP, a * PI / 2), Vector3(0, a * 90, 38 if k % 2 else -38))
	var arm := Node3D.new(); arm.position.y = 5.7; n.add_child(arm); M.add(arm, M.cyl(.42, .42, .25, 20), dk); M.add(arm, M.rbox(Vector3(.8, .8, .9), .14), M.mat(Color("ff8a1f"), .35), Vector3(0, .5, .15)); M.add(arm, M.rbox(Vector3(.66, .42, .06), .03), M.mat(Color(.6, .9, 1, .6), .1), Vector3(0, .58, -.33))
	for x in [-1, 1]: M.add(arm, M.rbox(Vector3(.08, .08, 9.4), .02), ye, Vector3(.2 * x, .95, -4.2))
	M.add(arm, M.rbox(Vector3(.08, .08, 9.2), .02), ye, Vector3(0, 1.35, -4.0)); for k in 13: M.add(arm, M.rbox(Vector3(.04, .52, .04), .01, 2), ye, Vector3(0, 1.15, -.4 - k * .68), Vector3(32 if k % 2 else -32, 0, 0))
	M.add(arm, M.rbox(Vector3(.9, .7, .6), .08), M.mat(Color("8b8f9e"), .8), Vector3(0, .85, 1.35)); M.add(arm, M.rbox(Vector3(.3, .2, 1.4), .05), ye, Vector3(0, .95, .8))
	_ladder(n, Vector3(0, 0, .62), 6.9); var ab := AnimatableBody3D.new(); ab.sync_to_physics = false; arm.add_child(ab)
	for q in [[Vector3(0, .5, .15), Vector3(.8, .82, .9)], [Vector3(0, .93, -4.2), Vector3(.62, .14, 9.4)], [Vector3(0, .93, 1.0), Vector3(.9, .16, 1.4)]]:
		var cq := CollisionShape3D.new(); var xq := BoxShape3D.new(); xq.size = q[1]; cq.shape = xq; cq.position = q[0]; ab.add_child(cq)
	var tr := Node3D.new(); tr.position = Vector3(0, .85, -3); arm.add_child(tr); M.add(tr, M.rbox(Vector3(.55, .16, .4), .04), dk)
	var cb := M.add(tr, M.cyl(.02, .02, 1, 6), dk); var cl := Node3D.new(); tr.add_child(cl); M.add(cl, M.sph(.20, 16), M.mat(Color("ff8a1f"), .35))
	var fs := []
	for a in 4:
		var f := Node3D.new(); f.rotation.y = a * PI / 2; cl.add_child(f); var h := Node3D.new(); h.position = Vector3(0, -.10, -.14); f.add_child(h); M.add(h, M.rbox(Vector3(.14, .10, .42), .03), gy, Vector3(0, -.10, -.18), Vector3(-30, 0, 0)); M.add(h, M.rbox(Vector3(.12, .42, .08), .03), gy, Vector3(0, -.42, -.32), Vector3(20, 0, 0)); fs.append(h)
	var load_ := Node3D.new(); cl.add_child(load_); load_.position.y = -.42; load_.visible = false
	for q in 5: M.add(load_, M.sph(.20, 12), M.mat(Data.GUM[(q * 3 + i) % 8], .3), Vector3(sin(q * 2.4) * .17, cos(q * 1.7) * .1, cos(q * 2.4) * .17))
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(.62, 5.6, .62); cs.shape = bx; cs.position.y = 2.8; sb.add_child(cs); n.add_child(sb)
	cranes.append({"id": id, "lv": lv, "n": n, "p": p, "arm": arm, "tr": tr, "cb": cb, "cl": cl, "fs": fs, "load": load_, "st": 0, "tg": Vector3.INF, "y": -1.2, "r": 3.0, "n_": 0, "v": 0.0, "w": randf() * 2, "i": i, "acc": 0.0})
func _cart(p: Vector3) -> void:
	cart = Node3D.new(); cart.position = p; extra.add_child(cart); cart_s = 0; var dk := M.mat(Color("2c2140"), .45); var re := M.mat(Color("ea4335"), .35)
	M.add(cart, M.rbox(Vector3(.95, .14, 1.4), .05), dk, Vector3(0, .32, 0)); M.add(cart, M.rbox(Vector3(.08, .55, 1.4), .03), re, Vector3(-.46, .62, 0), Vector3(0, 0, 9)); M.add(cart, M.rbox(Vector3(.08, .55, 1.4), .03), re, Vector3(.46, .62, 0), Vector3(0, 0, -9)); M.add(cart, M.rbox(Vector3(1.0, .55, .08), .03), re, Vector3(0, .62, -.68), Vector3(-8, 0, 0)); M.add(cart, M.rbox(Vector3(1.0, .55, .08), .03), re, Vector3(0, .62, .68), Vector3(8, 0, 0))
	for x in [-1, 1]:
		for z in [-1, 1]: M.add(cart, M.cyl(.20, .20, .10, 20), dk, Vector3(.50 * x, .20, .45 * z), Vector3(0, 0, 90)); M.add(cart, M.cyl(.10, .10, .12, 14), M.mat(Color("ffd23f"), .4), Vector3(.50 * x, .20, .45 * z), Vector3(0, 0, 90))
		M.add(cart, M.sph(.09, 14), M.mat(Color("fff6cf"), .3, 0, 1.4), Vector3(.28 * x, .56, -.76))
	var l := Node3D.new(); l.name = "l"; cart.add_child(l); l.visible = false; for q in 12: M.add(l, M.sph(.19, 12), M.mat(Data.GUM[(q * 3) % 8], .3), Vector3(sin(q * 2.4) * .26, .72 + (q % 3) * .09, cos(q * 1.9) * .46))
	M.add(cart, M.cyl(.012, .012, .7, 6), dk, Vector3(.4, 1.1, .6)); M.add(cart, M.rbox(Vector3(.26, .16, .01), .003, 2), M.mat(Color("ffd23f"), .6), Vector3(.27, 1.38, .6))

# ---------- cada fotograma ----------
func _process(d: float) -> void:
	var s := "%d %d %d" % [G.zone, mini(1, G.ups.cart), mini(1, G.ups.mech)]
	if zone != G.zone: sig = s; _rebuild()
	elif s != sig: sig = s; _extras()
	_guns(d)
	acc_t -= d
	if acc_v > 0 and acc_t <= 0:
		acc_t = .6; var v := acc_v * G.price(); acc_v = 0; if not G.guest: G.money += v
		sold.emit(v, Data.ZONES[zone][5])
	if not has("belt"): return
	if mech: _mech_go(d)
	var sp := 0.0 if _bad("motor") else speed()
	for q in get_tree().get_nodes_in_group("cinta_col"): q.constant_linear_velocity = q.get_meta("dir") * sp
	for q in get_tree().get_nodes_in_group("cinta"): q.material_override.set_shader_parameter("speed", sp)
	_items(d, sp); _units(d)
	for c in cranes: _crane_go(c, d)
	if cart: _cart_go(d)
	var t := Time.get_ticks_msec() * .001
	for id in nodes:
		var n: Node3D = nodes[id]
		if n.has_meta("k") and not _bad(str(id)):
			var g: Node3D = n.get_node("mv"); if n.get_meta("k") == "ball": for c in g.get_children(): c.rotation.x += d * 4.0
			elif n.get_meta("k") == "pack": g.position.y = -absf(sin(t * 4.0)) * .35
var flow := {}           # id -> pegotes por segundo que le entran (media)
func _items(d: float, sp: float) -> void:
	var cnt := [0, 0, 0, 0]; var segs := {}; var on := {}
	for p in G.placed:
		if p.t == "belt": segs[int(p.id)] = [p, seg_len(p), p_dir(p)]
		elif BIT.has(p.t):
			var o := int(p.on); if not on.has(o): on[o] = []
			on[o].append(p)
	for k in flow: flow[k] = lerpf(flow[k], 0.0, 1.0 - exp(-d * .25))
	for i in range(items.size() - 1, -1, -1):
		var it: Dictionary = items[i]; it["in"] += d
		if it["in"] < .4: continue
		if not segs.has(it.s): acc_v += it.val; items.remove_at(i); continue
		var sg: Array = segs[it.s]; var o: float = it.d; it.d += sp * d
		if on.has(it.s):
			for p in on[it.s]:
				var g := float(p.d); var bit: int = BIT[p.t]
				if o < g and it.d >= g and not (it.m & bit) and not _bad(str(int(p.id))):
					var id := int(p.id); flow[id] = flow.get(id, 0.0) + it.n * .25
					if flow[id] <= thru(p) * _boost(str(id)) * 1.1: it.val *= mult(p); it.m |= bit; if bit == 4: it.x = 0.0; it.r = 0.0
		if it.d >= sg[1]:
			if int(sg[0].to) == -1:
				var st := 3 if it.m & 4 else (2 if it.m & 2 else (1 if it.m & 1 else 0)); acc_v += it.val; if story: story.arrive(st, it.n)
				if randf() < .25: field.launch(V(sg[0].b), self, to_local(Data.ZONES[zone][5]) + Vector3(0, 2.4, 0), it.c, Vector3.INF, .25)
				items.remove_at(i); continue
			it.d = float(sg[0].td) + (it.d - sg[1]); it.s = int(sg[0].to); if not segs.has(it.s): continue
			sg = segs[it.s]
		var dir: Vector3 = sg[2]; var pos: Vector3 = V(sg[0].a) + dir * maxf(-.4, it.d); var side := dir.cross(Vector3.UP); var st := 3 if it.m & 4 else (2 if it.m & 2 else (1 if it.m & 1 else 0))
		var y: float = [.10, .19, .21, .18][st]; var bs := Basis(Vector3.UP, it.r + (atan2(dir.x, dir.z) if st == 3 else 0.0))
		if st == 0: bs = bs.scaled(Vector3.ONE * .20)
		elif st < 3: bs = Basis(side, -it.d * 4.0) * bs
		mms[st].set_instance_transform(cnt[st], Transform3D(bs, pos + side * it.x + Vector3(0, y, 0))); var c: Color = it.c
		mms[st].set_instance_color(cnt[st], c if st < 2 else (c.lightened(.25) if st == 2 else (Color("d9a566") if i % 3 else Color("ff86bd")))); cnt[st] += 1
	for k in 4: mms[k].visible_instance_count = cnt[k]
func jammed(p: Dictionary) -> bool: return flow.get(int(p.id), 0.0) > thru(p) * _boost(str(int(p.id)))
func _units(d: float) -> void:
	for u in units:
		u.boost = maxf(0, u.boost - d)
		if not u.bad:
			if player.active and not G.guest and not field.searching(zone): u.left -= d
			if u.left <= 0: u.bad = true; u.fix = 0.0; broke.emit(u.name)
		u.lamp.material_override = M.mat(Color("ff4f3f"), .3, 0, 2.4 if fmod(Time.get_ticks_msec() * .001, .7) < .35 else .3) if u.bad else M.mat(Color("7dffd9") if u.boost > 0 else Color("4fe08a"), .3, 0, 1.6)
		u.sm.emitting = u.bad; u.lab.visible = u.bad
		if u.bad: u.lab.text = "¡AVERÍA!\n%s%s" % [u.name, "" if u.fix <= 0 else "  %d %%" % int(u.fix * 100)]
## Lo llama el jugador mientras usa cualquier herramienta. true si está reparando.
func repair(p: Vector3, f: Vector3, d: float) -> bool:
	for u in units:
		if not u.bad: continue
		var v: Vector3 = u.p - p; v.y = 0
		if v.length() > 3.0 or (v.length() > 1.1 and v.normalized().dot(Vector3(f.x, 0, f.z).normalized()) < .45): continue
		u.fix += d / (2.4 / (1.0 + .2 * G.ups.care)); Sfx.play("scrape", -8.0, 1.7, 170)
		if u.fix >= 1.0: u.bad = false; u.fix = 0.0; u.left = _life(); u.boost = 60.0; fixed.emit(u.name); u["grace"] = Time.get_ticks_msec() + 1500; if G.guest: Net.push({"k": "fix", "id": u.id})
		return true
	return false
func broken() -> Array: return units.filter(func(u): return u.bad)

func _crane_go(c: Dictionary, d: float) -> void:
	if _bad(str(c.id)): return
	d *= _boost(str(c.id)) * (1.0 + .08 * (c.lv - 1)); var arm: Node3D = c.arm; var want_y: float = -1.2; var open := 0.0; var tgp: Vector3 = Vector3.INF
	match c.st:
		0: # busca
			c.w -= d
			if c.w <= 0:
				c.w = .5
				if not field.ready_z(zone) or G.left[zone] <= Field.LAST or not working(): return
				var b := Vector3.INF
				for q in 10:
					var a := randf() * TAU; var e: Vector3 = c.p + Vector3(cos(a), 0, sin(a)) * randf_range(2.2, 8.4); var t := field.nearest(zone, e, 6, true)
					if t != Vector3.INF and t.distance_to(c.p) < 8.8 and t.distance_to(c.p) > 1.8: b = t; break
				if b != Vector3.INF: c.tg = b; c.st = 1
		1, 2: tgp = c.tg; open = 1.0 if c.st == 1 else 0.0
		3: tgp = belt_pos(near_belt(c.p)) if has("belt") else c.p
	if tgp != Vector3.INF:
		var v: Vector3 = tgp - c.p; var ang := atan2(-v.x, -v.z); var df := wrapf(ang - arm.rotation.y, -PI, PI); arm.rotation.y += clampf(df, -d * 1.5, d * 1.5); var rr := Vector2(v.x, v.z).length(); c.r = move_toward(c.r, rr, d * 4.5)
		var ok := absf(df) < .05 and absf(c.r - rr) < .1
		if c.st == 1:
			if ok: want_y = -6.0
			if c.y < -5.85:
				var hp: float = Data.ZONES[zone][6]; c.acc += 55.0 * pow(1.32, G.ups.cpow) * pow(1.45, c.lv - 1); var n := int(c.acc / hp); c.acc -= n * hp; c.acc = minf(c.acc, hp)
				var r := field.scrape(c.tg, 1.3, n, c.cl, Vector3(0, -.4, 0), false, false, true); c.n_ = r[0]; c.v = r[1]; c.st = 2; c.w = .35; c.load.visible = r[0] > 0; Sfx.play("scrape", -16.0, .6, 200)
		elif c.st == 2:
			c.w -= d; want_y = -6.0 if c.w > 0 else -1.6
			if c.y > -1.8: c.st = 3 if c.n_ > 0 else 0; c.w = .4
		elif c.st == 3:
			want_y = -2.7 if ok else -1.6
			if ok and c.y < -2.6:
				if working(): drop(c.cl.global_position, c.n_, c.v, near_belt(c.p)); c.load.visible = false; c.n_ = 0; c.st = 0; c.w = .3
	c.y = move_toward(c.y, want_y, d * 5.0); c.tr.position.z = -c.r; c.cl.position.y = c.y; c.cb.position.y = c.y * .5; c.cb.scale.y = absf(c.y)
	for h in c.fs: h.rotation.x = lerpf(h.rotation.x, -.5 if open > 0 else .28, d * 9)
func _cart_go(d: float) -> void:
	var p := cart.position; var sp: float = 4.6 * (1.0 + .22 * (G.ups.cart - 1)); var tg := p
	match cart_s:
		0:
			if G.bag > G.cap() * .35 and working(): cart_s = 1
			else: var h: Vector3 = player.global_position; tg = h if Vector2(h.x - p.x, h.z - p.z).length() > 6 else p
		1:
			tg = player.global_position
			if Vector2(tg.x - p.x, tg.z - p.z).length() < 2.0:
				cart_n = G.bag; cart_v = G.bag_value; G.bag = 0; G.bag_value = 0.0; cart_s = 2 if cart_n > 0 else 0
				for i in mini(cart_n, 14): field.launch(player.global_position + Vector3.UP, cart, Vector3(0, .8, 0), Data.GUM[randi() % 8])
				Sfx.play("coin", -10.0, .8)
		2:
			var s: Array = near_belt(p); tg = belt_pos(s)
			if s[0] < .7:
				if working(): drop(p + Vector3.UP, cart_n, cart_v, s); Net.drop(p + Vector3.UP, cart_n, cart_v); cart_n = 0; cart_v = 0.0; cart_s = 0
				tg = p
	cart.get_node("l").visible = cart_n > 0
	var v := tg - p; v.y = 0
	if v.length() > .3: cart.rotation.y = lerp_angle(cart.rotation.y, atan2(-v.x, -v.z), d * 6); cart.position += v.normalized() * minf(v.length(), sp * d); cart.position.y = absf(sin(Time.get_ticks_msec() * .018)) * .02

# ---------- mecánico y torreta ----------
func _mech_go(d: float) -> void:
	var b := broken(); mech.get_node("br").rotation.y += d * 10
	if b.is_empty(): return
	var u: Dictionary = b[0]; var v: Vector3 = u.p + Vector3(0, 0, .9) - mech.position; v.y = 0
	if v.length() > .4: mech.rotation.y = lerp_angle(mech.rotation.y, atan2(-v.x, -v.z), d * 6); mech.position += v.normalized() * minf(v.length(), d * (2.2 + .8 * G.ups.mech))
	else:
		mech.get_node("h").rotation.z = sin(Time.get_ticks_msec() * .02) * .2; u.fix = minf(u.fix + d / (16.0 / G.ups.mech), .98 if G.guest else 2.0)
		if u.fix >= 1.0: u.bad = false; u.fix = 0.0; u.left = _life(); fixed.emit(u.name); mech.get_node("h").rotation.z = 0
func _gun(gun: Node3D, id: int, p: Vector3, lv: int) -> void:
	gun.position = p; _col(gun, Vector3(0, 1.1, 0), Vector3(.7, 2.2, .7)); _stars(gun, Vector3(0, .5, -.42), lv); guns.append({"id": id, "n": gun, "lv": lv, "t": 0.0}); var bl := M.mat(Color("3aa0ff"), .3); var cr := M.mat(Color("fff3e0"), .4); var dk := M.mat(Color("2c2140"), .45)
	M.add(gun, M.cyl(.55, .40, .35, 24), dk, Vector3(0, .17, 0)); M.add(gun, M.cyl(.12, .12, 1.6, 14), M.mat(Color("8b8f9e"), .35, .6), Vector3(0, 1.0, 0)); var h := Node3D.new(); h.name = "h"; h.position.y = 1.95; gun.add_child(h)
	M.add(h, M.sph(.38, 24), bl); M.add(h, M.cyl(.13, .10, .8, 18), cr, Vector3(0, .02, -.55), Vector3(-90, 0, 0)); M.add(h, M.tor(.09, .16), M.mat(Color("ffd23f"), .35), Vector3(0, .02, -.92), Vector3(90, 0, 0)); M.add(h, M.cap(.17, .62), M.mat(Color(.6, .9, 1, .6), .1), Vector3(0, .42, .12), Vector3(90, 0, 0))
	for s in [-1, 1]: M.add(h, M.sph(.07, 12), M.mat(Color("7dffd9"), .3, 0, 1.8), Vector3(.17 * s, .16, -.31))
	if jet == null: jet = M.add(self, M.cyl(.05, .05, 1, 8), M.mat(Color(.6, .9, 1, .8), .1, 0, .6)); jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _guns(d: float) -> void:
	if jet: jet.visible = false
	for u in guns:
		u.t -= d; var h: Node3D = u.n.get_node("h"); var best = null; var bd: float = 13.0 + 1.5 * u.lv
		for e in foes.foes: var q: float = e.p.distance_to(u.n.position); if q < bd and e.y >= 0: bd = q; best = e
		if best == null: h.rotation.y += d * .6; h.rotation.x = 0; continue
		var a := h.global_position; var b: Vector3 = best.p + Vector3(0, best.y + .3, 0); h.look_at(b)
		if u.t < .12: jet.visible = true; jet.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (b - a).normalized())) * Basis().scaled(Vector3(1, a.distance_to(b), 1)), (a + b) * .5)
		if u.t <= 0: u.t = .42; foes.damage(best, best.max * .09 * u.lv, (b - a).normalized() * 2.0); Sfx.play("pop", -18.0, 1.9)
