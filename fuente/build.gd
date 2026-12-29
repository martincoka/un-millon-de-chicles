class_name Build
extends Node3D
## Modo construcción (B): colocar, mejorar, vender y recoger piezas de la fábrica.
var player: Player
var fab: Factory
var field: Field
var ui: UI
var on := false
var sel := ""            # pieza elegida, "" = mano
var hook = null          # primer clic de la cinta
var plan := {}
var target := {}
var ghost: Node3D
var ring: MeshInstance3D
var g := Vector3.ZERO
func _ready() -> void:
	ring = MeshInstance3D.new(); ring.mesh = M.tor(.96, 1.0); ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ring); ring.visible = false
func toggle(o: bool) -> void:
	if on == o: return
	on = o; sel = ""; hook = null; player.gaming = o; player.vm_root.visible = not o and not player.third; _ghost(); ring.visible = false; Sfx.play("click", -6.0); ui.build_ui(o); G.tell("construir") if o else null
func choose(k: String) -> void: sel = k; hook = null; _ghost(); Sfx.play("click", -8.0)
func _mat(ok: bool) -> StandardMaterial3D: return M.mat(Color(.35, 1, .7, .45) if ok else Color(1, .3, .25, .45), .4, 0, .4)
func _ghost() -> void:
	if ghost: ghost.queue_free(); ghost = null
	if sel == "": return
	ghost = Node3D.new(); add_child(ghost); var m := _mat(true)
	match sel:
		"belt": M.add(ghost, M.rbox(Vector3(1, .3, 1), .02, 2), m, Vector3(0, Factory.H, 0))
		"ball", "flav", "pack": M.add(ghost, M.rbox(Vector3(1.9, 1.5, 2.3), .15), m, Vector3(0, Factory.H + .6, 0))
		"crane": M.add(ghost, M.rbox(Vector3(.7, 5.8, .7), .1), m, Vector3(0, 2.9, 0)); M.add(ghost, M.rbox(Vector3(.4, .4, 8.6), .1), m, Vector3(0, 6.4, -4)); M.add(ghost, M.tor(8.7, 8.8), m, Vector3(0, .5, 0))
		"gun": M.add(ghost, M.rbox(Vector3(.9, 2.3, .9), .3), m, Vector3(0, 1.15, 0)); M.add(ghost, M.tor(14.4, 14.5), m, Vector3(0, .5, 0))
		_: M.add(ghost, M.rbox(Vector3(.5, 1.7, .5), .2), m, Vector3(0, .85, 0))
	for c in ghost.get_children(): c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _process(_d: float) -> void:
	if not on: return
	if not player.active: ring.visible = false; return
	var o := player.head.global_position; var f := -player.head.global_basis.z; var fl := Vector3(f.x, 0, f.z).normalized(); var t := 24.0
	if f.y < -.02: t = minf(24.0, -o.y / f.y * Vector2(f.x, f.z).length())
	g = player.global_position + fl * t; g.y = 0; target = {}
	if sel == "":
		target = fab.pick(g); ring.visible = not target.is_empty()
		if not target.is_empty():
			var q: Vector3 = Vector3(target.p[0], 0, target.p[1]) if target.has("p") else fab.at(target if target.t == "belt" else fab.piece(int(target.on)), fab.near_belt(g)[1] if target.t == "belt" else float(target.d))
			ring.material_override = M.mat(Color(1, .85, .3, .8), .5, 0, 1.0); ring.global_position = Vector3(q.x, .6, q.z); ring.scale = Vector3(1.5, .6, 1.5)
		return
	plan = fab.plan(sel, g, hook); var ok := not plan.has("err"); ring.visible = false
	var pos := g
	if sel == "belt":
		if hook == null: pos = plan.hook if ok else g; ghost.scale = Vector3.ONE; ghost.rotation.y = 0; ghost.position = Vector3(pos.x, 0, pos.z)
		elif ok:
			var a := Vector3(plan.a[0], 0, plan.a[1]); var b := Vector3(plan.b[0], 0, plan.b[1]); ghost.position = (a + b) * .5; var al := absf(a.x - b.x) > .1; ghost.scale = Vector3(plan.len if al else 1.0, 1, 1.0 if al else plan.len)
		else: ghost.position = g; ghost.scale = Vector3.ONE
	elif ok and plan.has("on"):
		var s := fab.piece(int(plan.on)); pos = fab.at(s, plan.d); ghost.position = Vector3(pos.x, 0, pos.z); ghost.rotation.y = PI / 2 if absf(fab.p_dir(s).x) > .5 else 0.0
	else: ghost.position = Vector3(plan.p[0], 0, plan.p[1]) if ok and plan.has("p") else g
	for c in ghost.get_children(): c.material_override = _mat(ok)
