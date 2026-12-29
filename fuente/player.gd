class_name Player
extends CharacterBody3D
## Tú: primera persona (V para verte por fuera). Andar, mirar y arrancar chicle.
signal toast(txt, col)
signal got(n, pos, gold)
signal big(v, pos)
signal found(z, pos)
var field: Field
var cam: Camera3D
var head: Node3D
var vm: Node3D           # herramienta en mano (1ª persona)
var vm_root: Node3D
var body: Node3D
var body_tool: Node3D
var ring: MeshInstance3D
var yaw := 0.0
var pitch := -.42
var third := false
var active := false
var cd := 0.0
var swing := 1.0
var struck := true
var ph := 0.0
var move_in := Vector2.ZERO   # joystick táctil
var touch_use := false
var touch_jump := false
var touch_run := false
var using := false
var fire := false
var aim := Vector3.ZERO
var full_t := 0.0
var shots := []
var kick := 0.0
var flash := 0.0
var foes: Enemies
var fab: Factory
var secrets: Secrets
var gaming := false
var push := Vector3.ZERO
var slow := 0.0
var stun := 0.0
var lad: Node3D = null
var worth := 3.0
var blast := 0.0      # >0 mientras vuelas por un cañonazo: manda la inercia
var quake := 0.0
var lag := Vector2.ZERO
var _py := 0.0
var _pp := 0.0
var light: OmniLight3D
var bits: CPUParticles3D
var bob := 0.0
const POSE := [[Vector3(.27, -.25, -.42), Vector3(0, 0, 0)], [Vector3(.27, -.23, -.42), Vector3(14, 14, -8)], [Vector3(.30, -.34, -.46), Vector3(12, 14, -4)], [Vector3(.27, -.27, -.48), Vector3(3, 7, 0)], [Vector3(.29, -.30, -.52), Vector3(3, 7, 0)], [Vector3(.29, -.29, -.50), Vector3(3, 6, 0)], [Vector3(0, -.40, -.60), Vector3(-7, 0, 0)], [Vector3(.28, -.28, -.48), Vector3(3, 6, 0)]]
var acc := 0.0
var beam: MeshInstance3D
var puff: CPUParticles3D
var puff_t: Node3D

func _ready() -> void:
	var cs := CollisionShape3D.new(); var c := CapsuleShape3D.new(); c.radius = .34; c.height = 1.5; cs.shape = c; cs.position.y = .76; add_child(cs)
	head = Node3D.new(); head.position.y = 1.56; add_child(head)
	cam = Camera3D.new(); cam.fov = 74; cam.near = .04; cam.far = 900; head.add_child(cam); cam.current = true
	vm_root = Node3D.new(); cam.add_child(vm_root)
	body = Chars.person(Color("f3bd93"), Color("4b7bff"), Color("37456e"), Color("ea4335"), "tu"); add_child(body)
	ring = MeshInstance3D.new(); ring.mesh = M.tor(.94, 1.0); ring.material_override = M.mat(Color(1, 1, 1, .75), .5, 0, .6); ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; ring.top_level = true; add_child(ring)
	G.tool_changed.connect(set_tool); set_tool(); _view()

func set_tool() -> void:
	if vm: vm.queue_free()
	vm = Tools.make(G.tool); vm_root.add_child(vm); vm.scale = Vector3.ONE * [1.0, 1.0, .95, .85, .74, .78, .72, .85][G.tool]; swing = 1.0; struck = true; cd = .15
	for m in vm.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if secrets and G.eggs.size() == Secrets.E.size(): # premio por todas las rarezas
		for q in vm.find_children("*", "MeshInstance3D", true, false): if q.material_override and q.material_override.metallic < .5 and q.material_override.albedo_color.s > .35 and q.get_index() % 2 == 0: q.material_override = M.mat(Color("ffc93f"), .2, .85)
	vm.position = POSE[G.tool][0] + Vector3(0, -.5, 0); vm.rotation_degrees = POSE[G.tool][1]
	body_tool = dress(body, G.tool, body_tool)
	_view()

