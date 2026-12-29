class_name Games
extends Node3D
## Minijuegos: canasta, topos, penaltis y la pompa. Se entra con F junto a cada cartel.
signal ended(id, score, pay, record)
const DEF := { # cartel, nombre, segundos, ayuda
	"canasta": [Vector3(3.4, 0, -5.6), "Canasta", 30.0, "Mete bolas en la canasta. De lejos vale más"],
	"topos": [Vector3(-11, 0, -30), "Aplasta chicles", 30.0, "Dales cuando salgan. Al del bigote, no"],
	"pompa": [Vector3(13.5, 0, -79), "La pompa", 45.0, "Mantén para inflar, suelta antes de que explote"],
	"penaltis": [Vector3(4.6, 0, -127), "Penaltis", 40.0, "Ocho tiros. El portero es un robot. Y se pica"],
}
const RING := Vector3(0, 2.85, -10.75)
var player: Player
var ui: UI
var cur := ""
var time := 0.0
var score := 0
var shots := 0
var cd := {}
var balls := []
var held := false
var wait := 0.0
var board: Node3D
var moles := []
var keeper: Node3D
var kx := 0.0
var bub: MeshInstance3D
var size_ := 0.0
var limit := 1.0
func build() -> void:
	for id in DEF:
		var n := Node3D.new(); n.position = DEF[id][0]; add_child(n); var c := M.mat({"canasta": Color("ff8a1f"), "topos": Color("a874ff"), "pompa": Color("ff5fa2"), "penaltis": Color("3d7bf0")}[id], .4)
		M.add(n, M.cyl(.05, .05, 2.0, 12), M.mat(Color("8b8f9e"), .35, .6), Vector3(0, 1.0, 0)); M.add(n, M.cyl(.32, .38, .14, 24), c, Vector3(0, .07, 0)); M.add(n, M.rbox(Vector3(1.5, .62, .12), .08), c, Vector3(0, 2.1, 0)); M.add(n, M.rbox(Vector3(1.36, .48, .14), .06), M.mat(Color("fff3e0"), .5), Vector3(0, 2.1, 0))
		for s in [0, 180]: var l := Label3D.new(); l.text = DEF[id][1]; l.font = load("res://fonts/lilita.woff2"); l.font_size = 52; l.pixel_size = .0040; l.outline_size = 0; l.modulate = Color("3b1736"); l.position = Vector3(0, 2.1, .076 if s == 0 else -.076); l.rotation_degrees.y = s; l.double_sided = false; n.add_child(l)
		for i in 7: M.add(n, M.sph(.05, 10), M.mat([Color("ffd23f"), Color("ff5fa2"), Color("3fd6ae")][i % 3], .3, 0, 1.5), Vector3(-.72 + i * .24, 2.46, 0))
	# mesa de los topos
	board = Node3D.new(); board.position = Vector3(-14, 0, -30); add_child(board); M.add(board, M.rbox(Vector3(1.9, .95, 2.5), .12), M.mat(Color("7a4dff"), .4), Vector3(0, .47, 0)); M.add(board, M.rbox(Vector3(2.0, .10, 2.6), .04), M.mat(Color("ffd23f"), .4), Vector3(0, .94, 0))
	for i in 9:
		var p := Vector3(-.58 + (i / 3) * .58, 1.0, -.78 + (i % 3) * .78); M.add(board, M.cyl(.23, .23, .02, 24), M.mat(Color("17121f"), .9), p); M.add(board, M.tor(.21, .27), M.mat(Color("fff3e0"), .4), p)
		var m := Node3D.new(); m.position = p; board.add_child(m); m.visible = false; moles.append({"n": m, "p": p, "up": 0.0, "k": 0})
	keeper = Node3D.new(); keeper.position = Vector3(0, 0, -118.0); add_child(keeper); var kb := Chars.bot(Color("ffd23f")); kb.scale = Vector3.ONE * 1.7; kb.rotation.y = 0; keeper.add_child(kb)
	for s in [-1, 1]: M.add(keeper, M.cap(.10, .9), M.mat(Color("ffd23f"), .4), Vector3(.75 * s, 1.25, 0), Vector3(0, 0, -38 * s)); M.add(keeper, M.rbox(Vector3(.32, .36, .16), .07), M.mat(Color("ea4335"), .5), Vector3(1.08 * s, 1.62, 0))
	bub = M.add(self, M.sph(1.0, 32), M.mat(Color(1, .45, .70, .72), .08)); bub.visible = false; bub.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func near(p: Vector3) -> String:
	if cur != "": return ""
	for id in DEF: if Vector2(p.x - DEF[id][0].x, p.z - DEF[id][0].z).length() < 2.6: return id
	return ""
