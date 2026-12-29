class_name Secrets
extends Node3D
## Rarezas: las ideas de juego que se descartaron antes de este, escondidas por el barrio. Y algún secreto más.
signal found(id, name_)
const E := [ # id, nombre, sitio, frase de Brais
	["empanada", "Empanada infinita", Vector3(11.3, .42, -11.3), "Una empanada. Casi hacemos un juego de esto. Está fría."],
	["gaviota", "Gaviota ladrona", Vector3(-.55, 3.98, 11.05), "Esa gaviota me debe unas patatas desde agosto."],
	["calcetin", "Calcetín perdido", Vector3(-20.1, 1.32, -17.5), "¡Mi calcetín! El otro sigue en la lavadora. En otra dimensión."],
	["tornillo", "Tornillo un millón", Vector3(18.2, 2.0, -73.2), "Un tornillo de oro. Alguien quería hacer un juego de tornillos. No te gustó."],
	["prismaticos", "Prismáticos de la vecina", Vector3(-3.3, 2.66, -117), "Los prismáticos de la señora del balcón. Lo ha visto todo. TODO."],
	["mosquito", "Mosquito de las tres de la mañana", Vector3(18, 1.9, -192), "Zumba en si bemol. A las tres de la mañana. Siempre."],
	["percebe", "Percebe fundador", Vector3(26.6, .5, -259.6), "Un percebe. Fue la primera idea de todas. Respeto."],
]
var objs := []
var player: Player
var t := 0.0
func build() -> void:
	for e in E:
		if G.eggs.has(e[0]): continue
		var n := _model(e[0]); n.position = e[2]; add_child(n); objs.append({"id": e[0], "n": n, "p": e[2], "name": e[1]})
