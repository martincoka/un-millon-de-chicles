class_name Enemies
extends Node3D
## Chicles malos: oleadas pequeñas, escupitajos y el jefe de cada zona. No matan: pringan, frenan y vacían la mochila.
signal hurt(n)
signal wave(n)
signal killed(v, pos)
signal stuck
var field: Field
var player: Player
var foes := []       # {n, body, p, v, hp, max, z, hop, w}
var shots := []      # {n, v}
var next := 210.0
var hits := 0.0      # golpes recientes; con 4 te quedas pegado
var safe := 0.0
var nid := 0
var bmesh: ArrayMesh

func _ready() -> void: bmesh = M.blob(20, 10, 6)
func _foe_model(c: Color, big := 1.0) -> Node3D:
	var n := Node3D.new(); var b := Node3D.new(); b.name = "b"; n.add_child(b)
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = bmesh; mm.instance_count = 1; mm.set_instance_transform(0, Transform3D(Basis().scaled(Vector3(.46, .62, .46) * big), Vector3.ZERO)); mm.set_instance_color(0, c)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var g := ShaderMaterial.new(); g.shader = load("res://gum.gdshader"); mi.material_override = g; b.add_child(mi)
	for s in [-1, 1]:
		M.add(b, M.sph(.105), M.mat(Color("ffe95a"), .25, 0, .5), Vector3(.14 * s, .36, -.36)); M.add(b, M.sph(.050), M.mat(Color("2a1630"), .2), Vector3(.13 * s, .35, -.445)); M.add(b, M.rbox(Vector3(.23, .06, .12), .026), M.mat(Color("2a1630"), .4), Vector3(.14 * s, .47, -.39), Vector3(10, 0, 24 * s))
	M.add(b, M.rbox(Vector3(.30, .12, .10), .045), M.mat(Color("2a1630"), .3), Vector3(0, .155, -.415))
	for k in 4: M.add(b, M.rbox(Vector3(.05, .055, .04), .014), M.mat(Color("fffaf0"), .3), Vector3(-.097 + k * .065, .195 if k % 2 else .125, -.455))
	return n
func spawn(z: int, p: Vector3) -> void:
	var n := _foe_model([Color("7b2fbf"), Color("4b9b1f"), Color("b3202c")][foes.size() % 3]); add_child(n); n.position = p - Vector3(0, 1, 0)
	var hp: float = Data.ZONES[z][6] * 11.0; nid += 1; foes.append({"id": nid, "n": n, "p": p, "y": -1.0, "v": Vector3.ZERO, "hp": hp, "max": hp, "z": z, "hop": randf_range(.5, 1.1), "w": 0.0, "k": Vector3.ZERO})
	for i in 5: field.launch(p, n, Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), Color("7b2fbf"))
func start_wave() -> void:
	var z := field.zone_at(player.global_position)
	if z < 0 or z > G.zone: next = 5.0; return
	var r: Rect2 = Data.ZONES[z][1].grow(-1.0); var c := mini(8, 3 + z)
	for i in c:
		var a := TAU * i / c + randf() * .5; var p := player.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(7, 10)
		p.x = clampf(p.x, r.position.x, r.end.x); p.z = clampf(p.z, r.position.y, r.end.y); p.y = 0; spawn(z, p)
	wave.emit(c)

## Daño de una herramienta. Vale el círculo del suelo o apuntarles directamente.
func hit(c: Vector3, rad: float, s: float, o: Vector3, f: Vector3, reach: float) -> void:
	if Net.on(): Net.hit_puppets(c, rad, s, o, f, reach)
	for e in foes.duplicate():
		var m: Vector3 = e.p + Vector3(0, e.y + .35, 0); var v := m - o; var t := clampf(v.dot(f), 0, reach + 1.0)
		if Vector2(e.p.x - c.x, e.p.z - c.z).length() > rad + .45 and (v - f * t).length() > .75: continue
		var k: Vector3 = e.p - player.global_position; k.y = 0; damage(e, s, k.normalized() * minf(5.0, 1.0 + 4.0 * s / e.max))
func puppet(k: int) -> Node3D: var n := _foe_model([Color("7b2fbf"), Color("4b9b1f"), Color("b3202c")][k % 3]); add_child(n); return n
func remote_hit(id: int, s: float) -> void: for e in foes.duplicate(): if e.id == id: damage(e, maxf(0, s), Vector3.ZERO)
func damage(e: Dictionary, s: float, push: Vector3) -> void:
	e.hp -= s; e.w = 1.0; e.k += push
	if e.hp > 0 or not e in foes: return
	var m: Vector3 = e.p + Vector3(0, e.y + .35, 0); var val: float = Data.ZONES[e.z][3] * 30.0 * G.price(); G.money += val; killed.emit(val, m); foes.erase(e); e.n.queue_free(); Sfx.play("pop", -4.0, 1.2, 20)
	for i in 12: field.launch(m, player, Vector3(0, .9, 0), Color("7b2fbf"), e.p)
func spit(from: Vector3, spread := 0.0) -> void:
	var b := M.add(self, M.sph(.17, 12), M.mat(Color("b6ff3f"), .2, 0, .5), from); var tg := player.global_position + Vector3(randf_range(-1, 1) * spread, .9, randf_range(-1, 1) * spread) + Vector3(player.velocity.x, 0, player.velocity.z) * .35
	var d := tg - from; var t := clampf(d.length() / 9.0, .5, 1.5); shots.append({"n": b, "v": Vector3(d.x / t, d.y / t + 5.0 * t, d.z / t)}); Sfx.play("pop", -9.0, .7)