static func dress(body: Node3D, tl: int, old = null) -> Node3D: # pone la herramienta en las manos del muñeco
	if is_instance_valid(old): old.queue_free()
	var body_tool: Node3D = null
	for s in [-1, 1]:
		var a: Node3D = body.get_node("body/arm%d" % s)
		if tl > 0 and (s == 1 or tl > 1): a.set_meta("lock", 1); a.rotation = Vector3(deg_to_rad(62), 0, deg_to_rad(-18.0 * s) if tl > 1 else 0.0)
		elif a.has_meta("lock"): a.remove_meta("lock"); a.rotation = Vector3.ZERO
	if tl > 0:
		body_tool = Tools.make(tl, false); body.get_node("body").add_child(body_tool); body_tool.position = [Vector3.ZERO, Vector3(.34, .92, -.42), Vector3(.20, .92, -.42), Vector3(.10, .92, -.42), Vector3(.10, .92, -.42), Vector3(.10, .92, -.42), Vector3(0, .85, -.42), Vector3(.10, .92, -.42)][tl]
		body_tool.rotation_degrees = Vector3([0, -30, -32, -14, -14, -6, -14, -8][tl], 0, 0)
	return body_tool
func _view() -> void:
	for m in body.find_children("*", "MeshInstance3D", true, false): m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if third else GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	vm_root.visible = not third
func toggle_view() -> void: third = not third; _view()

func look(d: Vector2) -> void:
	yaw -= d.x * .0023 * G.sens; pitch = clampf(pitch - d.y * .0023 * G.sens, -1.45, 1.2)

func tip() -> Node3D: return (body_tool if third and body_tool else vm).get_node("tip") if not (third and G.tool == 0) else body

func shove(v: Vector3) -> void: push = v; slow = 1.6; quake = .8
func room() -> int: return G.cap() - G.bag

func _climb(d: float, iv: Vector2) -> void: # escaleras: mira hacia una y anda; atrás, bajas; espacio, te sueltas
	if lad == null:
		collision_mask = 1
		if not active or iv.y > -.3 or stun > 0: return
		var f := Vector3(0, 0, -1).rotated(Vector3.UP, yaw)
		for l in get_tree().get_nodes_in_group("escalera"):
			var v: Vector3 = l.global_position - global_position; var hz := Vector3(v.x, 0, v.z)
			if hz.length() < .95 and v.y < .4 and -v.y < float(l.get_meta("h")) - .6 and f.dot(hz.normalized()) > .5: lad = l; break
		if lad == null: return
	if not is_instance_valid(lad) or not active or stun > 0 or touch_jump or Input.is_physical_key_pressed(KEY_SPACE): lad = null; collision_mask = 1; return
	collision_mask = 0; blast = 0.0; var out := lad.global_basis.z.normalized(); var top := lad.global_position.y + float(lad.get_meta("h")); var rel := global_position - lad.global_position
	if iv.y < -.2 and global_position.y >= top: # arriba: paso adelante y te suelta
		velocity = -out * 3.2
		if rel.dot(out) < -.5: lad = null; collision_mask = 1
	else:
		var to := lad.global_position + out * .42 - global_position; velocity = Vector3(to.x * 9, -iv.y * 3.6, to.z * 9)
		if iv.y > .2 and global_position.y < lad.global_position.y + .15: lad = null; collision_mask = 1
