extends Node3D
var city: City
var field: Field
var player: Player
var bots: Bots
var ui: UI
var foes: Enemies
var fab: Factory
var story: Story
var games: Games
var secrets: Secrets
var bld: Build
var konami := 0
var disco := 0.0
var sell_acc := 0.0
var end_i := -1
var end_root: Node3D
var end_spat: Node3D
var remate := []
var dron: Node3D
var dron_t := 6.0
var got_n := 0
var got_t := 0.0
var got_p := Vector3.ZERO

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	seed(4)
	city = City.new(); add_child(city); city.build()
	field = Field.new(); add_child(field); field.build()
	player = Player.new(); player.field = field; player.position = Vector3(0, .1, 10.6); add_child(player)
	bots = Bots.new(); bots.field = field; bots.machines = city.machines; add_child(bots)
	fab = Factory.new(); fab.field = field; fab.player = player; fab.city = city; add_child(fab); bots.fab = fab; player.fab = fab
	secrets = Secrets.new(); secrets.player = player; add_child(secrets); secrets.build(); player.secrets = secrets
	story = Story.new(); story.field = field; story.fab = fab; add_child(story); fab.story = story
	games = Games.new(); games.player = player; add_child(games); games.build()
	bld = Build.new(); bld.player = player; bld.fab = fab; bld.field = field; add_child(bld)
	foes = Enemies.new(); foes.field = field; foes.player = player; add_child(foes); player.foes = foes
	ui = UI.new(); add_child(ui); ui.player = player; ui.fab = fab; ui.story = story; ui.games = games; ui.secrets = secrets; ui.build_m = bld; ui.build(); story.ui = ui; games.ui = ui; bld.ui = ui; fab.foes = foes; story.start()
	if ui.touch: # móviles: menos carga
		field.near = field.far; city.sun.shadow_enabled = false; city.env.glow_enabled = false; get_viewport().msaa_3d = Viewport.MSAA_DISABLED; get_viewport().scaling_3d_scale = .75
	for k in G.zone: city.open_gate(k, true)
	for z in G.nz: remate.append(z < G.zone or (field.ready_z(z) and field.remaining(z) == 0)) # partidas viejas: lo ya abierto cuenta como hecho
	_clean_old()
	player.found.connect(_found)
	secrets.found.connect(func(id, n):
		ui.toast("Rareza: %s (%d de %d). Te pagan un 3 %% más" % [n, G.eggs.size(), Secrets.E.size()], Color("ffd23f")); ui.toast_t = 5.0; Sfx.play("gold", -2.0, .8); _confetti(player.global_position); ui.queue.append(["student", "Brais", secrets.line(id)])
		if G.eggs.size() == Secrets.E.size(): ui.queue.append(["old-man", "Evaristo, el conserje", "Las tienes todas. Ahora tus herramientas son de oro. Más o menos."]); player.set_tool())
	games.ended.connect(func(_id, s, v, r): ui.toast("%d puntos  +%s%s" % [s, G.eur(v), "  ¡Récord!" if r else ""], Color("ffd23f")); ui.toast_t = 4.5; Sfx.play("stage", -5.0); if r and s > 0: _confetti(player.global_position))
	ui.interact.connect(_interact); ui.choice.connect(_choice)
	fab.broke.connect(func(n): ui.toast("Avería: %s" % n, Color("ff7a6b")); Sfx.play("ice", -9.0, .6); G.tell("averia"))
	fab.fixed.connect(func(n): ui.toast("%s arreglada. Va un 50 %% más rápida un minuto" % n, Color("7dffd9")); Sfx.play("gold", -7.0, .9))
	fab.sold.connect(func(v, p): ui.pop(p + Vector3.UP * 3.4, "+" + G.eur(v), Color("ffd23f"), 24); Sfx.play("coin", -17.0, .9, 300))
	foes.wave.connect(func(_n): ui.toast("¡Chicles malos!", Color("b6ff3f")); ui.toast_t = 3.0; Sfx.play("stage", -5.0, .55); G.tell("malos"))
	foes.killed.connect(func(v, p): ui.pop(p, "+" + G.eur(v), Color("b6ff3f"), 26))
	foes.hurt.connect(func(_n):
		var n := int(G.bag * .10 * (1.0 - .15 * G.ups.armor)); if G.bag > 0: G.bag_value -= G.bag_value * n / G.bag; G.bag -= n
		ui.add_splat(); Sfx.play("stick", 0.0, .5, 0); ui.toast("¡Pringado! -%d de la mochila" % n if n > 0 else "¡Pringado!", Color("b6ff3f")))
	foes.stuck.connect(func(): ui.toast("¡Te han pegado al suelo!", Color("ff5a4f")); for i in 3: ui.add_splat())
	G.happy_hour.connect(func(): ui.toast("¡La Rechicladora paga DOBLE un minuto!", Color("7dffd9")); ui.toast_t = 4.0; Sfx.play("gold", -4.0))
	player.big.connect(func(v, p): ui.pop(p + Vector3.UP * 1.5, "¡PEGOTÓN! +" + G.eur(v), Color("ffd23f"), 44); Sfx.play("gold", -2.0); _confetti(p))
	field.ensure(G.zone + 1)
	randomize()
	player.toast.connect(ui.toast)
	player.got.connect(func(n, p, g):
		got_n += n; got_p = p
		if g > 0: ui.pop(p + Vector3.UP, "¡CHICLE DE ORO!", Color("ffd23f"), 44); Sfx.play("gold", -3.0))
	bots.sold.connect(func(v, p): ui.pop(p + Vector3.UP * 3, "+" + G.eur(v), Color("7dffd9"), 20))
	ui.play.connect(_on_play)
	ui.quality.connect(city.quality); city.quality()
	ui.shop_toggled.connect(func(o): _active(not o))
	ui.end_next.connect(_end_step); ui.pause.connect(_back)
	Net.main = self
	if G.guest: player.position.x = [1.8, -1.8, 3.4][randi() % 3]
	if args.has("--red") and not get_tree().root.has_node("red"): get_tree().root.add_child.call_deferred(load("res://red.gd").new())
	ui.show_menu(true); player.yaw = .0; player.pitch = -.12
	if args.has("--shot"): _shot(args)
	if args.has("--rueda"): add_child(load("res://rueda.gd").new())
	if args.has("--trepa"): add_child(load("res://trepa.gd").new())
	if args.has("--auto"): add_child(load("res://auto.gd").new())

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_CLOSE_REQUEST and ui:
		G.save_game(); Radio.off()
		if Time.get_ticks_msec() < 20000 and not OS.has_feature("web"): OS.kill(OS.get_process_id()) # recién abierto aún compila shaders y Godot puede tardar en cerrar
		else: get_tree().quit()
