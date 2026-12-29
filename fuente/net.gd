extends Node
## Cooperativo por navegador. El que crea la sala manda: su partida es la que se juega y se guarda.
## Cada uno mueve lo suyo; se comparten chicles, dinero, mejoras, fábrica, pegotones y malos.
const VER := 1
var mode := ""           # "", "host" o "guest"
var js: JavaScriptObject
var fake = null          # pruebas sin navegador
var main: Node
var peers := {}          # id -> {n, body, tool, ti, p, y, pi, run, aim, name, lb, beam, ph, pup, foes}
var cuts := {}           # zona -> PackedInt32Array arrancados por jugadores
var bcuts := {}          # zona -> ídem, por máquinas
var wait_cuts := []      # llegaron antes de tener la zona lista
var _t := 0.0
var _slow := 0.0
var _chk := 0.0
var _sh := ""
var _fac := ""
var shadow := 0.0
var seq := 0
var pend := []           # [seq, importe] aún sin confirmar
var acks := {}
var bad := []
var diff := {}
var joined := false
var note := ""
var _seen := ""

func on() -> bool: return mode != ""
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"): js = JavaScriptBridge.get_interface("window")
func panel() -> void:
	if js: js.coopPanel()
func _tx(to: String, m: Dictionary) -> void: # to: "" = todos
	var s := JSON.stringify(m)
	if fake: fake.tx(to, s)
	elif js: js.coopSend(to, s)
func _rx() -> Array:
	var s: String = fake.rx() if fake else str(js.coopPoll())
	if s == "": return []
	var a = JSON.parse_string(s); return a if a is Array else []
func say(t: String, c := Color("7dffd9")) -> void:
	note = t
	if is_instance_valid(main) and main.ui: main.ui.toast(t, c); main.ui.toast_t = 4.0
static func num(v, d := 0.0) -> float: return float(v) if (v is float or v is int) and is_finite(float(v)) else d
static func vec(a, i := 0) -> Vector3: return Vector3(num(a[i]), num(a[i + 1]), num(a[i + 2]))
static func pack(b: PackedByteArray) -> String: return "%d:%s" % [b.size(), Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE))]
static func unpack(s: String) -> PackedByteArray:
	var p := s.split(":")
	if p.size() != 2 or int(p[0]) <= 0 or int(p[0]) > 8000000: return PackedByteArray()
	return Marshalls.base64_to_raw(p[1]).decompress(int(p[0]), FileAccess.COMPRESSION_DEFLATE)

# ---------- lo que hace este jugador ----------
func cut(z: int, i: int, bot: bool) -> void:
	var d := bcuts if bot else cuts
	if not d.has(z): d[z] = PackedInt32Array()
	d[z].append(i)
func push(m: Dictionary, to := "") -> void:
	if on(): _tx(to, m)
func drop(p: Vector3, n: int, v: float) -> void:
	if mode == "guest": _tx("", {"k": "drop", "p": [p.x, p.y, p.z], "n": n, "v": v})

func _process(d: float) -> void:
	if js == null and fake == null: return
	for r in _rx():
		if r is Array and r.size() == 2: _msg(str(r[0]), r[1])
	if not on(): return
	_anim(d)
	if not is_instance_valid(main) or main.ui == null or not main.field.ready_z(0): return
	if not wait_cuts.is_empty():
		var w := wait_cuts; wait_cuts = []
		for c in w: _cut(c[0], c[1], c[2], c[3])
	_t -= d; _slow -= d; _chk -= d
	if _t > 0: return
	_t = .1
	if mode == "guest" and not joined: return
	_send_me()
	for k in 2:
		var q: Dictionary = [cuts, bcuts][k]
		for z in q: _tx("", {"k": "cut", "z": z, "b": k, "i": pack(q[z].to_byte_array())})
		q.clear()
	if mode == "guest": _delta()
	if _slow > 0: return
	_slow = .3
	var s := _shared()
	if s != _sh: _sh = s; _tx("", {"k": "sh", "s": JSON.parse_string(s)})
	if mode == "host":
		var f := _factory()
		if f != _fac: _fac = f; _tx("", {"k": "fac", "f": JSON.parse_string(f)})
		_state()
	else:
		var f := _factory()
		if f != _fac and main.fab.zone == G.zone: _fac = f; _tx("", {"k": "fac", "f": JSON.parse_string(f)})
	if mode == "host" and _chk <= 0:
		_chk = 6.0; var l := []
		for z in G.zone + 1: l.append(G.left[z] if main.field.ready_z(z) else -1)
		_tx("", {"k": "chk", "l": l})