const PASS := {"ball": "Ahora eres una bola", "flav": "Ahora sabes a menta", "pack": "Te han empaquetado. Con lacito"}
func _belt_ride() -> void: # subido a la cinta: las máquinas te procesan y al final te venden
	if fab == null or lad or not fab.working() or global_position.y < 2.6 or global_position.y > 3.6: return
	var nb := fab.near_belt(global_position)
	if nb.is_empty() or nb[0] > .6: return
	var dir := fab.p_dir(fab.piece(nb[2]))
	for q in G.placed:
		if not PASS.has(q.t) or not fab.nodes.has(int(q.id)): continue
		var c: Vector3 = fab.nodes[int(q.id)].global_position; var v := c - global_position; v.y = 0
		if v.length() < 1.75 and v.dot(dir) > .9:
			global_position = Vector3(c.x, Factory.H + .1, c.z) + dir * 1.7; velocity = dir * 3; worth *= fab.mult(q); toast.emit(PASS[q.t], Color("7dffd9")); Sfx.play("pop", -3.0, .7); return
	var mq: Vector3 = Data.ZONES[G.zone][5]
	if Vector2(global_position.x - mq.x, global_position.z - mq.z).length() < 1.5:
		global_position = mq + Vector3(2.4 * signf(-mq.x), .4, 2.2); velocity = Vector3(3 * signf(-mq.x), 6, 2); blast = 2.0; G.money += worth; toast.emit("Te has vendido a ti mismo. Vales %.2f €" % worth, Color("ffd23f")); worth = 3.0; Sfx.play("gold", -4.0, .8)
func _physics_process(d: float) -> void:
	var iv := move_in
	if active:
		iv.x += float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT))
		iv.y += float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	else: iv = Vector2.ZERO
	iv = iv.limit_length(1.0)
	var sp := G.speed() * (1.45 if touch_run or Input.is_physical_key_pressed(KEY_SHIFT) else 1.0)
	var w := Vector3(iv.x, 0, iv.y).rotated(Vector3.UP, yaw) * sp
	slow = maxf(0, slow - d); stun = maxf(0, stun - d)
	if stun > 0: w = Vector3.ZERO
	elif slow > 0: w *= .55
	w += push; push = push.lerp(Vector3.ZERO, 1.0 - exp(-d * 6.0))
	blast = maxf(0, blast - d)
	if is_on_floor() and blast < 2.6: blast = 0.0
	if blast > 0: # en el aire corriges el rumbo, pero no frenas en seco
		var hz := Vector3(velocity.x, 0, velocity.z); var top := maxf(hz.length(), sp); hz = (hz + w * d * 2.2).limit_length(top); velocity.x = hz.x; velocity.z = hz.z
	else: velocity.x = lerpf(velocity.x, w.x, 1.0 - exp(-d * 11.0)); velocity.z = lerpf(velocity.z, w.z, 1.0 - exp(-d * 11.0))
	velocity.y -= 16.0 * d
	_climb(d, iv)
	if is_on_floor() and active and (touch_jump or Input.is_physical_key_pressed(KEY_SPACE)): velocity.y = 5.4 + .75 * G.ups.jump
	move_and_slide()
	_belt_ride()
	if global_position.y < -6: global_position = Vector3(0, 1, 10)