var first_play := true
func _on_play() -> void:
	_active(true); G.tell("inicio")
	if not first_play: return
	first_play = false
	if G.zone == G.nz - 1 and not remate.has(false): get_tree().create_timer(1.0).timeout.connect(_ending); return # ya estaba todo limpio: al final
	if G.played > 60: ui.queue.append(["student", "Brais", "Te habías quedado en: %s, al %d %%. %s" % [Data.ZONES[G.zone][0].to_lower(), int(G.clean(G.zone) * 100), ("Lo siguiente: " + story.text().to_lower() + ".") if story.text() != "" else "Límpialo todo y verás el final."]])
var goal_t := 0.0
func _goal(d: float) -> void: # qué hacer ahora, siempre a la vista
	goal_t -= d
	if goal_t > 0: return
	goal_t = .4; var z := -1
	for k in G.zone + 1: if not remate[k]: z = k; break
	if z < 0: ui.goal = ""; return
	var n: String = Data.ZONES[z][0].to_lower(); var r: Rect2 = Data.ZONES[z][1]; var pp := player.global_position
	if not r.grow(2.0).has_point(Vector2(pp.x, pp.z)):
		var e := Vector3(0, 15, r.end.y - 1.0 if pp.z > r.end.y else r.position.y + 1.0); ui.goal = "Ve a: %s. Está a %d m, donde la columna de luz" % [n, int(Vector2(pp.x - e.x, pp.z - e.z).length())]; pillar.global_position = e
	elif field.searching(z): ui.goal = "Busca los %d que se esconden. Fíate del termómetro" % field.remaining(z)
	elif G.bag >= G.cap(): ui.goal = "Mochila llena: vacíala en la Rechicladora"
	else: ui.goal = "Limpia %s: %d %%%s" % [n, int(G.clean(z) * 100), "" if z < G.nz - 1 else ". Es la última zona: después viene el final"]
func _active(o: bool) -> void:
	player.active = o; player.fire = false; player.touch_use = false; player.move_in = Vector2.ZERO
	if ui.touch: ui.release()
	if not ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if o else Input.MOUSE_MODE_VISIBLE
func _near() -> String:
	var p := player.global_position
	if games.cur != "" or bld.on: return ""
	var g := games.near(p)
	if g != "": return g
	if p.distance_to(city.evaristo.position) < 2.4: return "evaristo"
	if p.distance_to(city.brais.position) < 2.4: return "brais"
	return ""
