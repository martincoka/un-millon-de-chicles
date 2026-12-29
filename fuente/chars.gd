class_name Chars
## Muñecos y robots, construidos con piezas redondeadas.
static func person(skin: Color, top: Color, legs: Color, hat: Color, kind: String) -> Node3D:
	var n := Node3D.new(); var ink := M.mat(Color("2a1630"), .35)
	var body := Node3D.new(); body.name = "body"; n.add_child(body)
	M.add(body, M.rbox(Vector3(.54, .60, .36), .16), M.mat(top), Vector3(0, .88, 0))
	M.add(body, M.rbox(Vector3(.50, .24, .34), .11), M.mat(legs), Vector3(0, .60, 0))
	if kind == "tu": # chaleco reflectante
		M.add(body, M.rbox(Vector3(.57, .46, .39), .15), M.mat(Color("ff8a1f"), .5), Vector3(0, .92, 0))
		M.add(body, M.rbox(Vector3(.585, .07, .405), .03), M.mat(Color("f4ffb0"), .3, 0, .35), Vector3(0, .84, 0))
		M.add(body, M.rbox(Vector3(.46, .52, .26), .10), M.mat(Color("ff5fa2")), Vector3(0, .95, .31)) # mochila
		M.add(body, M.rbox(Vector3(.34, .20, .08), .04), M.mat(Color("d93d82")), Vector3(0, .84, .46))
	var head := Node3D.new(); head.name = "head"; head.position = Vector3(0, 1.24, 0); body.add_child(head)
	M.add(head, M.rbox(Vector3(.52, .50, .48), .21), M.mat(skin, .6), Vector3(0, .22, 0))
	for s in [-1, 1]:
		M.add(head, M.sph(.052), ink, Vector3(.115 * s, .25, -.225), Vector3.ZERO, Vector3(1, 1.35, .5)); M.add(head, M.sph(.016, 8), M.mat(Color.WHITE, .3, 0, .6), Vector3(.115 * s + .016, .275, -.252))
		M.add(head, M.sph(.05), M.mat(skin.lerp(Color("ff5a5a"), .35)), Vector3(.19 * s, .15, -.205), Vector3.ZERO, Vector3(1, .6, .4))
		M.add(head, M.sph(.07), M.mat(skin, .6), Vector3(.265 * s, .20, 0), Vector3.ZERO, Vector3(.6, 1, .8))
	M.add(head, M.sph(.045), M.mat(skin.darkened(.08)), Vector3(0, .19, -.245))
	if kind == "tu":
		M.add(head, M.rbox(Vector3(.55, .40, .34), .16), M.mat(Color("5a3423"), .8), Vector3(0, .26, .10))
		M.add(head, M.rbox(Vector3(.55, .26, .52), .16), M.mat(hat), Vector3(0, .41, 0)); M.add(head, M.rbox(Vector3(.40, .045, .28), .02), M.mat(hat.darkened(.12)), Vector3(0, .345, -.33), Vector3(8, 0, 0)); M.add(head, M.sph(.035), M.mat(Color("ffd23f")), Vector3(0, .55, 0))
	elif kind == "brais":
		M.add(head, M.rbox(Vector3(.56, .30, .54), .15), M.mat(hat, .8), Vector3(0, .42, .03)); M.add(head, M.rbox(Vector3(.34, .12, .16), .05), M.mat(hat, .8), Vector3(-.08, .42, -.22), Vector3(14, 0, 10)); M.add(head, M.tor(.29, .345), M.mat(Color("2c2140"), .4), Vector3(0, .28, .06), Vector3(90, 0, 0)); for s in [-1, 1]: M.add(head, M.cyl(.10, .10, .08, 18), M.mat(Color("ff5fa2"), .4), Vector3(.30 * s, .22, 0), Vector3(0, 0, 90))
		M.add(body, M.rbox(Vector3(.30, .22, .06), .03), M.mat(Color("ffd23f"), .6), Vector3(0, .92, -.17))
	else:
		for s in [-1, 1]: M.add(head, M.rbox(Vector3(.10, .22, .30), .05), M.mat(hat), Vector3(.25 * s, .28, .06))
		M.add(head, M.rbox(Vector3(.27, .085, .10), .04), M.mat(hat), Vector3(0, .115, -.24)) # bigote
		for s in [-1, 1]: M.add(head, M.rbox(Vector3(.13, .035, .05), .016), M.mat(hat), Vector3(.12 * s, .355, -.225), Vector3(0, 0, -14 * s))
		M.add(body, M.rbox(Vector3(.36, .34, .06), .03), M.mat(legs), Vector3(0, .84, -.17))
	for s in [-1, 1]:
		var leg := Node3D.new(); leg.name = "leg%d" % s; leg.position = Vector3(.135 * s, .56, 0); n.add_child(leg)
		M.add(leg, M.cap(.105, .44), M.mat(legs), Vector3(0, -.17, 0)); M.add(leg, M.rbox(Vector3(.21, .20, .33), .09), M.mat(Color("ffd23f") if kind == "tu" else Color("3a2b3f"), .35), Vector3(0, -.45, -.045))
		var arm := Node3D.new(); arm.name = "arm%d" % s; arm.position = Vector3(.32 * s, 1.08, 0); body.add_child(arm)
		M.add(arm, M.cap(.085, .42), M.mat(top), Vector3(0, -.15, 0), Vector3(0, 0, 6 * s)); M.add(arm, M.sph(.105), M.mat(Color("3fd6ae") if kind == "tu" else skin), Vector3(.03 * s, -.40, 0))
	return n