func _send_me() -> void:
	var p: Player = main.player; var g := p.global_position; var fs := []
	for e in main.foes.foes: fs.append([e.id, snappedf(e.p.x, .01), snappedf(e.p.y + e.y, .01), snappedf(e.p.z, .01), snappedf(e.n.rotation.y, .01)])
	_tx("", {"k": "p", "p": [snappedf(g.x, .01), snappedf(g.y, .01), snappedf(g.z, .01), snappedf(p.yaw, .01), snappedf(p.pitch, .01), G.tool, int(p.using), snappedf(p.aim.x, .01), snappedf(p.aim.y, .01), snappedf(p.aim.z, .01)], "f": fs, "x": int(p.global_position.y > 20 or main.end_i >= 0)})
func _delta() -> void:
	var v := G.money - shadow
	if absf(v) < .0001: return
	seq += 1; pend.append([seq, v]); shadow = G.money; _tx("", {"k": "d", "n": seq, "v": v})
func _shared() -> String:
	var a := G.hid.keys(); var b := G.eggs.keys(); var c := G.bosses.keys(); a.sort(); b.sort(); c.sort()
	return JSON.stringify({"u": G.ups, "o": G.owned, "h": a, "e": b, "b": c})
func _factory() -> String: return JSON.stringify(JSON.parse_string(JSON.stringify({"p": G.placed, "s": G.store, "m": snappedf(G.belt_m, .01), "n": G.next_id})))
func _state() -> void:
	var o: Dictionary = main.story.order; var b := []
	for u in main.fab.units: if u.bad: b.append(u.id)
	for id in peers: _tx(id, {"k": "st", "m": G.money, "a": acks.get(id, 0), "z": G.zone, "r": main.remate, "mi": G.mission, "o": o, "n": G.orders, "h": G.happy, "b": b, "rd": G.round_n})
func snapshot(to: String) -> void:
	_tx(to, {"k": "snap", "v": VER, "s": pack(G.to_text().to_utf8_buffer())}); _sh = ""; _fac = ""
func resync() -> void: # el anfitrión empieza otro barrio
	if mode != "host": return
	cuts.clear(); bcuts.clear(); await get_tree().create_timer(.8).timeout
	for id in peers: snapshot(id)