func _interact() -> void:
	if not player.active: return
	var n := _near()
	match n:
		"": return
		"evaristo":
			ui.queue.clear(); ui.queue.append(["old-man", "Evaristo, el conserje", Data.TALK[G.talks % Data.TALK.size()]]); ui._next(); G.talks += 1
			if G.talks == 10: G.money += 300.0 * Data.ZONES[G.zone][3]; ui.toast("Evaristo te da propina para que le dejes en paz", Color("ffd23f"))
		"brais": ui.queue.clear(); ui.queue.append(["student", "Brais", _tip()]); ui._next()
		_: games.start(n)
func _tip() -> String:
	for e in Secrets.E: if not G.eggs.has(e[0]) and Data.ZONES[clampi(Secrets.E.find(e) - 1, 0, 5)] and clampi(Secrets.E.find(e) - 1, 0, 5) <= G.zone and randf() < .4: return "Dicen que hay algo raro en: %s. Mira por arriba y por las esquinas." % Data.ZONES[clampi(Secrets.E.find(e) - 1, 0, 5)][0].to_lower()
	var t := story.text(); return ["Lo siguiente: " + t.to_lower() + ".", "Si la empaquetadora va saturada, mejórala o pon otra en paralelo.", "Los minijuegos pagan bien. Y Evaristo tiene el récord de topos.", "Pon torretas cerca de donde trabajas. Mojan a los malos."][0 if t != "" and randf() < .6 else randi_range(1, 3)]
func _back() -> void:
	if games.cur != "": games.stop()
	elif bld.on: bld.toggle(false)
	elif ui.radio.visible: ui.open_radio(false)
	elif ui.shop.visible: ui.open_shop(false)
	else: _pause()
func _pause() -> void:
	bld.toggle(false)
	ui.open_shop(false); ui.open_radio(false); ui.show_menu(true); _active(false); G.save_game()

var _was_cap := false
func _unhandled_input(e: InputEvent) -> void:
	if end_i >= 0 or ui.menu.visible: return
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E, KEY_TAB: ui.open_shop(not ui.shop.visible)
			KEY_ESCAPE: _back()
			KEY_V: player.toggle_view()
			KEY_R: ui.open_radio(not ui.radio.visible)
			KEY_B: if player.active and games.cur == "": bld.toggle(not bld.on)
			KEY_F: _interact()
			KEY_Q: if not (bld.on and bld.cancel()): ui._next()
		if bld.on:
			match e.physical_keycode:
				KEY_U: bld.do_up()
				KEY_X, KEY_DELETE: bld.do_sell()
				KEY_G: bld.do_sell(false)
				KEY_M: bld.do_auto()
		var seq := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]
		konami = konami + 1 if e.physical_keycode == seq[konami] else (1 if e.physical_keycode == KEY_UP else 0)
		if konami == seq.size(): konami = 0; bld.toggle(false); disco = 30.0; Sfx.music.stop(); ui.tune("pachanga"); ui.toast("¡La alarma de Evaristo es una verbena!", Color("ff5fa2")); ui.toast_t = 4.0
		var n: int = e.physical_keycode - KEY_1
		if n >= 0 and n < 8:
			if bld.on: bld.choose(([""] + Factory.ORDER)[n])
			else: G.set_tool(n)
	if not player.active or ui.touch: return
	if e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or e.button_mask != 0): player.look(e.relative)
	elif e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if e.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			player.fire = e.pressed
			if bld.on and e.pressed: bld.click()
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed and bld.on: bld.cancel()
		elif e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: G.set_tool(posmod(G.tool + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), G.owned))

