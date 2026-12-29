class_name Bola
extends Node3D
## El final gordo: el millón de chicles en una bola. Primero la llevas tú por el barrio; luego se come el mundo.
signal line(t)
signal hud(t)
signal done
var main: Node
var cam: Camera3D
var ball: Node3D
var spin: Node3D
var face: Node3D
var mm: MultiMesh
var clump_mm: MultiMesh
var r := 1.3
var vel := Vector3.ZERO
var yaw := PI
var pitch := -.25
var food := []          # {n, p, g} o {c: índice de arbusto}
var stuck := []
var t := 0.0
var phase := 0
var total := 1
var said := {}
var chomp := 0.0
var amb := 1.0
var space: Node3D
var planets := []
const TALK := [[1.9, "Evaristo: «¿Qué bola? Chaval. Dime que no has hecho una bola.»"], [3.4, "Brais: «¡Se come los coches! ¡Dale, dale!»"], [6.0, "La alcaldesa: «Vecinos, tranquilidad. Es una instalación artística.»"], [10.0, "La directora: «Te pongo un parte. En cuanto lo despegue.»"], [17.0, "Evaristo: «El instituto no. El instituto… vale, el instituto también.»"], [27.0, "Brais: «¡Está mirando la Torre de Hércules!»"]]
func start() -> void:
	ball = Node3D.new(); add_child(ball); spin = Node3D.new(); ball.add_child(spin); M.add(spin, M.sph(.93, 40), M.mat(Color("ff4f98"), .3))
	for c in 8: # muchos chicles apretados
		mm = MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = M.sph(1, 14); mm.instance_count = 26
		for i in 26: var k := i * 8 + (c * 3 + i * 5) % 8; var y := 1.0 - 2.0 * (k + .5) / 208.0; var a := k * 2.39996; var q := sqrt(1 - y * y); mm.set_instance_transform((i * 7) % 26, Transform3D(Basis().scaled(Vector3.ONE * randf_range(.13, .21)), Vector3(cos(a) * q, y, sin(a) * q).normalized() * .90))
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = M.mat([Color("ff4f98"), Color("ff86bd"), Color("ff4f98"), Color("3fd6ae"), Color("ff6fae"), Color("ffd23c"), Color("ff4f98"), Color("5ab4ff")][c], .28); spin.add_child(mi)
	face = Node3D.new(); ball.add_child(face)
	for s in [-1, 1]: M.add(face, M.sph(.24), M.mat(Color.WHITE, .2), Vector3(.30 * s, .30, -.90)); M.add(face, M.sph(.13), M.mat(Color("2a1630"), .2), Vector3(.28 * s, .30, -1.08))
	M.add(face, M.sph(.22), M.mat(Color("2a1630"), .3), Vector3(0, -.16, -.96), Vector3.ZERO, Vector3(1.3, .7, .5))
	for n in [main.games, main.secrets, main.bots, main.fab, main.foes, main.story, main.city, main.field, main.enemies if "enemies" in main else main.foes]: n.process_mode = Node.PROCESS_MODE_DISABLED
	cam = Camera3D.new(); add_child(cam); cam.far = 1600; cam.fov = 70; cam.current = true
	for i in 260: # los que se escaparon: para ir cogiendo tamaño
		var g := M.add(self, M.sph(.5, 12), M.mat(Data.GUM[i % 8], .3), Vector3(randf_range(-24, 24), 0, -258 + i * .95 + randf_range(-3, 3)), Vector3.ZERO, Vector3(1, .75, 1) * randf_range(.9, 2.6) * (1 + i / 160.0)); g.position.y = g.scale.y * .4; food.append({"n": g, "p": g.position, "g": g.scale.x * .85, "h": g.scale.x * .5})
	ball.position = Vector3(0, r, -246); _collect(); total = food.size(); phase = 1
	hud.emit("WASD para rodar. Cómetelo todo")
func _collect() -> void:
	var city: City = main.city; var src: Array = city.get_children() + (main.fab.root.get_children() if main.fab.root else []) + main.secrets.get_children() + main.games.get_children() + main.bots.get_children()
	for n in main.field.hidden: src.append(n.n)
	for n in src:
		if not n is Node3D or n is StaticBody3D or n is Light3D or n is WorldEnvironment or not n.visible: continue
		if n is MultiMeshInstance3D: continue
		var bb := AABB(); var first := true; var ms: Array = n.find_children("*", "MeshInstance3D", true, false); if n is MeshInstance3D: ms.append(n)
		for m in ms:
			if m.mesh == null or m.mesh is PlaneMesh and m.mesh.size.x > 3: continue
			var b: AABB = m.global_transform * m.mesh.get_aabb(); bb = b if first else bb.merge(b); first = false
		if first or bb.size.x > 130 or bb.position.y > 60: continue
		var g := pow(maxf(.05, bb.size.x) * maxf(.05, bb.size.y) * maxf(.05, bb.size.z), 1.0 / 3.0); food.append({"n": n, "p": bb.get_center(), "g": g, "h": maxf(bb.size.x, bb.size.z) * .5})
	for q in city.get_children(): if q is MultiMeshInstance3D and q.material_override == city.leaf: clump_mm = q.multimesh
	for i in city.clumps.size(): var c: Transform3D = city.clumps[i]; food.append({"c": i, "p": c.origin, "g": c.basis.get_scale().x * 1.2, "h": c.basis.get_scale().x})