func _process(d: float) -> void:
	var hv := Vector2(velocity.x, velocity.z).length(); var amt := clampf(hv / 4.0, 0.0, 1.0)
	var op := ph; ph += hv * d * 2.3
	if is_on_floor() and floor(ph / PI) != floor(op / PI) and hv > 1.0: Sfx.play("step", -14.0)
	bob = lerpf(bob, amt, d * 8.0)
	rotation.y = 0; head.rotation = Vector3(pitch, yaw, 0); body.rotation.y = yaw; Chars.walk(body, ph, amt)
	head.position.y = 1.56 + absf(sin(ph)) * .035 * bob
	if third:
		var back := Vector3(.55, .55, 3.3); var gp := head.global_transform * back
		if gp.y < .35: gp.y = .35
		cam.global_position = cam.global_position.lerp(gp, 1.0 - exp(-d * 18.0))
	else: cam.position = Vector3.ZERO
	quake = maxf(0, quake - d * 2.5); cam.h_offset = randf_range(-1, 1) * .05 * quake; cam.v_offset = randf_range(-1, 1) * .05 * quake
	# punto de mira en el suelo
	var T: Array = Data.TOOLS[G.tool]; var o := head.global_position; var f := -head.global_basis.z; var flat := Vector3(f.x, 0, f.z).normalized(); var reach: float = T[6]
	if T[3] == "rodillo": aim = global_position + flat * reach
	else:
		aim = global_position + flat * reach
		if f.y < -.02:
			var h := o + f * (-o.y / f.y); var dv := Vector3(h.x - global_position.x, 0, h.z - global_position.z)
			aim = global_position + dv.limit_length(reach)
	aim.y = 0
	var rad: float = T[5] * G.reach()
	ring.visible = active and not gaming and field.zone_at(aim) >= 0; ring.global_position = Vector3(aim.x, .10 + .30, aim.z); ring.scale = Vector3(rad, .35, rad)
	# usar herramienta
	cd -= d; full_t -= d; kick = maxf(0.0, kick - d * 5.0)
	var want := active and not gaming and (fire or touch_use)
	var running := false; using = want
	if want and fab and fab.repair(global_position, f, d):
		running = true; if randf() < d * 14: bits.global_position = aim.lerp(global_position, .3) + Vector3.UP; bits.restart()
	elif want and room() <= 0 and foes.foes.is_empty() and field.boss_near(global_position) == false:
		_grab(4.4)
		if full_t <= 0.0: full_t = 2.2; toast.emit("Mochila llena. Llévala a la Rechicladora", Color("ffd23f")); Sfx.play("stick", -4.0, .6)
	elif want:
		match T[3]:
			"golpe": if cd <= 0.0: cd = T[4]; swing = 0.0; struck = false
			"chorro", "rodillo", "rayo":
				running = true
				if cd <= 0.0: cd = T[4]; _take(aim, rad, T[7] * G.power())
			"bala": if cd <= 0.0: cd = T[4]; _shoot(o, f)
	Sfx.motor(running, d)
	if swing < 1.0:
		swing = minf(1.0, swing + d / minf(T[4], .42))
		if swing > .38 and not struck: struck = true; Sfx.play("scrape", -5.0); _take(aim, rad, T[7] * G.power())
	_shots(d); _anim(d, running); _fx(running, T)

func _grab(r: float) -> void:
	if secrets and secrets.grab(head.global_position, -head.global_basis.z): return
	var f := -head.global_basis.z; var z := field.grab(head.global_position, f, r, tip())
	if z >= 0: found.emit(z, head.global_position + f * 1.6)
func _take(c: Vector3, rad: float, s: float, boom := false) -> int:
	if randf() < .03 * G.ups.crit: s *= 3.0
	if not boom: _grab(maxf(4.4, Data.TOOLS[G.tool][6] * .8))
	if foes: foes.hit(c, rad, s, head.global_position, -head.global_basis.z, 0.0 if boom else maxf(3.0, Data.TOOLS[G.tool][6]))
	var prize := field.hit_boss(c, rad, s, tip())
	if prize > 0: prize *= G.price(); G.money += prize; big.emit(prize, c)
	var z := field.zone_at(c)
	if z < 0 or z > G.zone: return 0
	var hp: float = Data.ZONES[z][6]
	acc = minf(acc + s, s + hp); var n := int(acc / hp)
	if n < 1: Sfx.play("scrape", -16.0, .7, 160); return 0
	if room() <= 0: return 0
	var r := field.scrape(c, rad, mini(n, room()), tip(), Vector3.ZERO, boom, G.tool == 6)
	acc -= n * hp if r[0] >= n else 0.0
	if r[0] < n: acc = minf(acc, hp)
	if r[0] > 0:
		if bits and not bits.emitting and not boom: bits.global_position = c + Vector3.UP * .2; bits.restart()
		G.bag += r[0]; G.bag_value += r[1]; got.emit(r[0], c, r[2])
		Sfx.play("stick", -9.0, 1.0 + minf(.6, G.bag / float(G.cap()) * .6), 60)
	return r[0]