func _process(d: float) -> void:
	field.gmat.set_shader_parameter("pl", player.global_position)
	if end_i >= 0: _end_anim(d); return
	got_t -= d
	if got_n > 0 and got_t <= 0: got_t = .22; ui.pop(got_p + Vector3.UP * .5, "+%d" % got_n, Color.WHITE, 24 + mini(20, got_n / 4)); got_n = 0
	for m in city.machines: m.get_node("p").text = G.dots(G.bag)
	# vender
	var nb: Array = fab.near_belt(player.global_position) if fab.working() else [99.0, 0.0, -1]
	if G.bag > 0 and nb[0] < 2.4 and not player.gaming:
		sell_acc += d * maxf(24.0, G.cap() / .9); var n := mini(G.bag, int(sell_acc))
		if n >= mini(G.bag, maxi(3, G.cap() / 12)):
			sell_acc -= n; var v: float = G.bag_value * n / G.bag; G.bag_value -= v; G.bag -= n; fab.drop(player.global_position + Vector3(0, 1.2, 0), n, v, nb); Net.drop(player.global_position + Vector3(0, 1.2, 0), n, v); Sfx.play("stick", -10.0, 1.3)
			if G.bag == 0: G.bag_value = 0; ui.toast("A la cinta", Color("7dffd9")); G.tell("venta")
	elif G.bag > 0 and not player.gaming:
		for m in city.machines:
			if Vector2(player.global_position.x - m.global_position.x, player.global_position.z - m.global_position.z).length() < 3.5:
				sell_acc += d * maxf(18.0, G.cap() / 1.1); var n := mini(G.bag, int(sell_acc)); sell_acc -= n
				if n > 0:
					var v: float = G.bag_value * n / G.bag; G.bag_value -= v; G.bag -= n; G.money += v * G.price()
					for i in mini(n, 3): field.launch(player.global_position + Vector3(0, 1.1, 0), m, Vector3(0, 2.4, 0), Data.GUM[randi() % 8], Vector3.INF, .5)
					Sfx.play("coin", -13.0, 1.0 + randf() * .3, 70)
					if G.bag == 0: G.bag_value = 0; ui.toast("Vendido", Color("7dffd9")); G.tell("venta"); G.changed.emit()
				break
	else: sell_acc = 0
	_drone(d)
	# zonas
	field.ensure(G.zone + 1)
	_search(d); _goal(d)
	var nr := _near(); ui.prompt_t = "" if nr == "" else ({"evaristo": "Hablar con Evaristo", "brais": "Hablar con Brais"}.get(nr, "Jugar: " + Games.DEF.get(nr, [0, ""])[1]))
	if disco > 0: disco -= d; var h := fmod(disco * .8, 1.0); city.sun.light_color = Color.from_hsv(h, .55, 1.0) if disco > 0 else Color("fff0d2")
	for z in G.zone + 1:
		if not G.guest and not remate[z] and field.ready_z(z) and field.remaining(z) == 0: _finish(z)
	if G.gums_left() <= 500000: G.tell("medio")
	for k in G.nz - 1:
		if not city.gates[k].open: city.gates[k].n.get_node("l").text = "%d %% limpio" % (int(G.clean(k) * 100) if not field.searching(k) else 99)

func _drone(d: float) -> void:
	if G.ups.dron < 1: return
	if dron == null:
		dron = Node3D.new(); add_child(dron); dron.global_position = player.global_position + Vector3(0, 6, 0); var w := M.mat(Color("fff3e0"), .35); var k := M.mat(Color("2c2140"), .4)
		M.add(dron, M.rbox(Vector3(.44, .20, .44), .09), w); M.add(dron, M.rbox(Vector3(.30, .12, .05), .02), k, Vector3(0, .02, -.21)); M.add(dron, M.rbox(Vector3(.34, .26, .34), .06), M.mat(Color("ff5fa2"), .4), Vector3(0, -.25, 0))
		for s in [-1, 1]: M.add(dron, M.sph(.03), M.mat(Color("7dffd9"), .3, 0, 2), Vector3(.07 * s, .02, -.24))
		for i in 4: var p := Vector3(.36, .08, 0).rotated(Vector3.UP, PI / 4 + i * PI / 2); M.add(dron, M.cyl(.02, .02, .40, 8), k, p * .6, Vector3(0, rad_to_deg(-atan2(p.z, p.x)), 90)); M.add(dron, M.cyl(.19, .19, .012, 20), M.mat(Color(.6, .9, 1, .45), .3), p + Vector3.UP * .06); M.add(dron, M.tor(.18, .205), M.mat(Color("ff8a1f"), .4), p + Vector3.UP * .05)
	var t := Time.get_ticks_msec() * .001; var g := player.global_position + Vector3(-1.75, 1.75 + sin(t * 2.2) * .12, -3.5).rotated(Vector3.UP, player.yaw)
	dron.global_position = dron.global_position.lerp(g, 1.0 - exp(-d * 2.5)); dron.rotation = Vector3(.1, player.yaw + PI + .4, sin(t * 3) * .06)
	dron_t -= d
	if dron_t <= 0 and G.bag > G.cap() * .3:
		dron_t = 26.0 - 3.5 * G.ups.dron; var v: float = G.bag_value * G.price() * .85; G.money += v; ui.pop(dron.global_position, "+" + G.eur(v), Color("7dffd9"), 26); Sfx.play("coin", -8.0)
		for i in 16: field.launch(player.global_position + Vector3.UP, dron, Vector3(0, -.2, 0), Data.GUM[randi() % 8])
		G.bag = 0; G.bag_value = 0