func _unhandled_input(e: InputEvent) -> void:
	if main.ui.touch: return
	if phase == 1 and e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or e.button_mask != 0): yaw -= e.relative.x * .0025 * G.sens; pitch = clampf(pitch - e.relative.y * .0015, -.7, .1)
	elif phase == 1 and e is InputEventMouseButton and e.pressed and not main.ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _process(d: float) -> void:
	d = minf(d, .05); t += d
	if phase == 1: _roll(d)
	elif phase == 2: _space(d)
func _roll(d: float) -> void:
	var iv: Vector2 = main.player.move_in
	iv.x += float(Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)); iv.y += float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP))
	var w := Vector3(iv.x, 0, iv.y).limit_length(1).rotated(Vector3.UP, yaw) * (7.0 + r * 1.5); vel = vel.lerp(w, 1.0 - exp(-d * 2.6)); var p := ball.position + vel * d
	p.x = clampf(p.x, -62, 62); p.z = clampf(p.z, -300, 42); ball.position = Vector3(p.x, r * .97, p.z); ball.scale = Vector3.ONE * r
	if vel.length() > .1: spin.global_rotate(Vector3(vel.z, 0, -vel.x).normalized(), vel.length() * d / r); face.rotation.y = lerp_angle(face.rotation.y, atan2(-vel.x, -vel.z), d * 5)
	chomp = maxf(0, chomp - d * 4); face.get_child(4).scale = Vector3(1.3, .5 + chomp * 1.1, .5)
	var eaten := 0
	for i in range(food.size() - 1, -1, -1):
		var f: Dictionary = food[i]; var ds := Vector2(f.p.x - p.x, f.p.z - p.z).length()
		if ds > r * 1.02 + minf(f.h, r * .6) or f.p.y - f.g * .5 > r * 2.3: continue
		if f.g > r * 1.55: # aún no te cabe: rebota
			if f.has("n") and ds < r + f.h * .5 and f.g > r * 2.2: vel -= vel * d * 2.0
			continue
		eaten += 1; r = pow(pow(r, 3) + pow(f.g * .78, 3) * .32, 1.0 / 3.0); _stick(f); food.remove_at(i)
		if eaten > 14: break
	r += d * (.03 + r * .004)
	if eaten > 0: chomp = 1.0; Sfx.play("stick", -5.0, clampf(1.6 - r * .03, .5, 1.6), 50); if r > 8: Sfx.play("boom", -14.0, 1.3, 260)
	for k in TALK: if r > k[0] and not said.has(k[0]): said[k[0]] = true; line.emit(k[1])
	hud.emit("La bola mide %d m   ·   %d %% del barrio dentro" % [int(r * 2), int(100.0 * (1.0 - float(food.size()) / total))])
	var o := Vector3(0, 0, 1).rotated(Vector3.RIGHT, pitch).rotated(Vector3.UP, yaw) * (r * 3.6 + 4.5); var tg := ball.position + Vector3(0, r * .7, 0) + o; tg.y = maxf(tg.y, .6); cam.position = cam.position.lerp(tg, 1.0 - exp(-d * 6)) if t > .1 else tg; cam.look_at(ball.position + Vector3(0, r * .55, 0))
	if (r > 36 or float(food.size()) / total < .10 or t > 170) and phase == 1: _go_space()
func _stick(f: Dictionary) -> void:
	if f.has("c"):
		var o: Transform3D = main.city.clumps[f.c]; clump_mm.set_instance_transform(f.c, Transform3D(Basis().scaled(Vector3.ZERO), o.origin))
		if randf() < .25: var b := M.add(spin, M.sph(1, 10), main.city.leaf); b.position = (spin.global_transform.affine_inverse() * f.p).normalized() * .96; b.scale = Vector3.ONE * clampf(f.g / r, .05, .3); stuck.append(b)
	else:
		var n: Node3D = f.n; var s: float = f.g / r; var gp := n.global_position; n.reparent(spin, true); n.set_process(false)
		var dir := (spin.global_transform.affine_inverse() * f.p as Vector3).normalized(); var off: Vector3 = n.position - spin.global_transform.affine_inverse() * f.p; n.position = dir * .92 + off.limit_length(.5); stuck.append(n)
		if s < .03: n.visible = false
	while stuck.size() > 110: var q = stuck.pop_front(); if is_instance_valid(q): q.queue_free()