static func walk(n: Node3D, ph: float, amt: float) -> void:
	for s in [-1, 1]:
		n.get_node("leg%d" % s).rotation.x = sin(ph) * .8 * amt * s
		var a: Node3D = n.get_node("body/arm%d" % s)
		if not a.has_meta("lock"): a.rotation.x = -sin(ph) * .7 * amt * s
	n.get_node("body").position.y = absf(cos(ph)) * .05 * amt
	n.get_node("body/head").rotation.z = sin(ph * .5) * .05 * amt

static func bot(col: Color) -> Node3D:
	var n := Node3D.new(); var wh := M.mat(Color("fbf6ee"), .3); var dk := M.mat(Color("2c2140"), .4); var c := M.mat(col, .35)
	M.add(n, M.cyl(.40, .40, .10, 28), dk, Vector3(0, .12, 0))
	M.add(n, M.cyl(.44, .36, .20, 32), wh, Vector3(0, .25, 0)); M.add(n, M.tor(.39, .47), c, Vector3(0, .19, 0))
	var h := Node3D.new(); h.name = "h"; h.position = Vector3(0, .36, 0); n.add_child(h)
	M.add(h, M.rbox(Vector3(.44, .32, .32), .11), c, Vector3(0, .16, 0)); M.add(h, M.rbox(Vector3(.35, .22, .06), .028), dk, Vector3(0, .17, -.15))
	for s in [-1, 1]: M.add(h, M.rbox(Vector3(.055, .095, .03), .014), M.mat(Color("7dffd9"), .4, 0, 2.2), Vector3(.075 * s, .175, -.175))
	M.add(h, M.cyl(.012, .012, .18, 8), dk, Vector3(.12, .40, 0)); M.add(h, M.sph(.045), M.mat(Color("ffd23f"), .3, 0, .8), Vector3(.12, .50, 0))
	M.add(n, M.rbox(Vector3(.38, .30, .26), .06), M.mat(Color("ff5fa2")), Vector3(0, .46, .28)) # cesta
	var br := Node3D.new(); br.name = "br"; br.position = Vector3(0, .07, -.40); n.add_child(br)
	for i in 8: M.add(br, M.rbox(Vector3(.05, .05, .24), .02), M.mat(Color("ff8a1f")), Vector3(cos(i * TAU / 8) * .15, 0, sin(i * TAU / 8) * .15), Vector3(0, -rad_to_deg(i * TAU / 8) + 90, 0))
	for s in [-1, 1]: M.add(n, M.cyl(.11, .11, .09, 16), dk, Vector3(.36 * s, .11, .1), Vector3(0, 0, 90))
	return n