func _clean_old() -> void: # en zonas ya superadas no queda nada pendiente
	for z in G.zone:
		if not field.ready_z(z): continue
		if G.left[z] > 0: field.scrape(Vector3(0, 0, Data.ZONES[z][1].get_center().y), 60, 99999, null)
		for h in field.hidden.filter(func(x): return x.z == z): field.hidden.erase(h); h.n.queue_free()
		for b in field.boss: if b.z == z and b.hp > 0: b.hp = 0; b.n.queue_free()
	field.count_hidden()
var seek_t := 0.0
var pillar: MeshInstance3D
func _found(z: int, p: Vector3) -> void:
	seek_t = 0.0; var v: float = Data.ZONES[z][3] * 40.0 * G.price(); G.money += v
	ui.pop(p, "¡Pillado! +" + G.eur(v), Color("ffd23f"), 34); Sfx.play("gold", -7.0, 1.3)
func _search(d: float) -> void:
	var z := -1
	for k in G.zone + 1: if not remate[k] and field.searching(k): z = k; break
	ui.seek = z
	if pillar == null:
		pillar = M.add(self, M.cyl(.35, .35, 30, 16), M.mat(Color(1, .85, .3, .32), .5, 0, 1.2)); pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pillar.visible = ui.goal.begins_with("Ve a")
	if z < 0: seek_t = 0; return
	G.tell("buscar"); var n := field.remaining(z); var c := field.closest_left(z, player.global_position)
	if n != ui.seek_n: seek_t = 0.0
	ui.seek_n = n; ui.seek_d = player.global_position.distance_to(Vector3(c.x, player.global_position.y, c.z)); seek_t += d
	if seek_t > 45.0 and not pillar.visible: pillar.visible = true; pillar.global_position = Vector3(c.x, 15, c.z) # pista si te atascas

func finish_remote(z: int) -> void: _finish(z)
func _finish(z: int) -> void:
	remate[z] = true
	var v: float = Data.ZONES[z][3] * 400.0 * G.price(); if not G.guest: G.money += v
	Sfx.play("stage", -3.0); ui.toast("%s, como los chorros del oro. +%s" % [Data.ZONES[z][0], G.eur(v)], Color("7dffd9")); ui.toast_t = 5.0; _confetti(player.global_position)
	if z < G.nz - 1:
		G.zone = maxi(G.zone, z + 1); field.ensure(z + 1); field.ensure(z + 2); city.open_gate(z); city.npcs(); G.tell("zona%d" % (z + 1))
	G.save_game()
	if z == G.nz - 1: get_tree().create_timer(3.5).timeout.connect(_ending)
func _confetti(p: Vector3) -> void:
	for c in [Color("ff5fa2"), Color("ffd23f"), Color("3fd6ae"), Color("5ab4ff")]:
		var q := CPUParticles3D.new(); q.mesh = M.rbox(Vector3(.09, .02, .14), .008, 2); q.material_override = M.mat(c, .5, 0, .3); q.amount = 60; q.one_shot = true; q.explosiveness = .9; q.lifetime = 3.2; q.direction = Vector3.UP; q.spread = 55; q.initial_velocity_min = 6; q.initial_velocity_max = 12; q.gravity = Vector3(0, -6, 0); q.angular_velocity_max = 500; q.damping_max = 2
		add_child(q); q.global_position = p + Vector3(randf_range(-2, 2), .5, randf_range(-3, 0)); q.emitting = true; get_tree().create_timer(4).timeout.connect(q.queue_free)

# ---------- final: el barrio está debajo de un pupitre ----------
func _ending() -> void:
	if end_i >= 0: return
	end_i = 0; _active(false); player.global_position = Vector3(4.5, .1, 3); player.velocity = Vector3.ZERO; player.yaw = .3; player.third = false; player._view(); player.vm_root.visible = false; player.ring.visible = false; Sfx.motor(false, 9.0); ui.ending(); ui.end_l.text = Data.ENDING[0]
	end_root = Node3D.new(); add_child(end_root); end_root.position = player.global_position + Vector3(0, 95, 0)
	var w := [M.mat(Color("a8683a"), .8), M.mat(Color("935629"), .8), M.mat(Color("b57542"), .8)]
	for i in 15: M.add(end_root, M.rbox(Vector3(260, 6, 15.6), .6, 2), w[i % 3], Vector3(0, 0, (i - 7) * 16))
	var bl := M.blob(26, 13, 3)
	for i in 22:
		var g := MeshInstance3D.new(); g.mesh = bl; g.material_override = M.mat(Data.GUM[(i * 5) % 8], .3); var a := i * 2.4; var r := 16 + i * 4.2; g.position = Vector3(cos(a) * r, -3, sin(a) * r); g.rotation_degrees = Vector3(180, i * 40, 0); g.scale = Vector3.ONE * randf_range(5, 9); end_root.add_child(g)
	end_spat = Tools.make(1, false); end_root.add_child(end_spat); end_spat.scale = Vector3.ONE * 120; end_spat.position = Vector3(150, -16, 40); end_spat.rotation_degrees = Vector3(6, 60, 10); end_spat.visible = false
	end_root.visible = false