# ---------- el espacio ----------
func _planet(c1: Color, c2: Color, rad: float, p: Vector3, water := false) -> Node3D:
	var n := Node3D.new(); space.add_child(n); n.position = p; var m := ShaderMaterial.new(); m.shader = load("res://planet.gdshader"); m.set_shader_parameter("a", c1); m.set_shader_parameter("b", c2); m.set_shader_parameter("land", 1.0 if water else 0.0); M.add(n, M.sph(1.0, 48), m, Vector3.ZERO, Vector3.ZERO, Vector3.ONE * rad); planets.append({"n": n, "r": rad, "at": 0.0}); return n
func _go_space() -> void:
	phase = 2; t = 0.0; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE; Sfx.play("stage", -2.0, .7); hud.emit("")
	main.city.visible = false; main.field.visible = false; main.fab.visible = false; main.games.visible = false; main.secrets.visible = false; main.bots.visible = false; main.foes.visible = false; main.player.visible = false
	var e: Environment = main.city.env; e.background_mode = Environment.BG_COLOR; e.background_color = Color("05030f"); amb = e.ambient_light_energy; e.fog_enabled = false; e.ambient_light_energy = .45
	space = Node3D.new(); add_child(space); var st := MultiMesh.new(); st.transform_format = MultiMesh.TRANSFORM_3D; st.mesh = M.sph(1, 6); st.instance_count = 500
	for i in 500: st.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * randf_range(.4, 1.5)), Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)).normalized() * 700))
	var si := MultiMeshInstance3D.new(); si.multimesh = st; si.material_override = M.mat(Color("fff6e0"), .5, 0, 3.0); space.add_child(si)
	_planet(Color("2f7fd8"), Color("4fae4a"), 10.0, Vector3(0, 0, 0), true); _planet(Color("d8d4cc"), Color("a9a49c"), 3.0, Vector3(24, 6, -4)); _planet(Color("e0793f"), Color("b0522a"), 6.0, Vector3(52, -4, 6)); var s := _planet(Color("f0d59a"), Color("d0a45e"), 13.0, Vector3(92, 8, -8)); M.add(s, M.tor(17, 24), M.mat(Color("e8c68a"), .7), Vector3.ZERO, Vector3(18, 0, 12), Vector3(1, .06, 1)); var sun := _planet(Color("ffd23f"), Color("ff9a2f"), 30.0, Vector3(165, 0, 0)); M.add(sun, M.sph(33, 32), M.mat(Color(1, .7, .2, .25), .5, 0, 2.0))
	ball.reparent(space); ball.position = Vector3(-24, 0, 0); r = 5.0; ball.scale = Vector3.ONE * r; face.rotation.y = -PI / 2; spin.rotation = Vector3.ZERO; line.emit("El barrio ya no está. Al final de la calle hay una cosa azul. También cabe.")
const SAY := ["Se ha comido el mundo. Sabía a mar y a pan.", "La Luna, de postre.", "Marte picaba un poco.", "Saturno, con aro y todo.", "Y el Sol. Ahora está todo a oscuras y huele a fresa."]
var idx := 0
var hold := 0.0
func _space(d: float) -> void:
	spin.rotate_z(-d * 1.1); chomp = maxf(0, chomp - d * 1.6); face.get_child(4).scale = Vector3(1.3, .5 + chomp * 1.4, .5); ball.scale = ball.scale.lerp(Vector3.ONE * r, 1.0 - exp(-d * 3))
	for p in planets: p.n.rotate_y(d * .25)
	if idx < planets.size():
		var q: Dictionary = planets[idx]; var gap: float = q.n.position.x - ball.position.x - (ball.scale.x + q.r) * .82
		if t > 2.0 and hold <= 0: ball.position.x += maxf(1.2, gap * 1.1 + 2.0) * d; ball.position.y = lerpf(ball.position.y, q.n.position.y, d); chomp = maxf(chomp, clampf(1.0 - gap / 12.0, 0, 1) if gap < 12 else 0.0)
		hold -= d
		if gap < .4:
			r = pow(pow(r, 3) + pow(q.r, 3), 1.0 / 3.0) * 1.12; var n: Node3D = q.n; n.reparent(spin, true); var tw := create_tween(); tw.tween_property(n, "position", n.position.normalized() * .82, .7); tw.parallel().tween_property(n, "scale", Vector3.ONE * .62 / r, .7)
			line.emit(SAY[idx]); Sfx.play("boom", -2.0, .6, 0); Sfx.play("gold", -8.0, .7, 0); chomp = 1.0; idx += 1; hold = 2.3
			if idx == planets.size(): t = 100.0
	elif t > 104.0: phase = 3; done.emit()
	var ds := ball.scale.x * 3.0 + 9.0; var tg := ball.position + Vector3(ball.scale.x * .7 + 3, ds * .34, ds); cam.position = cam.position.lerp(tg, 1.0 - exp(-d * 2.2)) if t > .1 else tg; cam.look_at(ball.position + Vector3(ball.scale.x * .7 + 2, 0, 0))