func click() -> void:
	if sel == "": return
	if plan.has("err"): ui.toast(plan.err, Color("ff7a6b")); Sfx.play("stick", -6.0, .6); return
	if sel == "belt" and hook == null: hook = plan; ui.toast("Ahora marca hasta dónde llega", Color("ffd23f")); Sfx.play("click", -4.0); return
	var e := fab.place(sel, plan)
	if e != "": ui.toast(e, Color("ff7a6b")); Sfx.play("stick", -6.0, .6); return
	player.quake = .4; burst(ghost.position + Vector3.UP * .4)
	if sel == "belt": hook = {"hook": fab.V(plan.a), "to": G.next_id, "td": 0.0} # sigue desde la punta
	G.changed.emit()
func burst(p: Vector3) -> void: player.bits.global_position = p; player.bits.restart()
func cancel() -> bool: # clic derecho o Q: atrás
	if hook != null: hook = null; return true
	if sel != "": choose(""); return true
	return false
func do_up() -> void:
	if target.is_empty(): return
	var e := fab.upgrade(target); ui.toast(e if e != "" else "%s a nivel %d" % [Factory.KIND[target.t][0], int(target.lv)], Color("ff7a6b") if e != "" else Color("7dffd9"))
func do_sell(sell := true) -> void:
	if target.is_empty(): return
	var v := fab.sell_price(target); var n: String = Factory.KIND[target.t][0]; var p := ring.global_position; var e := fab.remove(target, sell)
	if e != "": ui.toast(e, Color("ff7a6b")); return
	burst(p + Vector3.UP * .5); Sfx.play("boom", -14.0, 1.7); ui.toast("%s vendida  +%s" % [n, G.eur(v)] if sell else "%s al almacén" % n, Color("ffd23f")); G.changed.emit()
func do_auto() -> void:
	var e := fab.auto_build(); ui.toast(e if e != "" else "Montado con lo que tenías", Color("7dffd9") if e == "" else Color("ffd23f")); G.changed.emit()
func info() -> String:
	if sel != "":
		var k: Array = Factory.KIND[sel]; var st := fab.stored(sel); var c := ""
		if sel == "belt": c = "%s por metro%s" % [G.eur(k[2]), ", tienes %d m guardados" % int(G.belt_m) if G.belt_m > 1 else ""]
		else: c = "Tienes %d en el almacén" % st if st > 0 else G.eur(fab.price(sel))
		if sel == "belt" and hook != null and plan.has("len"): c = "%d m: %s" % [int(plan.len), G.eur(fab.price("belt", maxf(0, plan.len - G.belt_m)))]
		return "%s  ·  %s\n%s" % [k[0], c, plan.get("err", k[4])]
	if target.is_empty(): return "Mira una pieza para mejorarla o venderla\nO elige qué construir"
	var t: String = target.t; var x := ""
	if Factory.BIT.has(t): x = "  ·  aguanta %d por segundo%s" % [int(fab.thru(target)), ", ¡va saturada!" if fab.jammed(target) else ""]
	return "%s%s%s" % [Factory.KIND[t][0], "  nivel %d" % int(target.lv) if Factory.KIND[t][5] > 1 else "", x]