# ---------- lo que llega ----------
func _msg(from: String, raw) -> void:
	if from == "_": _sys(raw); return
	var m = JSON.parse_string(raw) if raw is String else raw
	if not m is Dictionary: return
	var org := from
	if mode == "guest" and m.has("_o"): org = str(m["_o"]).left(40)
	var ok := is_instance_valid(main) and main.ui != null
	match str(m.get("k", "")):
		"hi":
			if mode != "host": return
			if int(num(m.get("v"))) != VER: _tx(from, {"k": "ver"}); return
			_peer(from, str(m.get("n", "")).left(14)); acks[from] = 0; snapshot(from); say("%s se une a la partida" % peers[from].name)
			for id in peers: if id != from: _tx(from, {"k": "who", "_o": id, "n": peers[id].name}); _tx(id, {"k": "who", "_o": from, "n": peers[from].name})
		"who": _peer(org, str(m.get("n", "")).left(14))
		"bye":
			if mode == "guest": _gone(org)
		"ver": say("No tenéis la misma versión. Recargad la página los dos", Color("ff7a6b")); leave()
		"snap":
			if mode != "guest": return
			if not joined: G.save_game()
			var t := unpack(str(m.get("s", ""))).get_string_from_utf8(); var s = JSON.parse_string(t)
			if not s is Dictionary: return
			main.process_mode = Node.PROCESS_MODE_DISABLED; G.adopt(s); shadow = G.money; pend = []; joined = true; cuts.clear(); bcuts.clear(); wait_cuts.clear(); _sh = ""; _fac = ""; note = "Estás en la partida de otro. La tuya sigue guardada"; _sh = _shared(); _fac = _factory(); _bodies_out(); get_tree().reload_current_scene.call_deferred()
		"p":
			var P := _peer(org, ""); var a = m.get("p"); if not a is Array or a.size() < 10: return
			P.p = vec(a); P.y = num(a[3]); P.pi = num(a[4]); P.ti = clampi(int(num(a[5])), 0, 7); P.run = num(a[6]) > 0; P.aim = vec(a, 7); P.foes = m.get("f", []) if m.get("f", []) is Array else []; P.hide = num(m.get("x")) > 0
			_relay(from, m)
		"cut":
			var b := unpack(str(m.get("i", ""))); if b.size() % 4 != 0: return
			_cut(int(num(m.get("z"))), b.to_int32_array(), num(m.get("b")) > 0, org); _relay(from, m)
		"boss":
			if ok: main.field.remote_boss(str(m.get("id", "")), num(m.get("s")))
			_relay(from, m)
		"hf": # han pegado a un malo tuyo
			if mode == "host" and str(m.get("to", "")) != "host": _tx(str(m.get("to", "")), m); return
			if ok: main.foes.remote_hit(int(num(m.get("id"))), num(m.get("s")))
		"sh": if ok and m.get("s") is Dictionary: _merge(m.s)
		"fac": if ok and m.get("f") is Dictionary: _take_factory(m.f)
		"drop":
			if mode == "host" and ok and m.get("p") is Array and m.p.size() == 3 and main.fab.working(): main.fab.drop(vec(m.p), clampi(int(num(m.get("n"))), 1, 100000), maxf(0, num(m.get("v"))))
			elif mode == "host" and ok: G.money += maxf(0, num(m.get("v"))) * G.price()
		"d": if mode == "host": G.money += num(m.get("v")); acks[from] = int(num(m.get("n")))
		"fix": if mode == "host" and ok: main.fab.remote_fix(str(m.get("id", "")))
		"st": if mode == "guest" and ok and joined: _take_state(m)
		"chk": if mode == "guest" and ok and joined and m.get("l") is Array: _check(m.l)
		"ask":
			var z := int(num(m.get("z")))
			if mode == "host" and ok and z >= 0 and z < G.nz and main.field.ready_z(z): _tx(from, {"k": "al", "z": z, "a": pack(G.alive[z])})
		"al":
			var z := int(num(m.get("z"))); var a := unpack(str(m.get("a", "")))
			if mode == "guest" and ok and z >= 0 and z < G.nz and main.field.ready_z(z) and a.size() == G.alive[z].size():
				var off := PackedInt32Array(); var al: PackedByteArray = G.alive[z]
				for i in a.size():
					if al[i] and not a[i]: off.append(i)
					elif a[i] and not al[i]: cut(z, i, true)
				_cut(z, off, true, org)
func _relay(from: String, m: Dictionary) -> void:
	if mode != "host" or peers.size() < 2: return
	m["_o"] = from
	for id in peers: if id != from: _tx(id, m)
func _sys(m) -> void:
	if not m is Dictionary: return
	match str(m.get("e", "")):
		"host": mode = "host"; peers = {}; acks = {}; say("Sala %s abierta. Pásale el código a tu colega" % m.get("c", ""))
		"guest": mode = "guest"; peers = {}; joined = false; _tx("", {"k": "hi", "v": VER, "n": str(m.get("n", ""))})
		"left": if peers.has(str(m.get("id"))): var i := str(m.id); say("%s se ha ido" % peers[i].name, Color("ffd23f")); _gone(i); for id in peers: _tx(id, {"k": "bye", "_o": i})
		"end": _end()
func leave() -> void:
	if js: js.coopLeave()
	elif fake: _end()