func start(id: String) -> void:
	if cd.get(id, 0.0) > 0: ui.toast("Cerrado. Vuelve en %d s" % int(cd[id]), Color("ff7a6b")); return
	cur = id; time = DEF[id][2]; score = 0; shots = 0; held = false; wait = .4; size_ = 0.0; limit = randf_range(.45, 1.0); player.gaming = true; player.vm_root.visible = id == "topos"; ui.toast(DEF[id][3], Color("ffd23f")); ui.toast_t = 4.0; Sfx.play("stage", -8.0, 1.3)
	if id == "penaltis": player.global_position = Vector3(0, .1, -129.5); player.yaw = PI; player.pitch = -.02
	elif id == "topos": player.global_position = Vector3(-12.1, .1, -30); player.yaw = PI / 2; player.pitch = -.42
	elif id == "canasta": player.global_position = Vector3(0, .1, -5.2); player.yaw = 0; player.pitch = .5
	_room()
func _room() -> void: # aparta pegotones que estorben
	for b in player.field.boss:
		if b.hp > 0 and Vector2(b.p.x - player.global_position.x, b.p.z - player.global_position.z).length() < 6.0: b.p.x += 9.0 * (1.0 if player.global_position.x < b.p.x or b.p.x > 0 and b.p.x < 3 else -1.0); b.n.position = b.p
func stop() -> void:
	if cur == "": return
	var id := cur; cur = ""; player.gaming = false; player.vm_root.visible = not player.third; bub.visible = false; cd[id] = 180.0
	for m in moles: m.up = 0.0; m.n.visible = false
	var pay: float = score * {"canasta": 40.0, "topos": 14.0, "penaltis": 60.0, "pompa": 45.0}[id] * [.15, .5, 1.0, 1.0, 1.0, 1.0][G.zone] * Data.ZONES[G.zone][3] * G.price(); G.money += pay; var rec: bool = score > int(G.best.get(id, 0))
	if rec: G.best[id] = score
	ended.emit(id, score, pay, rec)
func _ball(v: Vector3) -> void:
	var o := player.head.global_position - player.head.global_basis.z * .4 + Vector3(0, -.15, 0); var b := M.add(self, M.sph(.13 if cur == "canasta" else .17, 16), M.mat(Data.GUM[randi() % 8], .3), o); balls.append({"n": b, "v": v, "l": 4.0, "far": Vector2(o.x - RING.x, o.z - RING.z).length() > 6.2, "g": cur, "ok": false}); Sfx.play("pop", -10.0, 1.3)