var end_path := []
func _end_step() -> void:
	if ui.end_c: _choice(0); return
	end_i += 1; Sfx.play("click"); var n := Data.ENDING.size()
	if end_i < n:
		ui.end_l.text = Data.ENDING[end_i]
		if end_i == 1: end_root.visible = true; Sfx.play("stage", -4.0, .7)
		if end_i == 3: end_spat.visible = true; Sfx.play("boom", -3.0, .5)
	elif end_path.is_empty(): ui.end_l.text = "Tienes la última caja en las manos."; ui.ask(Data.CHOICE[0], Data.CHOICE[1], Data.CHOICE[2])
	elif end_i - n - 1 < end_path.size():
		var k := end_i - n - 1; ui.end_l.text = end_path[k]
		if end_path == Data.END_BOLA and k == 4: end_spat.visible = true; Sfx.play("boom", -3.0, .5)
		if end_path == Data.END_NOTE and k == 3: end_root.visible = false; _confetti(player.global_position); Sfx.play("gold", -2.0); city.env.ambient_light_color = Color("b9d4ff")
		if k == end_path.size() - 1: ui.end_b.text = "Otro barrio (te pagan el doble)"
	elif G.guest: ui.toast("Otro barrio lo empieza quien abrió la sala", Color("ffd23f")); ui.end_l.text = "Espera a que tu colega empiece otro barrio."
	else: G.restart(); get_tree().reload_current_scene(); Net.resync()
var bola: Bola
var bola_t := 0.0
func _bola() -> void:
	G.endings["bola"] = true; G.save_game(); ui.ask_done("Seguir"); ui.bola_ui(true); end_root.visible = false; ui.end_l.text = "Un millón de chicles. Una bola."; bola_t = 5.0; if pillar: pillar.visible = false
	city.env.ambient_light_color = Color("b9d4ff"); player.visible = false
	bola = Bola.new(); ui.bola = bola; bola.main = self; add_child(bola)
	bola.line.connect(func(x): ui.end_l.text = x; bola_t = 5.5); bola.hud.connect(func(x): ui.bola_l.text = x); bola.done.connect(_bola_end); bola.start()
	if not ui.touch: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
func _bola_end() -> void:
	end_path = Data.END_BOLA; end_i = Data.ENDING.size(); ui.bola_ui(false); player.cam.current = true; bola.space.visible = false; end_root.visible = true; end_spat.visible = false; player.pitch = 1.32; player.visible = true
	var b := bola.ball; b.reparent(end_root); b.position = Vector3(6, -17, -26); b.rotation = Vector3(PI / 2, 0, 0); b.scale = Vector3.ONE * 14; bola.face.rotation = Vector3.ZERO; city.env.background_color = Color("140a20"); city.env.ambient_light_energy = bola.amb; _end_step()
func _choice(i: int) -> void:
	if i == 2: _bola(); return
	end_path = [Data.END_SELL, Data.END_NOTE][i]; G.endings[["vender", "nota"][i]] = true; ui.ask_done("Seguir"); end_i = Data.ENDING.size(); _end_step(); G.save_game()
func _end_anim(d: float) -> void:
	if bola and bola.phase in [1, 2]:
		bola_t -= d
		if bola_t < 0: ui.end_l.text = ""
		return
	var up := 1.32 if end_i >= 1 else 0.1
	player.pitch = lerpf(player.pitch, up, 1.0 - exp(-d * 1.6))
	if end_i >= 1:
		city.env.ambient_light_color = city.env.ambient_light_color.lerp(Color("ffd9b0"), d); city.env.fog_depth_end = 900
	if end_i >= 3: end_spat.position = end_spat.position.lerp(Vector3(42, -15, 8), 1.0 - exp(-d * .7))