func _end() -> void:
	var was := mode; mode = ""; _bodies_out(); peers = {}; cuts.clear(); bcuts.clear(); wait_cuts.clear()
	if was == "guest" and joined: joined = false; main.process_mode = Node.PROCESS_MODE_DISABLED; G.back_home(); note = "Se acabó el cooperativo. Vuelves a tu partida"; get_tree().reload_current_scene.call_deferred()
	elif was != "": say("Cooperativo cerrado", Color("ffd23f"))
func _cut(z: int, idx: PackedInt32Array, bot: bool, from: String) -> void:
	if z < 0 or z >= G.nz: return
	if not is_instance_valid(main) or main.field == null or not main.field.ready_z(z): wait_cuts.append([z, idx, bot, from]); return
	var to: Node3D = peers[from].body if not bot and peers.has(from) and is_instance_valid(peers[from].body) else null
	main.field.remote_cut(z, idx, to)
func _merge(s: Dictionary) -> void:
	var u = s.get("u")
	if u is Dictionary: for k in u: if G.ups.has(k): G.ups[k] = maxi(G.ups[k], clampi(int(num(u[k])), 0, Data.UPS[k][4]))
	G.owned = maxi(G.owned, clampi(int(num(s.get("o"), 1)), 1, Data.TOOLS.size()))
	if s.get("h") is Array: for k in s.h: if not G.hid.has(k): main.field.remote_hid(str(k))
	if s.get("e") is Array: for k in s.e: if not G.eggs.has(k): main.secrets.remote_egg(str(k))
	if s.get("b") is Array: for k in s.b: if not G.bosses.has(k): main.field.remote_boss(str(k), INF)
	if mode == "guest": _sh = _shared()
	G.changed.emit()
func _take_factory(f: Dictionary) -> void:
	if not f.get("p") is Array or not f.get("s") is Array: return
	if JSON.stringify(f) == _factory(): return
	for l in [f.p, f.s]: for p in l: if not p is Dictionary or not Factory.KIND.has(p.get("t")) or not p.has("id"): return
	G.placed = f.p; G.store = f.s; G.belt_m = num(f.get("m")); G.next_id = maxi(G.next_id, int(num(f.get("n")))); main.fab.reload()
	if mode == "guest": _fac = _factory()
	G.changed.emit()
func _take_state(m: Dictionary) -> void:
	_delta(); var a := int(num(m.get("a"))); pend = pend.filter(func(x): return x[0] > a); var v := num(m.get("m"))
	for x in pend: v += x[1]
	G.money = v; shadow = v; G.happy = num(m.get("h")); G.orders = int(num(m.get("n"))); main.story.order = m.get("o", {}) if m.get("o") is Dictionary else {}
	bad = m.get("b", []) if m.get("b") is Array else []; main.fab.remote_bad(bad)
	var mi := clampi(int(num(m.get("mi"))), 0, Story.M.size())
	while G.mission < mi: main.story.advance()
	var r = m.get("r")
	if r is Array: for z in mini(r.size(), G.nz): if r[z] and not main.remate[z]: main.finish_remote(z)
func _check(l: Array) -> void:
	for z in mini(l.size(), G.nz):
		var h := int(num(l[z], -1)); if h < 0 or not main.field.ready_z(z): continue
		var e := absi(G.left[z] - h); diff[z] = diff.get(z, 0) + 1 if e > 80 or (h <= 60 and e > 0) else 0
		if diff[z] >= 2: diff[z] = 0; _tx("", {"k": "ask", "z": z})

# ---------- los demás jugadores ----------
const COL := [Color("ff8a1f"), Color("3fbf6a"), Color("a874ff"), Color("ffd23f")]
func _peer(id: String, n: String) -> Dictionary:
	if not peers.has(id): peers[id] = {"n": null, "body": null, "tool": null, "ti": 0, "tm": -1, "p": Vector3(0, 0, 10), "y": 0.0, "pi": 0.0, "run": false, "aim": Vector3.ZERO, "name": "Colega", "ph": 0.0, "pup": {}, "foes": [], "hide": false, "c": peers.size() % 4, "lb": null, "beam": null}
	if n.strip_edges() != "": peers[id].name = n
	return peers[id]
