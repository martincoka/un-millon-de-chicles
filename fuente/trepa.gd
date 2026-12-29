extends Node
# prueba: subir a cinta y grúa, y dejarse llevar
func w(s: float): await get_tree().create_timer(s).timeout
func _ready() -> void:
	var m = get_parent(); var p = m.player; m.ui.show_menu(false); m._fabt(); m.field.scrape(Vector3(-3,0,-84), 14, 99999, null); p.active = true; await w(.5)
	p.third = false
	var ls := get_tree().get_nodes_in_group("escalera"); print("escaleras ", ls.size())
	for l in ls:
		var hh: float = l.get_meta("h"); var out: Vector3 = l.global_basis.z.normalized()
		for sg in [1, -1]:
			p.global_position = l.global_position + out * .7 * sg + Vector3(0, .1, 0); p.velocity = Vector3.ZERO; p.push = Vector3.ZERO; p.stun = 0
			var tw: Vector3 = l.global_position - p.global_position; p.yaw = atan2(-tw.x, -tw.z); p.move_in = Vector2(0, -1); var top := 0.0
			for i in 30:
				await w(.1); top = maxf(top, p.global_position.y)
				if top > hh - .5 and p.lad == null: break
			p.move_in = Vector2.ZERO; await w(.4); print("h=%.1f lado %d  max %.2f  queda y=%.2f suelo=%s" % [hh, sg, top, p.global_position.y, p.is_on_floor()])
	# de paseo por la cinta principal
	var b = m.fab.piece(int(G.placed.filter(func(x): return x.t == "belt")[0].id)); var a: Vector3 = m.fab.V(b.a); var e: Vector3 = m.fab.V(b.b); print("cinta ", a, e, " dinero ", G.money)
	p.global_position = a + Vector3(0, .4, 0)
	for i in 14: await w(1.0); print("  ", p.global_position.snapped(Vector3.ONE * .1), " suelo ", p.is_on_floor())
	# grúa: encima del brazo
	var c = m.fab.cranes[0]; p.velocity = Vector3.ZERO; p.push = Vector3.ZERO; p.global_position = c.arm.global_transform * Vector3(0, 1.3, -3)
	for i in 8: await w(1.0); print("  brazo ", p.global_position.snapped(Vector3.ONE * .1), " local ", (c.arm.global_transform.affine_inverse() * p.global_position).snapped(Vector3.ONE * .1), " suelo ", p.is_on_floor())
	get_tree().quit()
