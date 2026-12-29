class_name Story
extends Node
## La trama en marcha: misiones encadenadas y pedidos de "Arriba" para la fábrica.
var field: Field
var fab: Factory
var ui: UI
var order := {}          # {st, need, got, pay}
var next_order := 25.0
const ST := ["chicles sueltos", "bolas", "bolas con sabor", "cajas"]
# id, texto, premio (en segundos de valor de la zona), diálogo al cumplirla
const M := [
	["vende", "Llena la mochila y vende en la Rechicladora", 30, "m_vende"],
	["espatula", "Compra la espátula", 20, ""],
	["robot", "Pon a currar a tu primer robot", 60, ""],
	["jefe0", "Revienta al jefe del patio", 60, "m_jefe"],
	["zona1", "Deja el patio impecable", 0, ""],
	["cinta", "Construye una cinta", 120, "m_cinta"],
	["pedido1", "Sirve el primer pedido de Arriba", 0, "m_pedido1"],
	["grua", "Levanta una grúa", 150, "m_grua"],
	["zona2", "Limpia la plaza", 0, ""],
	["bolas", "Pon una amasadora: Arriba quiere bolas", 150, "m_bolas"],
	["pedido3", "Sirve 3 pedidos", 200, "m_pedido3"],
	["zona3", "Limpia la avenida", 0, ""],
	["sabor", "Pon un saborizador", 150, "m_sabor"],
	["mini", "Gana dinero en un minijuego", 100, ""],
	["zona4", "Limpia el campo", 0, ""],
	["caja", "Pon una empaquetadora", 150, "m_caja"],
	["pedido8", "Sirve 8 pedidos", 250, "m_pedido8"],
	["zona5", "Limpia el paseo", 0, ""],
	["rarezas", "Encuentra 4 rarezas", 200, "m_rarezas"],
	["zona6", "Limpia la playa y mira hacia arriba", 0, ""],
]
func done(id: String) -> bool:
	match id:
		"vende": return G.said.has("venta")
		"espatula": return G.owned > 1
		"robot": return G.ups.bots > 0
		"jefe0": return G.zone > 0 or G.bosses.has("0_0")
		"cinta": return fab.built("belt") > 0
		"grua": return fab.built("crane") > 0
		"bolas": return fab.built("ball") > 0
		"sabor": return fab.built("flav") > 0
		"caja": return fab.built("pack") > 0
		"pedido1": return G.orders >= 1
		"pedido3": return G.orders >= 3
		"pedido8": return G.orders >= 8
		"mini": return not G.best.is_empty()
		"rarezas": return G.eggs.size() >= 4
	if id.begins_with("zona"): return G.zone >= int(id.right(1)) or G.finished
	return false
func unit_pay() -> float: return Data.ZONES[G.zone][3] * G.price()
func start() -> void: # partida ya empezada: salta lo hecho y cuenta la trama
	if G.mission == 0 and G.zone > 0:
		while G.mission < M.size() and done(M[G.mission][0]): G.mission += 1
		G.tell("resumen")
func text() -> String: return M[G.mission][1] if G.mission < M.size() else ""
func advance() -> void: # la misión la ha cumplido el anfitrión
	var m: Array = M[G.mission]; G.mission += 1; ui.toast("Misión cumplida", Color("7dffd9")); Sfx.play("gold", -8.0, 1.1)
	if m[3] != "": G.tell(m[3])
func _process(d: float) -> void:
	if ui == null or ui.menu.visible or G.guest: return
	if G.mission < M.size() and done(M[G.mission][0]):
		var m: Array = M[G.mission]; G.mission += 1; var v: float = m[2] * 6.0 * unit_pay(); G.money += v
		ui.toast("Misión cumplida" + ("  +" + G.eur(v) if v > 0 else ""), Color("7dffd9")); Sfx.play("gold", -8.0, 1.1)
		if m[3] != "": G.tell(m[3])
	if fab.has("belt") and fab.working():
		if order.is_empty():
			next_order -= d
			if next_order <= 0 and not field.searching(G.zone):
				var st := 3 if fab.has("pack") else (2 if fab.has("flav") else (1 if fab.has("ball") else 0)); var n := 160 + 90 * G.zone + 40 * mini(8, G.orders)
				order = {"st": st, "need": n, "got": 0.0, "pay": n * .6 * unit_pay() * [1.0, 1.3, 1.7, 2.6][st]}; ui.toast("Pedido de Arriba: %s %s" % [G.dots(n), ST[st]], Color("ffd23f")); Sfx.play("coin", -4.0, .8)
func arrive(st: int, n: float) -> void: # la cinta entrega algo
	if G.guest or order.is_empty() or st < order.st: return
	order.got += n
	if order.got >= order.need:
		G.money += order.pay; G.orders += 1; ui.toast("Pedido servido  +" + G.eur(order.pay), Color("ffd23f")); ui.toast_t = 3.5; Sfx.play("gold", -4.0); order = {}; next_order = randf_range(45, 90)