func _harm(from: Vector3, push := 7.0) -> void:
	if safe > 0: return
	safe = .8; hits += 1.0; var k := player.global_position - from; k.y = 0; player.shove(k.normalized() * push); hurt.emit(int(hits))
	if hits >= 4.0: hits = 0; safe = 4.0; player.stun = 2.0; stuck.emit()

func _process(d: float) -> void:
	if not player.active or player.gaming: return
	safe = maxf(0, safe - d); hits = maxf(0, hits - d * .10)
	if G.foes_on and G.said.has("venta"):
		next -= d
		if next <= 0 and foes.is_empty(): next = randf_range(230, 330); start_wave()
	var pp := player.global_position
	for e in foes.duplicate():
		if not G.foes_on or e.p.distance_to(pp) > 40: foes.erase(e); e.n.queue_free(); continue
		var to: Vector3 = pp - e.p; to.y = 0; var ds := to.length(); e.w = maxf(0, e.w - d * 4)
		e.p += e.k * d; e.k = e.k.lerp(Vector3.ZERO, 1.0 - exp(-d * 5.0))
		if e.y < 0 and e.v == Vector3.ZERO: e.y = minf(0, e.y + d * 1.6) # sale del suelo
		elif e.v == Vector3.ZERO:
			e.hop -= d
			if e.hop <= 0: e.v = to.normalized() * minf(4.6, ds / .62 + .4) + Vector3(0, 4.4, 0)
		else:
			e.p += Vector3(e.v.x, 0, e.v.z) * d; e.y += e.v.y * d; e.v.y -= 14.0 * d
			if e.y <= 0 and e.v.y < 0: e.y = 0; e.v = Vector3.ZERO; e.hop = randf_range(.45, .95)
		if ds < .95 and e.y < 1.1 and e.y >= 0 and safe <= 0: _harm(e.p); e.k -= to.normalized() * 4.0
		for q in foes: if q != e and q.p.distance_to(e.p) < .8: e.p += (e.p - q.p).normalized() * d * 1.5
		var r: Rect2 = Data.ZONES[e.z][1]; e.p.x = clampf(e.p.x, r.position.x, r.end.x); e.p.z = clampf(e.p.z, r.position.y, r.end.y)
		e.n.position = e.p + Vector3(0, e.y, 0); if ds > .2: e.n.rotation.y = lerp_angle(e.n.rotation.y, atan2(-to.x, -to.z), d * 8)
		var sq: float = (.22 * clampf(1.0 - e.hop * 3.0, 0, 1) if e.v == Vector3.ZERO else -.14) + e.w * .2; e.n.get_node("b").scale = Vector3(1 + sq * .6, 1 - sq, 1 + sq * .6)
	_bosses(d, pp)
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]; s.v.y -= 10.0 * d; s.n.position += s.v * d
		var hitp: bool = s.n.position.distance_to(pp + Vector3(0, .9, 0)) < .75
		if hitp: _harm(s.n.position, 4.0)
		if hitp or s.n.position.y < .1: s.n.queue_free(); shots.remove_at(i)

func _bosses(d: float, pp: Vector3) -> void: # pegotones cabreados y jefes
	if not G.foes_on: return
	for b in field.boss:
		if b.hp <= 0 or b.z > G.zone: continue
		var ds: float = b.p.distance_to(pp); var mad: bool = b.hp < b.max * (.999 if b.jefe else .7) and ds < (22.0 if b.jefe else 11.0)
		if not mad: continue
		b.cd -= d
		if b.jefe:
			if b.hp < b.max * .5 and not b.half: b.half = true; for i in 3: spawn(b.z, b.p + Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 2.6)
			if b.air > 0: # salto con onda
				b.air -= d; b.p += b.jv * d; b.n.position = b.p + Vector3(0, 3.0 * sin(clampf(b.air / .8, 0, 1) * PI), 0)
				if b.air <= 0:
					b.n.position = b.p; Sfx.play("ice", -4.0, .5); player.quake = 1.0; b.w = 1.0
					if ds < 3.3: _harm(b.p, 10.0)
					for i in 14: field.launch(b.p + Vector3(cos(i), 0, sin(i)) * 1.5, b.n, Vector3(cos(i) * 3, 0, sin(i) * 3), b.c, b.p)
				continue
		if b.cd <= 0:
			b.turn += 1
			if b.jefe and b.turn % 2 == 0:
				var to: Vector3 = pp - b.p; to.y = 0; var r: Rect2 = Data.ZONES[b.z][1].grow(-1.5); var tg: Vector3 = b.p + to.limit_length(5.5); tg.x = clampf(tg.x, r.position.x, r.end.x); tg.z = clampf(tg.z, r.position.y, r.end.y); b.jv = (tg - b.p) / .8; b.air = .8; b.cd = 2.3
			else:
				for i in (3 if b.jefe else 1): spit(b.p + Vector3(0, 1.6 * b.sz, 0), 1.6 * i)
				b.cd = 2.1 if b.jefe else 2.8