func _shoot(o: Vector3, f: Vector3) -> void:
	_grab(12.0); kick = 1.0; flash = 1.0; Sfx.play("canon", -5.0, 1.0, 0)
	var b := M.add(get_parent(), M.sph(.16), M.mat(Color("bff4ff"), .15, 0, .9)); b.global_position = tip().global_position; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tgt := o + f * 30.0
	if f.y < -.02: tgt = o + f * minf(30.0, -o.y / f.y)
	shots.append({"n": b, "v": (tgt - b.global_position).normalized() * 26.0, "l": 2.0})
func _shots(d: float) -> void:
	for i in range(shots.size() - 1, -1, -1):
		var s: Dictionary = shots[i]; s.v.y -= 6.0 * d; s.n.global_position += s.v * d; s.l -= d
		if s.n.global_position.y < .25 or s.l <= 0.0:
			var p: Vector3 = s.n.global_position; p.y = 0; s.n.queue_free(); shots.remove_at(i); Sfx.play("boom", -3.0, 1.0, 0); _knock(p)
			var rr: float = Data.TOOLS[5][5] * G.reach(); frost(p, rr); _take(p, rr, Data.TOOLS[5][7] * G.power(), true)
func _knock(c: Vector3) -> void: # salto de cañón: la onda te empuja si te pilla cerca
	var v := global_position + Vector3(0, .85, 0) - c; var ds := v.length(); var r := 3.4
	quake = maxf(quake, clampf(1.4 - ds * .12, 0, 1))
	if ds > r: return
	var f := clampf(1.25 - ds / r, .35, 1.0); var dir := v.normalized(); velocity.y = maxf(velocity.y, 0) + (4.0 + 9.5 * maxf(dir.y, .25)) * f; velocity += Vector3(dir.x, 0, dir.z) * 13.0 * f; blast = 3.0
func frost(p: Vector3, r: float) -> void:
	var q := CPUParticles3D.new(); q.mesh = M.rbox(Vector3(.12, .12, .12), .02, 2); q.material_override = M.mat(Color("d3f8ff"), .15, 0, .6); q.amount = 46; q.one_shot = true; q.explosiveness = .95; q.lifetime = .8; q.direction = Vector3.UP; q.spread = 75; q.initial_velocity_min = 3; q.initial_velocity_max = 8; q.gravity = Vector3(0, -14, 0); q.scale_amount_min = .4; q.scale_amount_max = 1.5; q.angular_velocity_max = 300
	get_parent().add_child(q); q.global_position = p + Vector3.UP * .2; q.emitting = true
	var w := M.add(get_parent(), M.sph(1.0), M.mat(Color(.75, .96, 1, .35), .2, 0, .5), p); w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; w.scale = Vector3.ONE * .2
	var tw := create_tween(); tw.tween_property(w, "scale", Vector3(r, r * .6, r), .22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); tw.tween_property(w, "scale", Vector3(r * 1.1, .01, r * 1.1), .22); tw.tween_callback(w.queue_free)
	get_tree().create_timer(1.2).timeout.connect(q.queue_free)

