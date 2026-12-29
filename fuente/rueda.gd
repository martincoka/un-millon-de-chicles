extends Node
# prueba: el final de la bola de principio a fin
func w(s: float): await get_tree().create_timer(s).timeout
func _ready() -> void:
	var m = get_parent(); m.ui.show_menu(false); G.zone = 5
	for z in 6: m.remate[z] = true
	m.ui.play.emit(); await w(1.6); print("final salta solo al abrir: ", m.end_i)
	while m.ui.end_c == null: m._end_step()
	m._choice(2); var b = m.bola; var t := 0.0; print("comida ", b.food.size())
	b.line.connect(func(x): print("%5.0f s  " % t, x))
	while b.phase == 1:
		var best = null; var bd := INF
		for f in b.food:
			if f.g < b.r * 1.5 and absf(f.p.x) < 62 + b.r: var q: float = Vector2(f.p.x - b.ball.position.x, f.p.z - b.ball.position.z).length() / (1.0 + f.g); if q < bd: bd = q; best = f
		if best:
			var v := Vector3(best.p.x - b.ball.position.x, 0, best.p.z - b.ball.position.z).rotated(Vector3.UP, -b.yaw).normalized(); m.player.move_in = Vector2(v.x, v.z)
		await w(.2); t += .2
		if fmod(t, 10.0) < .2: print("%5.0f s  r=%.1f  quedan %d" % [t, b.r, b.food.size()])
	print("al espacio a los %d s, r=%.1f, quedan %d" % [t, b.r, b.food.size()])
	while b.phase == 2: await w(.2); t += .2
	print("fin espacio ", int(t)); await w(1)
	for i in 5: print("> ", m.ui.end_l.text, "   [", m.ui.end_b.text, "]"); if i < 4: m._end_step(); await w(.5)
	get_tree().quit()
