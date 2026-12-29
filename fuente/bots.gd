class_name Bots
extends Node3D
## Robots chicleros: buscan, rascan, cargan y venden solos.
signal sold(v, pos)
var field: Field
var machines: Array
var bots := []
var fab: Factory
func _process(d: float) -> void:
	while bots.size() < G.ups.bots:
		var i := bots.size(); var n := Chars.bot([Color("3fd6ae"), Color("ffd23f"), Color("5ab4ff"), Color("ff8a1f"), Color("a874ff")][i % 5]); add_child(n)
		var z: int = G.zone; n.global_position = machines[z].global_position + Vector3(randf_range(-2, 2), 0, 1.8)
		bots.append({"n": n, "load": 0, "val": 0.0, "to": Vector3.INF, "cd": 0.0, "acc": 0.0, "z": z, "home": false, "ph": randf() * 9})
	for b in bots: _one(b, d)
func _one(b: Dictionary, d: float) -> void:
	var n: Node3D = b.n; var p := n.global_position; var cap := 40 + 12 * int(G.ups.bpow); b.ph += d; b.cd -= d
	n.get_node("br").rotation.y += d * 14.0; n.get_node("h").position.y = .36 + sin(b.ph * 7) * .012
	if b.load >= cap or (b.load > 0 and _done(b.z)): b.home = true
	if b.home:
		if fab.working() and b.z == fab.zone and b.load > 0: # suelta en el punto más cercano de la cinta
			var nb: Array = fab.near_belt(p)
			if nb[0] < .6: fab.drop(p + Vector3.UP * .5, b.load, b.val, nb); b.load = 0; b.val = 0.0; b.home = false; b.to = Vector3.INF
			else: _go(n, fab.belt_pos(nb) * Vector3(1, 0, 1), d)
			return
		var m: Vector3 = machines[b.z].global_position; var g := m + (p - m).normalized() * 1.9; g.y = 0
		if p.distance_to(g) < .35:
			if b.load > 0:
				var v: float = b.val * G.price(); if not G.guest: G.money += v
				sold.emit(v, m)
				for i in 8: field.launch(p + Vector3.UP * .5, machines[b.z], Vector3(0, 2.4, 0), Data.GUM[randi() % 8])
			b.load = 0; b.val = 0.0; b.home = false; b.to = Vector3.INF
			if _done(b.z): b.z = G.zone
		else: _go(n, g, d)
		return
	if _done(b.z):
		if b.z < G.zone: b.z = G.zone
		return
	if b.to == Vector3.INF: b.to = field.nearest(b.z, p, 26, true)
	if b.to == Vector3.INF: return
	var t: Vector3 = b.to; t.y = 0
	if p.distance_to(t) < .45:
		if b.acc >= Data.ZONES[b.z][6]: b.to = Vector3.INF # espera hasta tener fuerza para arrancarlo
	else: _go(n, t, d)
	if b.cd <= 0.0:
		b.cd = .22
		var hp: float = Data.ZONES[b.z][6]; b.acc = minf(b.acc + .62 * G.bot_power(), 5.0 * hp); var k := int(b.acc / hp)
		if k < 1: return
		var r := field.scrape(n.global_position - n.global_basis.z * .30, .40, mini(k, cap - b.load), n, Vector3(0, .6, .28), false, false, true); b.acc -= r[0] * hp
		b.load += r[0]; b.val += r[1]
func _done(z: int) -> bool: return G.left[z] <= Field.LAST # el resto lo buscas tú
func _go(n: Node3D, t: Vector3, d: float) -> void:
	var v := t - n.global_position; v.y = 0
	var far := v.length() > 5.0
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-v.x, -v.z), 1.0 - exp(-d * 7.0))
	n.global_position += v.normalized() * minf(v.length(), d * (3.0 if far else 1.5) * G.bot_speed()); n.global_position.y = .02