static func machine() -> Node3D:
	var n := Node3D.new(); var o := M.mat(Color("ff8a1f"), .35); var t := M.mat(Color("17b3a3"), .35); var dk := M.mat(Color("2c2140"), .45); var cr := M.mat(Color("fff3e0"), .4); var ye := M.mat(Color("ffd23f"), .35)
	M.add(n, M.rbox(Vector3(2.5, .30, 1.9), .10), M.mat(Color("8d8a96"), .8), Vector3(0, .15, 0))
	M.add(n, M.rbox(Vector3(2.1, 1.5, 1.5), .26), o, Vector3(0, 1.03, 0)); M.add(n, M.rbox(Vector3(2.16, .22, 1.56), .09), cr, Vector3(0, .62, 0))
	M.add(n, M.cyl(.45, 1.0, .75, 32), t, Vector3(0, 2.12, 0)); M.add(n, M.tor(.93, 1.10), cr, Vector3(0, 2.49, 0)); M.add(n, M.cyl(.95, .95, .04, 32), dk, Vector3(0, 2.44, 0))
	M.add(n, M.cyl(.40, .40, .08, 28), dk, Vector3(.45, 1.16, -.75), Vector3(90, 0, 0)); M.add(n, M.tor(.36, .46), cr, Vector3(.45, 1.16, -.77), Vector3(90, 0, 0))
	var g := Node3D.new(); g.name = "g"; g.position = Vector3(.45, 1.16, -.80); n.add_child(g)
	for i in 4: M.add(g, M.rbox(Vector3(.60, .13, .06), .03), M.mat(Color("ff5fa2"), .3), Vector3.ZERO, Vector3(0, 0, i * 45))
	M.add(g, M.cyl(.09, .09, .10, 16), ye, Vector3.ZERO, Vector3(90, 0, 0))
	M.add(n, M.rbox(Vector3(.62, .42, .10), .05), dk, Vector3(-.48, 1.32, -.75))
	for i in 3: M.add(n, M.sph(.06, 12), M.mat([Color("ff4f5f"), Color("ffd23f"), Color("4fe08a")][i], .3, 0, .9), Vector3(-.66 + i * .18, .92, -.77))
	M.add(n, M.cyl(.17, .17, 1.5, 18), cr, Vector3(1.0, 2.0, .45)); M.add(n, M.cyl(.24, .20, .18, 18), t, Vector3(1.0, 2.8, .45))
	M.add(n, M.rbox(Vector3(.5, .10, .7), .04), dk, Vector3(-1.2, .62, 0), Vector3(0, 0, 18))
	var l := Label3D.new(); l.name = "l"; l.text = "RECHICLADORA"; l.font = load("res://fonts/lilita.woff2"); l.font_size = 90; l.outline_size = 34; l.modulate = Color.WHITE; l.outline_modulate = Color("3b1736"); l.pixel_size = .0052; l.position = Vector3(0, 4.3, 0); l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; n.add_child(l)
	var p := Label3D.new(); p.name = "p"; p.text = "0"; p.font = l.font; p.font_size = 60; p.pixel_size = .004; p.modulate = Color("7dffd9"); p.position = Vector3(-.48, 1.32, -.815); p.rotation_degrees.y = 180; n.add_child(p)
	var sb := StaticBody3D.new(); var cs := CollisionShape3D.new(); var bx := BoxShape3D.new(); bx.size = Vector3(2.3, 3, 1.8); cs.shape = bx; cs.position.y = 1.5; sb.add_child(cs); n.add_child(sb)
	return n
