extends Node
# prueba del cooperativo sin navegador: dos procesos por TCP local (--red host | --red guest)
class T:
	var c: StreamPeerTCP; var q := []; var me := ""; var ot := ""; var buf := ""
	func tx(_to: String, s: String) -> void: c.put_data((Marshalls.utf8_to_base64(s) + "\n").to_utf8_buffer())
	func rx() -> String:
		c.poll(); var n := c.get_available_bytes()
		if n > 0: buf += c.get_data(n)[1].get_string_from_ascii()
		while buf.contains("\n"): var i := buf.find("\n"); q.append([ot, Marshalls.base64_to_utf8(buf.left(i))]); buf = buf.substr(i + 1)
		if q.is_empty(): return ""
		var r := JSON.stringify(q); q = []; return r
func w(s: float): await get_tree().create_timer(s).timeout
func pr(t: String, v) -> void: print("[%s] %-14s %s" % ["A" if host else "B", t, v])
var host := false
func est(t: String) -> void:
	var m = Net.main; pr(t, "€%.0f quedan %s zona %d fáb %d/%d alm %d mejoras %d/%d jefes %d hid %d raras %d mis %d ped %s pend %d" % [G.money, str(G.left.slice(0, 3)), G.zone, G.placed.size(), m.fab.nodes.size(), G.store.size(), G.ups.bots, G.ups.cap, G.bosses.size(), G.hid.size(), G.eggs.size(), G.mission, str(m.story.order.get("need", "-")), Net.pend.size()])
func _ready() -> void:
	name = "red"; host = "host" in OS.get_cmdline_user_args(); var t := T.new()
	if host:
		var s := TCPServer.new(); s.listen(47999, "127.0.0.1"); while not s.is_connection_available(): await w(.1)
		t.c = s.take_connection(); t.ot = "b"; Net.main._fabt(); G.money = 100000; await w(1)
	else:
		t.c = StreamPeerTCP.new(); t.c.connect_to_host("127.0.0.1", 47999); while t.c.get_status() != 2: t.c.poll(); await w(.1)
		t.ot = "host"
	t.c.set_no_delay(true); Net.fake = t
	Net._sys({"e": "host", "c": "X"} if host else {"e": "guest", "n": "B"})
	await w(9); Net.main.ui.show_menu(false); Net.main._active(true); await w(2); est("inicio")
	var m = Net.main
	if host: G.money += 1000
	else: G.buy_up("cap"); G.money += 500; m.field.scrape(Vector3(0, 0, -30), 4, 9999, m.player.head)
	await w(1.5); est("compra B")
	if host: m.fab.upgrade(G.placed[1]) if G.placed.size() > 1 else null
	await w(1.5); est("mejora A")
	if not host:
		for p in G.placed: if p.t == "crane": m.fab.remove(p, true); break
	await w(1.5); est("vende B")
	var id: String = m.field.boss[0].id
	if not host: m.field.hit_boss(m.field.boss[0].p, 1.0, 1e9, m.player.head)
	await w(1.0); est("jefe B")
	if host: m.fab.guns.clear(); m.foes.spawn(2, m.player.global_position + Vector3(3, 0, 0))
	await w(2.0); pr("malo sale", m.foes.foes.size()); if not host: pr("ve malos de A", Net.peers.host.pup.size())
	if not host: for i in Net.peers.host.pup: var q: Vector3 = Net.peers.host.pup[i].position; m.foes.hit(q, 1.0, 1e9, q + Vector3(0, 1, 2), Vector3(0, 0, -1), 3)
	await w(1.0); pr("malos", m.foes.foes.size())
	if not host: m.secrets.grab(m.secrets.objs[0].n.position + Vector3(0, .15, 2), Vector3(0, 0, -1)); m.field.grab(m.field.hidden[0].p + Vector3(0, .05, 2), Vector3(0, 0, -1), 5, m.player.head)
	await w(1.0); est("hallazgos B")
	if host: for u in m.fab.units: if not u.bad: u.left = 0; break
	await w(2.5); pr("averías", m.fab.broken().size())
	if not host: for u in m.fab.broken(): var g: Vector3 = u.p + Vector3(0, 0, .5); for i in 200: if m.fab.repair(g, Vector3(0, 0, -1), .05): pass
	await w(2.5); pr("averías tras B", m.fab.broken().size())
	if not host: m.fab.drop(m.fab.V(G.placed[0].a), 50, 5000.0); Net.drop(m.fab.V(G.placed[0].a), 50, 5000.0)
	await w(8); est("cinta B")
	if host: # se termina la zona 2
		for z in 3:
			m.field.scrape(Vector3(0, 0, Data.ZONES[z][1].get_center().y), 80, 999999, null)
			for h in m.field.hidden.duplicate(): if h.z == z: m.field.remote_hid(h.id)
			for b in m.field.boss: if b.z == z: m.field.remote_boss(b.id, 1e12)
	await w(14); est("zona")
	if host: G.restart(); get_tree().reload_current_scene(); Net.resync()
	await w(9); est("otro barrio")
	if host: Net._end()
	await w(1); if not host: Net._end(); await w(5); pr("en casa", [G.guest, G.zone, G.money])
	get_tree().quit()