func _point(p: Vector3, n: int) -> void: score += n; ui.pop(p, "+%d" % n if n > 0 else str(n), Color("ffd23f") if n > 0 else Color("ff5a4f"), 40); Sfx.play("gold" if n > 0 else "stick", -9.0, 1.2 if n > 0 else .5, 0)
func _process(d: float) -> void:
	for k in cd: cd[k] = maxf(0, cd[k] - d)
	keeper.get_child(0).get_node("br").rotation.y += d * 9
	if not player.active and cur != "": return
	_balls(d)
	if cur == "": keeper.position.x = lerpf(keeper.position.x, sin(Time.get_ticks_msec() * .0008) * 1.5, d * 2); return
	time -= d; wait -= d; var fire := player.fire or player.touch_use; var f := -player.head.global_basis.z
	match cur:
		"canasta": if fire and wait <= 0: wait = .42; _ball(f * 9.2 + Vector3(0, 1.6, 0))
		"penaltis":
			if fire and wait <= 0 and shots < 8:
				wait = 1.5; shots += 1; _ball(f * 19.0 + Vector3(0, .8, 0)); kx = clampf(player.head.global_position.x + f.x / maxf(.05, f.z) * 11.0, -3.1, 3.1) if randf() < .55 + score * .03 else randf_range(-3, 3)
			if balls.is_empty() and wait < .9: kx = sin(time * 1.7) * 1.8
			keeper.position.x = move_toward(keeper.position.x, kx, d * 6.2)
			if shots >= 8 and balls.is_empty() and wait <= 0: stop(); return
		"topos":
			for m in moles:
				m.up -= d
				if m.up <= 0 and m.n.visible: m.n.visible = false
				m.n.position.y = m.p.y - .30 + .34 * clampf(minf(m.up * 7, (m.dur - m.up) * 7), 0, 1) if m.n.visible else 0.0
			if wait <= 0:
				wait = lerpf(.30, .62, time / 30.0); var m: Dictionary = moles[randi() % 9]
				if not m.n.visible: _mole(m)
			if fire and not held:
				player.swing = 0.0; player.struck = true
				var o := player.head.global_position
				for m in moles:
					var v: Vector3 = m.n.global_position + Vector3(0, .1, 0) - o; var k := v.dot(f)
					if m.n.visible and k > 0 and k < 5 and (v - f * k).length() < .30: _point(m.n.global_position + Vector3.UP * .4, [1, 3, -2][m.k]); m.up = 0; m.n.visible = false; break
		"pompa":
			bub.visible = size_ > .02; bub.global_position = player.head.global_position + f * (.9 + size_ * 1.1) - Vector3(0, .12, 0); bub.scale = Vector3.ONE * (.05 + size_ * .85) * (1.0 + .04 * sin(time * (8 + size_ * 26)) * size_)
			if fire and wait <= 0:
				size_ += d * .36
				if size_ > limit: ui.add_splat(); Sfx.play("pop", 0.0, .7, 0); ui.toast("¡Reventó!", Color("ff5a4f")); _next()
			elif size_ > .04 and not fire: _point(bub.global_position, int(ceil(size_ * size_ * 14))); _next()
			if shots >= 6: stop(); return
	held = fire
	if time <= 0: stop()
func _next() -> void: size_ = 0.0; limit = randf_range(.42, 1.0); shots += 1; wait = .5
func _mole(m: Dictionary) -> void:
	for c in m.n.get_children(): c.queue_free()
	m.k = 0 if randf() < .70 else (1 if randf() < .5 else 2); m.dur = randf_range(.75, 1.2); m.up = m.dur; m.n.visible = true
	var c: Color = [Color("ff5fa2"), Color("ffd23f"), Color("efc19c")][m.k]; M.add(m.n, M.sph(.19, 18), M.mat(c, .3), Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.15, 1))
	for s in [-1, 1]: M.add(m.n, M.sph(.035, 8), M.mat(Color("2a1630"), .3), Vector3(.17, .07, .065 * s))
	if m.k == 2: M.add(m.n, M.rbox(Vector3(.06, .05, .18), .02), M.mat(Color("d8d4d6"), .8), Vector3(.185, -.02, 0))
func _balls(d: float) -> void:
	for i in range(balls.size() - 1, -1, -1):
		var b: Dictionary = balls[i]; var p0: Vector3 = b.n.position; b.v.y -= 12.0 * d; b.n.position += b.v * d; b.l -= d; var p: Vector3 = b.n.position
		if b.g == "canasta":
			if p.z < -10.92 and p0.z >= -10.92 and absf(p.x) < 1.0 and p.y > 2.6 and p.y < 3.95: b.v.z = absf(b.v.z) * .45; b.v.x *= .7; b.n.position.z = -10.91; Sfx.play("step", -2.0, 1.4, 0)
			if not b.ok and p0.y >= RING.y and p.y < RING.y and Vector2(p.x - RING.x, p.z - RING.z).length() < .34: b.ok = true; _point(RING + Vector3.UP * .5, 3 if b.far else 2)
		elif b.g == "penaltis" and p.z >= -118.2 and not b.ok:
			b.ok = true
			if absf(p.x - keeper.position.x) < 1.15 and p.y < 2.1: b.v = Vector3(b.v.x * .4 + randf_range(-3, 3), 4, -absf(b.v.z) * .5); ui.toast("¡Parada!", Color("ff7a6b")); Sfx.play("step", 0.0, .7, 0)
			elif absf(p.x) < 3.5 and p.y < 2.45: b.l = .5; _point(p, 3)
			else: ui.toast("Fuera", Color("ff7a6b"))
		if p.y < .13: b.n.position.y = .13; b.v.y = absf(b.v.y) * .5; b.v.x *= .8; b.v.z *= .8
		if b.l <= 0: b.n.queue_free(); balls.remove_at(i)