func _fx(on: bool, T: Array) -> void:
	if light == null:
		light = OmniLight3D.new(); light.omni_range = 5; light.light_energy = 0; light.top_level = true; add_child(light)
		bits = CPUParticles3D.new(); bits.mesh = M.sph(.028, 6); bits.material_override = M.mat(Color("ff5fa2"), .3); bits.amount = 18; bits.one_shot = true; bits.explosiveness = 1; bits.lifetime = .55; bits.local_coords = false; bits.direction = Vector3.UP; bits.spread = 50; bits.initial_velocity_min = 1.5; bits.initial_velocity_max = 4; bits.gravity = Vector3(0, -12, 0); bits.scale_amount_min = .5; bits.scale_amount_max = 1.5; bits.emitting = false; bits.top_level = true; add_child(bits)
	flash = maxf(0, flash - get_process_delta_time() * 5)
	var ray: bool = on and T[9] == "rayo"; light.light_color = Color("7dffd9") if ray else Color("9fe8ff"); light.light_energy = 2.2 + randf() * .8 if ray else flash * 4.0; light.global_position = aim + Vector3.UP * .5 if ray else tip().global_position
	for g in get_tree().get_nodes_in_group("needle"): g.rotation.y = lerpf(g.rotation.y, -.7 - (1.9 + randf() * .4 if on or kick > .1 else 0.0) + randf_range(-.02, .02), .12)
	if beam == null:
		beam = MeshInstance3D.new(); beam.mesh = M.cyl(1, 1, 1, 12); beam.material_override = M.mat(Color(.49, 1, .85, .8), .3, 0, 2.5); beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; beam.top_level = true; add_child(beam)
		puff = CPUParticles3D.new(); puff.mesh = M.sph(.13, 10); puff.material_override = M.mat(Color(1, 1, 1, .30), .9, 0, .3); puff.amount = 26; puff.lifetime = .45; puff.local_coords = false; puff.spread = 9; puff.initial_velocity_min = 6; puff.initial_velocity_max = 8; puff.gravity = Vector3(0, 2, 0); puff.scale_amount_min = .3; puff.scale_amount_max = 1.2; puff.emitting = false; puff.top_level = true; add_child(puff)
	beam.visible = on and T[9] == "rayo"; puff.emitting = on and T[9] == "vapor"
	var a := tip().global_position; var b := aim + Vector3.UP * .25; var v := b - a
	if beam.visible and v.length() > .2:
		var y := v.normalized(); var x := y.cross(Vector3.RIGHT if absf(y.x) < .9 else Vector3.UP).normalized(); var w := .035 + .015 * sin(Time.get_ticks_msec() * .05)
		beam.global_transform = Transform3D(Basis(x * w, y * v.length(), x.cross(y) * w), (a + b) * .5)
	puff.global_position = a; puff.direction = v.normalized()

func _anim(d: float, running: bool) -> void:
	var P: Array = POSE[G.tool]; var p: Vector3 = P[0]; var r: Vector3 = P[1]
	p += Vector3(cos(ph) * .012, -absf(sin(ph)) * .016, 0) * bob
	# inercia: la herramienta llega un pelo tarde cuando giras
	var dy := wrapf(yaw - _py, -PI, PI); var dp := pitch - _pp; _py = yaw; _pp = pitch
	lag = lag.lerp(Vector2(clampf(dy / maxf(d, .001) * .012, -.07, .07), clampf(-dp / maxf(d, .001) * .010, -.05, .05)), 1.0 - exp(-d * 9.0))
	p += Vector3(lag.x, lag.y, 0); r += Vector3(-lag.y * 90, lag.x * 120, lag.x * 160); p.y += sin(Time.get_ticks_msec() * .0016) * .003
	if swing < 1.0:
		var a := sin(minf(1.0, swing / .38) * PI * .5) if swing < .38 else 1.0 - smoothstep(.38, 1.0, swing)
		if G.tool == 0: p += Vector3(-.10, -.02, -.30) * a; r += Vector3(-30, 0, 0) * a
		else: p += Vector3(-.12, -.10, -.36) * a; r += Vector3(-30, 8, 14) * a
	if running: p += Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * .0035
	p.z += kick * .12; r.x += kick * 9.0
	vm.position = vm.position.lerp(p, 1.0 - exp(-d * 26.0)); vm.rotation_degrees = vm.rotation_degrees.lerp(r, 1.0 - exp(-d * 26.0))
	for n in [vm, body_tool]:
		if n == null: continue
		if n.has_node("spin"): n.get_node("spin").rotation.x += d * (22.0 if running else 2.0)
		if n.has_node("roll"): n.get_node("roll").rotation.x -= d * (16.0 if running else velocity.length() * 2.0)
	if third and G.tool < 3 and swing < 1.0: body.get_node("body").rotation.x = -sin(swing * PI) * .35
	else: body.get_node("body").rotation.x = lerpf(body.get_node("body").rotation.x, 0.0, d * 10)