# ---------- capturas de prueba ----------
func _go(z: int, tl: int, p: Vector3) -> void:
	G.zone = z
	for k in z: city.open_gate(k, true)
	for k in z + 1:
		if not field.ready_z(k): field._zone(k, false)
	G.owned = tl + 1; G.set_tool(tl); G.ups.cap = 6 + z; G.ups.pow = 4 * z; G.ups.bots = z * 2; G.ups.bpow = z * 2; G.ups.dron = 1 if z > 2 else 0; G.money = pow(12, z) * 90; player.position = p
func _fabt() -> void:
	_go(2, 4, Vector3(0, .1, -70)); G.belt_m = 200; G.ups.cpow = 6; G.ups.cart = 1; G.ups.mech = 1; G.said["belt"] = true; G.said["construir"] = true
	for k in ["crane", "crane", "crane", "ball", "flav", "pack", "gun", "flam", "flam"]: G.store.append(fab._new(k, 5000.0))
	fab._rebuild(); fab.auto_build()
func _clear(c: Vector3, r: float) -> void: field.scrape(c, r, 99999, null)
func _shot(a: PackedStringArray) -> void:
	var k := a[a.find("--shot") + 1]; var wait := 1.2
	G.played = 0
	if k != "menu": ui.show_menu(false); player.active = true; Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	match k:
		"manos": G.tell("inicio"); G.bag = 7; player.pitch = -.35; _clear(Vector3(0, 0, 8), .9); player.fire = true
		"espatula": G.owned = 2; G.set_tool(1); G.money = 96; G.bag = 14; G.ups.cap = 2; player.position = Vector3(1.5, .1, 4); player.yaw = .45; player.pitch = -.42; for i in 14: _clear(Vector3(1.5 - i * .1, 0, 5 - i * .33), .8)
		"aspira": _go(1, 4, Vector3(2, .1, -26)); player.yaw = -.35; player.pitch = -.30; player.fire = true; wait = 2.0; _clear(Vector3(1.5, 0, -24), 3); _clear(Vector3(7, 0, -35), 4)
		"vapor": _go(2, 3, Vector3(3, .1, -74)); player.yaw = .15; player.pitch = -.3; player.fire = true; wait = 1.5; _clear(Vector3(3, 0, -73), 3.4)
		"campo": _go(3, 5, Vector3(3, .1, -122)); player.yaw = .1; player.pitch = -.13; _clear(Vector3(3, 0, -124), 5); _clear(Vector3(0, 0, -137), 5)
		"rayo": _go(5, 7, Vector3(2, .1, -226)); player.yaw = .1; player.pitch = -.16; player.fire = true; _clear(Vector3(2, 0, -227), 4); G.happy = 44
		"rodillo": _go(4, 6, Vector3(-3, .1, -184)); player.yaw = .1; player.pitch = -.3; player.fire = true; player.move_in = Vector2(0, -1); wait = .6
		"pegoton": _go(1, 2, Vector3(0, .1, -20)); var b: Dictionary = field.boss.filter(func(x): return x.z == 1)[0]; b.hp *= .7; player.position = b.p + Vector3(0, .1, 3.3); player.yaw = 0; player.pitch = -.25; _clear(player.position, 1.8)
		"fuera": _go(1, 2, Vector3(3, .1, -28)); player.yaw = 2.6; player.pitch = -.25; player.toggle_view(); player.fire = true; _clear(Vector3(3, 0, -28), 2.6)
		"buscar": _clear(Vector3.ZERO, 40); G.owned = 2; G.set_tool(1); G.money = 210; player.position = Vector3(-6.8, .1, 8.3); player.yaw = .95; player.pitch = .02; G.alive[0][field.zones[0].nx * 20 + 30] = 1; G.left[0] = 1; for b in field.boss: if b.z == 0: b.hp = 0; b.n.queue_free()
		"malos": _go(1, 3, Vector3(2, .1, -26)); player.pitch = -.12; _clear(Vector3(2, 0, -28), 4.5); G.said["venta"] = true; foes.spawn(1, Vector3(.6, 0, -29)); foes.spawn(1, Vector3(3.6, 0, -29.6)); foes.spawn(1, Vector3(1.9, 0, -31.5)); foes.spit(Vector3(2, 2.5, -33)); ui.add_splat(); wait = 1.15
		"jefe": _go(2, 4, Vector3(0, .1, -70)); var b: Dictionary = field.boss.filter(func(x): return x.z == 2 and x.jefe)[0]; b.hp *= .8; player.position = b.p + Vector3(.6, .1, 5.4); player.pitch = -.05; _clear(b.p, 5.0); player.fire = true; wait = .7
		"fabrica": _fabt(); player.position = Vector3(0, .1, -70); player.yaw = .45; player.pitch = .0; _clear(Vector3(-3, 0, -82), 9); wait = 12.0
		"construir": _fabt(); player.position = Vector3(1, .1, -74); player.yaw = .7; player.pitch = -.12; _clear(Vector3(-2, 0, -80), 7); bld.toggle(true); bld.choose("crane"); wait = 5.0
		"mejorar": _fabt(); G.money = 9e5; for p in G.placed.duplicate(): if p.t == "pack": fab.upgrade(p); fab.upgrade(p); player.position = Vector3(-2.6, .1, -88.4); player.yaw = 1.57; player.pitch = -.32; _clear(player.position, 5); bld.toggle(true)
		"canasta": _clear(Vector3.ZERO, 30); games.start("canasta"); games.score = 9; player.fire = true; wait = 1.6
		"topos": _go(1, 1, Vector3(-12, .1, -30)); _clear(Vector3(-12, 0, -30), 5); games.start("topos"); games.score = 12; wait = 2.6
		"penaltis": _go(3, 1, Vector3(0, .1, -129)); _clear(Vector3(0, 0, -122), 9); games.start("penaltis"); games.score = 6; player.fire = true; wait = .75
		"pompa": _go(2, 1, Vector3(13, .1, -77)); _clear(Vector3(13, 0, -80), 5); games.start("pompa"); games.limit = 2.0; player.fire = true; wait = 2.2
		"rareza": _clear(Vector3(10, 0, -10), 3); player.position = Vector3(9.7, .1, -9.7); player.yaw = -.78; player.pitch = -.5
		"gente": G.zone = 1; city.open_gate(0, true); city.npcs(); player.position = Vector3(12.6, .1, -30.5); player.yaw = .42; player.pitch = -.1; _clear(Vector3(10.5, 0, -32.5), 4)
		"bola1": 
			G.zone = 5; for z in 6: field.ensure(z)
			for z in 6: for q in 40: _clear(Vector3(-20 + q % 5 * 10, 0, Data.ZONES[z][1].position.y + (q / 5) * 8), 9)
			_ending()
			while ui.end_c == null: _end_step()
			_choice(2); player.move_in = Vector2(0, -1); wait = 7.0
		"bola2": 
			G.zone = 5; for z in 6: field.ensure(z)
			for z in 6: for q in 40: _clear(Vector3(-20 + q % 5 * 10, 0, Data.ZONES[z][1].position.y + (q / 5) * 8), 9)
			_ending()
			while ui.end_c == null: _end_step()
			_choice(2); bola.r = 12.0; bola.ball.position.z = -120; player.move_in = Vector2(.1, -1); wait = 6.0
		"bola3": 
			G.zone = 5; for z in 6: field.ensure(z)
			for z in 6: for q in 40: _clear(Vector3(-20 + q % 5 * 10, 0, Data.ZONES[z][1].position.y + (q / 5) * 8), 9)
			_ending()
			while ui.end_c == null: _end_step()
			_choice(2); bola._go_space(); wait = 4.6
		"bola4": 
			G.zone = 5; for z in 6: field.ensure(z)
			for z in 6: for q in 40: _clear(Vector3(-20 + q % 5 * 10, 0, Data.ZONES[z][1].position.y + (q / 5) * 8), 9)
			_ending()
			while ui.end_c == null: _end_step()
			_choice(2); bola._go_space(); bola.idx = 5; bola.t = 104.5; wait = 1.5
		"subir": _fabt(); player.position = Vector3(-7, 4.0, -95); player.yaw = 2.7; player.pitch = -.2; wait = 1.2
		"decide": _ending(); for i in 4: _end_step(); wait = 5.0
		"tienda2": _fabt(); ui.open_shop(true); ui.shop_tab = 1; ui.refresh()
		"radio": G.ups.radio = 2; ui.open_radio(true)
		"tienda": G.owned = 3; G.money = 640; G.ups.cap = 4; ui.open_shop(true)
		"maquina": player.position = Vector3(-6.2, .1, 10); player.yaw = .15; player.pitch = -.05; _clear(Vector3(-6.2, 0, 8), 3); G.bag = 20
		"final": _ending(); for i in 3: _end_step(); wait = 6.0
	RenderingServer.render_loop_enabled = false; await get_tree().create_timer(wait).timeout; RenderingServer.render_loop_enabled = true # solo capturas; va con --fixed-fps 60
	for i in 4: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[a.find("--shot") + 2]); get_tree().quit()