func _gone(id: String) -> void:
	if not peers.has(id): return
	var P: Dictionary = peers[id]; _free(P); peers.erase(id); acks.erase(id)
func _free(P: Dictionary) -> void:
	if is_instance_valid(P.n): P.n.queue_free()
	for k in P.pup: if is_instance_valid(P.pup[k]): P.pup[k].queue_free()
	P.pup = {}; P.n = null; P.body = null; P.tm = -1
func _bodies_out() -> void: for id in peers: _free(peers[id])
func _anim(d: float) -> void:
	if not is_instance_valid(main) or main.ui == null: return
	for id in peers:
		var P: Dictionary = peers[id]
		if not is_instance_valid(P.n):
			P.pup = {}; P.tm = -1; P.n = Node3D.new(); main.add_child(P.n); P.n.position = P.p; P.body = Chars.person(Color("d9a07a"), COL[P.c], Color("37456e"), COL[(P.c + 1) % 4], "tu"); P.n.add_child(P.body)
			var l := Label3D.new(); l.font = load("res://fonts/lilita.woff2"); l.font_size = 64; l.outline_size = 22; l.outline_modulate = Color("3b1736"); l.pixel_size = .004; l.position.y = 2.25; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.modulate = COL[P.c]; P.n.add_child(l); P.lb = l
			P.beam = M.add(P.n, M.cyl(.03, .10, 1, 10), M.mat(Color(.6, 1, .9, .55), .3, 0, 1.2)); P.beam.top_level = true; P.beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if P.tm != P.ti: P.tm = P.ti; P.tool = Player.dress(P.body, P.ti, P.tool)
		P.lb.text = P.name; P.n.visible = not P.hide and P.n.position.distance_to(main.player.global_position) > .75
		var o: Vector3 = P.n.position; P.n.position = P.p if o.distance_to(P.p) > 8 else o.lerp(P.p, 1.0 - exp(-d * 11.0)); var v := Vector2(P.n.position.x - o.x, P.n.position.z - o.z).length() / maxf(d, .001)
		P.ph += v * d * 2.3; P.body.rotation.y = lerp_angle(P.body.rotation.y, P.y, 1.0 - exp(-d * 12.0)); Chars.walk(P.body, P.ph, clampf(v / 4.0, 0, 1))
		var a: Vector3 = P.body.global_transform * Vector3(.1, 1.0, -.9); var bv: Vector3 = P.aim - a; P.beam.visible = P.run and P.ti > 2 and P.ti != 6 and not P.hide and bv.length() > .2
		if P.beam.visible: P.beam.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, bv.normalized())) * Basis().scaled(Vector3(1, bv.length(), 1)), (a + P.aim) * .5)
		if P.run and P.ti <= 2: P.body.get_node("body").rotation.x = -absf(sin(Time.get_ticks_msec() * .008)) * .35
		else: P.body.get_node("body").rotation.x = lerpf(P.body.get_node("body").rotation.x, 0, d * 8)
		var live := {}
		for f in P.foes.slice(0, 16):
			if not f is Array or f.size() < 5: continue
			var k := int(num(f[0])); live[k] = true
			if not P.pup.has(k): P.pup[k] = main.foes.puppet(k); P.pup[k].position = vec(f, 1)
			var q: Node3D = P.pup[k]; q.position = q.position.lerp(vec(f, 1), 1.0 - exp(-d * 12.0)); q.rotation.y = lerp_angle(q.rotation.y, num(f[4]), d * 10)
		for k in P.pup.keys(): if not live.has(k): P.pup[k].queue_free(); P.pup.erase(k)
func hit_puppets(c: Vector3, rad: float, s: float, o: Vector3, f: Vector3, reach: float) -> void:
	for id in peers:
		for k in peers[id].pup:
			var m: Vector3 = peers[id].pup[k].position + Vector3(0, .35, 0); var v := m - o; var t := clampf(v.dot(f), 0, reach + 1.0)
			if Vector2(m.x - c.x, m.z - c.z).length() > rad + .45 and (v - f * t).length() > .75: continue
			_tx("" if mode == "guest" else id, {"k": "hf", "to": id, "id": k, "s": s})
