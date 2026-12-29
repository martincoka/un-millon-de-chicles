extends Node
## Bot de pruebas: juega la partida entera. godot --headless --fixed-fps 60 --path . -- --auto
var m; var t := 0.0; var goal := Vector3.INF; var last_z := -1; var shop := 0.0; var stuck := 0.0; var mark := 0.0; var dead := 0.0; var pr := 0; var rep := 0.0
func _ready() -> void: m = get_parent(); m.ui.show_menu(false); m._active(true); G.tell("inicio"); m.foes.hurt.connect(func(_n): pr += 1)
func _process(d: float) -> void:
	t += d; var p: Player = m.player; p.active = true
	if G.zone != last_z: last_z = G.zone; print("zona ", G.zone, " min ", snappedf(t / 60, .1), " tool ", G.tool, " ", G.ups)
	if t > mark: mark += 900; print("   min ", int(t / 60), " quedan ", G.gums_left(), " dinero ", int(G.money), " cap ", G.cap())
	if m.end_i >= 0: print("FINAL min ", snappedf(t / 60, .1), " peleando min ", snappedf(dead / 60, .1), " golpes recibidos ", pr, " pedidos ", G.orders, " misión ", G.mission, " piezas ", G.placed.size(), " reparando min ", snappedf(rep / 60, .1), " ", G.ups); get_tree().quit(); return
	if t > 24000: print("NO ACABA ", G.left); get_tree().quit(); return
	fbuy(d)
	shop -= d
	if shop < 0:
		shop = 6.0; var best := ""; var c := INF
		for k in Data.UPS:
			if not G.up_max(k) and not G.locked(k) and G.up_cost(k) < c: c = G.up_cost(k); best = k
		if G.owned < 8 and Data.TOOLS[G.owned][2] * .6 < c:
			if G.buy_tool(G.owned): print("   herramienta ", G.tool, " min ", snappedf(t / 60, .1))
		elif best != "": G.buy_up(best)
	var z := 0
	while z < G.nz - 1 and m.remate[z]: z += 1
	var pos := p.global_position; var sell: bool = p.room() <= 0 or (goal == Vector3.ONE * 999 and G.bag > 0)
	var tg: Vector3
	if sell:
		goal = Vector3.ONE * 999; tg = m.city.machines[z].global_position; stuck = 0
		if m.fab.working(): tg = m.fab.belt_pos(m.fab.near_belt(pos)) * Vector3(1, 0, 1)
	else:
		stuck += d
		if m.field.searching(z): goal = m.field.closest_left(z, pos); stuck = 0
		elif goal.x > 900 or goal == Vector3.INF or stuck > .9: goal = m.field.nearest(z, pos, 14) if m.field.ready_z(z) else Vector3.INF; stuck = 0
		if goal == Vector3.INF: return
		tg = goal
	var br: Array = m.fab.broken()
	if not br.is_empty() and not sell: tg = br[0].p; rep += d
	var foe = null
	for e in m.foes.foes: if pos.distance_to(e.p) < 8 and (foe == null or pos.distance_to(e.p) < pos.distance_to(foe.p)): foe = e
	if foe != null: tg = foe.p; sell = false; dead += d
	var way := tg
	for gz in m.city.gates.map(func(g): return g.n.position.z): # pasar por las puertas
		if (pos.z > gz) != (tg.z > gz) and absf(pos.x) > 1.5 and absf(pos.z - gz) > .8: way = Vector3(0, 0, gz + (1.5 if pos.z > gz else -1.5)); break
		elif (pos.z > gz) != (tg.z > gz): way = Vector3(0, 0, gz + (-1.5 if pos.z > gz else 1.5)); break
	var v := way - pos; v.y = 0; var dd := Vector3(tg.x - pos.x, 0, tg.z - pos.z).length()
	p.yaw = lerp_angle(p.yaw, atan2(-v.x, -v.z), minf(1, d * 7)); p.pitch = atan2(tg.y + .05 - 1.56, maxf(dd, .3)) if m.field.searching(z) and not sell else -atan2(1.56, clampf(dd, .8, 12.0))
	p.move_in = Vector2(0, -1) if dd > ((1.2 if tg.y < 2 else 2.0) if not sell else (1.5 if m.fab.working() else 3.0)) else Vector2.ZERO
	p.fire = not sell or foe != null

var fb := 0.0; var fz := -1
func fbuy(d: float) -> void: # construye como lo haría alguien apañado
	fb -= d
	if fb > 0: return
	fb = 5.0; var f: Factory = m.fab
	if fz != G.zone: fz = G.zone; if f.built("belt") or G.belt_m > 0: f.auto_build()
	if not f.has("belt"):
		if G.zone > 0 and G.money > 2600: print("   auto ", f.auto_build(), " min ", snappedf(t / 60, .1))
		return
	var best := ""; var c := INF
	for k in ["crane", "ball", "flav", "pack", "gun"]: if f.built(k) < {"crane": 5, "gun": 2}.get(k, 1) and f.price(k) < c: c = f.price(k); best = k
	for p in G.placed: if f.up_price(p) < c: c = f.up_price(p); best = "+" + str(int(p.id))
	if best == "" or G.money < c * 1.15: return
	if best[0] == "+": f.upgrade(f.piece(int(best)))
	else: G.money -= c; G.store.append(f._new(best, c)); f.auto_build()