func _model(id: String) -> Node3D:
	var n := Node3D.new(); var dk := M.mat(Color("2a1630"), .4)
	match id:
		"empanada":
			M.add(n, M.cyl(.30, .33, .13, 28), M.mat(Color("d98f3d"), .6)); M.add(n, M.tor(.26, .35), M.mat(Color("b56a24"), .6), Vector3(0, .05, 0))
			for i in 4: M.add(n, M.rbox(Vector3(.46, .035, .04), .015), M.mat(Color("b56a24"), .6), Vector3(0, .08, -.15 + i * .1), Vector3(0, 32, 0))
		"gaviota":
			var w := M.mat(Color("fdfdfd"), .6); var g := M.mat(Color("9aa7b8"), .6); M.add(n, M.cap(.13, .44), w, Vector3(0, .24, 0), Vector3(70, 0, 0)); M.add(n, M.sph(.11), w, Vector3(0, .42, -.17)); M.add(n, M.cyl(.0, .035, .15, 10), M.mat(Color("ffb52e")), Vector3(0, .40, -.32), Vector3(-90, 0, 0))
			for s in [-1, 1]: M.add(n, M.rbox(Vector3(.05, .16, .40), .024), g, Vector3(.13 * s, .26, .04), Vector3(-14, 0, 0)); M.add(n, M.sph(.02, 8), dk, Vector3(.07 * s, .46, -.25)); M.add(n, M.cyl(.012, .012, .14, 6), M.mat(Color("ffb52e")), Vector3(.05 * s, .06, 0))
			for i in 3: M.add(n, M.rbox(Vector3(.02, .02, .14), .006), M.mat(Color("ffd23f")), Vector3(-.03 + i * .03, .37, -.40), Vector3(0, 60 + i * 20, 0))
		"calcetin":
			var a := M.mat(Color("3f6df0"), .9); var b := M.mat(Color("fff3e0"), .9)
			M.add(n, M.cap(.085, .36), a, Vector3(0, .22, 0)); M.add(n, M.cap(.08, .28), a, Vector3(0, .07, -.10), Vector3(90, 0, 0)); M.add(n, M.cyl(.092, .092, .07, 18), b, Vector3(0, .37, 0)); M.add(n, M.cyl(.089, .089, .04, 18), b, Vector3(0, .27, 0)); M.add(n, M.sph(.082), b, Vector3(0, .07, -.21))
		"tornillo":
			var g := M.mat(Color("ffc93f"), .2, .85); M.add(n, M.cyl(.13, .13, .08, 6), g, Vector3(0, .46, 0)); M.add(n, M.cyl(.055, .06, .42, 14), g, Vector3(0, .22, 0)); for i in 7: M.add(n, M.tor(.045, .075), g, Vector3(0, .06 + i * .05, 0), Vector3(8, 0, 0))
		"prismaticos":
			for s in [-1, 1]: M.add(n, M.cyl(.085, .06, .26, 20), dk, Vector3(.09 * s, .10, 0), Vector3(90, 0, 0)); M.add(n, M.cyl(.075, .075, .01, 20), M.mat(Color("8fe9ff"), .1, 0, .5), Vector3(.09 * s, .10, -.135), Vector3(90, 0, 0)); M.add(n, M.tor(.07, .09), M.mat(Color("ffd23f"), .3, .5), Vector3(.09 * s, .10, -.12), Vector3(90, 0, 0))
			M.add(n, M.rbox(Vector3(.10, .06, .10), .02), dk, Vector3(0, .12, .02))
		"mosquito":
			M.add(n, M.cap(.045, .22), M.mat(Color("5a4a6a"), .5), Vector3(0, 0, .06), Vector3(80, 0, 0)); M.add(n, M.sph(.06), M.mat(Color("5a4a6a"), .5), Vector3(0, .03, -.09)); M.add(n, M.cyl(.004, .008, .16, 6), dk, Vector3(0, -.01, -.21), Vector3(-80, 0, 0))
			for s in [-1, 1]: M.add(n, M.rbox(Vector3(.26, .006, .09), .003, 2), M.mat(Color(.8, .95, 1, .5), .1), Vector3(.14 * s, .07, .02), Vector3(0, 0, 18 * s)); M.add(n, M.sph(.026, 10), M.mat(Color("ff4f3f"), .3, 0, 1), Vector3(.035 * s, .05, -.13))
		"percebe":
			for i in 5: var a := i * 1.25; var p := Vector3(cos(a) * .09, 0, sin(a) * .09); M.add(n, M.cyl(.05, .042, .26, 12), M.mat(Color("6b3f3a"), .8), p + Vector3(0, .13, 0), Vector3(sin(a) * 12, 0, -cos(a) * 12)); for k in 3: M.add(n, M.cyl(.036, .0, .12, 5), M.mat(Color("e9e2d2"), .4), p * 1.3 + Vector3(cos(k * 2.1) * .02, .31, sin(k * 2.1) * .02))
	return n
func grab(o: Vector3, f: Vector3) -> bool:
	for e in objs:
		if Data.ZONES[mini(G.nz - 1, E.map(func(x): return x[0]).find(e.id) - 1 if e.id != "empanada" else 0)][1].size.x < 0: continue
		var v: Vector3 = e.n.position + Vector3(0, .15, 0) - o; var k := v.dot(f)
		if k < 0 or k > 4.6 or (v - f * k).length() > .42: continue
		G.eggs[e.id] = true; objs.erase(e); e.n.queue_free(); found.emit(e.id, e.name); return true
	return false
func remote_egg(id: String) -> void:
	for e in objs: if e.id == id: G.eggs[id] = true; objs.erase(e); e.n.queue_free(); found.emit(id, e.name); return
func line(id: String) -> String:
	for e in E: if e[0] == id: return e[3]
	return ""
var buzz := 0.0
func _process(d: float) -> void:
	t += d
	for e in objs:
		if e.id == "mosquito":
			e.n.position = e.p + Vector3(sin(t * 1.3) * 3.0, sin(t * 3.1) * .4, cos(t * 1.7) * 2.4); e.n.rotation.y = t * 2.0; buzz -= d
			if player and buzz <= 0 and e.n.position.distance_to(player.global_position) < 9: buzz = .28; Sfx.play("coin", -26.0, .32, 0)
		else: e.n.rotation.y = sin(t * 1.4 + e.p.x) * .5
