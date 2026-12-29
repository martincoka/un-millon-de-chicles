class_name Tools
## Modelos de las herramientas. El punto "tip" es por donde entra el chicle.
static func hand(n: Node3D, p: Vector3, rot := Vector3.ZERO, grip := true, side := 1) -> void:
	var h := Node3D.new(); h.position = p; h.rotation_degrees = rot; h.scale = Vector3(side, 1, 1); n.add_child(h)
	var g := M.mat(Color("2fc79d"), .62); var d := M.mat(Color("1c8f71"), .75); var w := M.mat(Color("f6efe0"), .6)
	M.add(h, M.rbox(Vector3(.098, .050, .105), .023), g, Vector3(0, .004, .008), Vector3(6, 0, 0)); M.add(h, M.rbox(Vector3(.070, .016, .060), .007), d, Vector3(0, .030, .012), Vector3(6, 0, 0))
	for i in 4:
		var x := -.037 + i * .0247; var ln: float = [.040, .046, .043, .034][i]; var f := Node3D.new(); f.position = Vector3(x, .010, -.044); f.rotation_degrees = Vector3((-38 if grip else -10) - i * 2, -x * 160, 0); h.add_child(f)
		M.add(f, M.sph(.0165, 14), g, Vector3(0, .003, 0)); M.add(f, M.cap(.0142, ln + .022), g, Vector3(0, 0, -ln * .5), Vector3(90, 0, 0))
		var f2 := Node3D.new(); f2.position = Vector3(0, 0, -ln); f2.rotation_degrees.x = -72 if grip else -26; f.add_child(f2); M.add(f2, M.cap(.0132, ln + .020), g, Vector3(0, 0, -ln * .42), Vector3(90, 0, 0))
		var f3 := Node3D.new(); f3.position = Vector3(0, 0, -ln * .84); f3.rotation_degrees.x = -58 if grip else -20; f2.add_child(f3); M.add(f3, M.cap(.0124, .038), d, Vector3(0, 0, -.010), Vector3(90, 0, 0))
	var th := Node3D.new(); th.position = Vector3(-.048, -.004, .018); th.rotation_degrees = Vector3(-24, 38 if grip else 52, 0); h.add_child(th); M.add(th, M.cap(.0168, .062), g, Vector3(0, 0, -.020), Vector3(90, 0, 0)); var t2 := Node3D.new(); t2.position = Vector3(0, 0, -.044); t2.rotation_degrees = Vector3(-18, -34, 0); th.add_child(t2); M.add(t2, M.cap(.0150, .050), d, Vector3(0, 0, -.014), Vector3(90, 0, 0))
	M.add(h, M.cyl(.040, .046, .050, 22), g, Vector3(0, .0, .076), Vector3(90, 0, 0), Vector3(1.12, 1, .82)); M.add(h, M.tor(.040, .056), d, Vector3(0, 0, .098), Vector3(90, 0, 0), Vector3(1.08, 1, .84)); M.add(h, M.rbox(Vector3(.055, .012, .022), .005), w, Vector3(.006, .036, .076))
	var a := Node3D.new(); a.position = Vector3(0, -.002, .10); a.rotation_degrees = Vector3(-9, 4, 0); h.add_child(a); var sl := M.mat(Color("3f6df0"), .85); var or_ := M.mat(Color("ff8a1f"), .6)
	M.add(a, M.cyl(.047, .070, .46, 26), sl, Vector3(0, 0, .23), Vector3(90, 0, 0)); M.add(a, M.tor(.040, .060), sl, Vector3(0, 0, .012), Vector3(90, 0, 0)); M.add(a, M.cyl(.0545, .058, .045, 26), or_, Vector3(0, 0, .105), Vector3(90, 0, 0)); M.add(a, M.cyl(.0565, .0585, .018, 26), M.mat(Color("f7ffd0"), .3, 0, .5), Vector3(0, 0, .105), Vector3(90, 0, 0))
	for i in 3: M.add(a, M.tor(.052 + i * .004, .061 + i * .004), sl, Vector3(0, 0, .17 + i * .035), Vector3(86 + i * 5, 0, 0))
static func make(i: int, hands := true) -> Node3D:
	var n := Node3D.new(); var tip := Node3D.new(); tip.name = "tip"; n.add_child(tip)
	var wood := M.mat(Color("b46a35"), .6); var st := M.mat(Color("d5dde6"), .25, .6); var dk := M.mat(Color("2c2140"), .45); var pk := M.mat(Color("ff5fa2"), .35); var te := M.mat(Color("17b3a3"), .35); var ye := M.mat(Color("ffd23f"), .4); var cr := M.mat(Color("fff3e0"), .4); var red := M.mat(Color("ea4335"), .4)
	match Data.TOOLS[i][9]:
		"manos":
			if hands: hand(n, Vector3(.0, .02, -.05), Vector3(14, 10, 6), false); hand(n, Vector3(-.52, .0, -.02), Vector3(14, -12, -6), false, -1)
			tip.position = Vector3(0, .02, -.15)
		"espatula":
			M.add(n, M.rbox(Vector3(.062, .058, .30), .027), red, Vector3(0, 0, -.02)); M.add(n, M.cyl(.026, .026, .06, 14), st, Vector3(0, 0, -.19), Vector3(90, 0, 0))
			M.add(n, M.rbox(Vector3(.06, .014, .12), .006), st, Vector3(0, 0, -.26)); M.add(n, M.plate(.10, .235, .23, .013), st, Vector3(0, 0, -.28))
			M.add(n, M.sph(.05), pk, Vector3(.05, .012, -.43), Vector3.ZERO, Vector3(1, .35, .8)); tip.position = Vector3(0, 0, -.45)
			if hands: hand(n, Vector3(0, -.005, .05))
		"rasqueta":
			M.add(n, M.cyl(.021, .021, 1.15, 14), wood, Vector3(0, 0, -.28), Vector3(90, 0, 0)); M.add(n, M.cyl(.032, .032, .12, 14), ye, Vector3(0, 0, -.80), Vector3(90, 0, 0))
			M.add(n, M.rbox(Vector3(.62, .06, .08), .026), ye, Vector3(0, 0, -.87)); M.add(n, M.plate(.60, .66, .17, .012), st, Vector3(0, -.015, -.885)); M.add(n, M.sph(.05), pk, Vector3(-.17, .0, -.98), Vector3.ZERO, Vector3(1.2, .4, .8)); tip.position = Vector3(0, 0, -.95)
			if hands: hand(n, Vector3(0, -.01, .08)); hand(n, Vector3(-.005, .0, -.36), Vector3(0, -25, 0), true, -1)
		"aspira":
			M.add(n, M.rbox(Vector3(.20, .22, .42), .08), pk, Vector3(0, .02, -.05)); M.add(n, M.rbox(Vector3(.208, .06, .43), .028), cr, Vector3(0, .02, -.05))
			var tank := M.mat(Color(.75, .95, 1, .38), .08); M.add(n, M.cap(.085, .30), tank, Vector3(0, .185, -.06), Vector3(90, 0, 0))
			for k in 7: M.add(n, M.sph(.032, 10), M.mat(Data.GUM[(k * 3) % 8], .3), Vector3(sin(k * 2.4) * .035, .17 + .02 * cos(k * 3.1), -.16 + k * .033))
			for k in 6: M.add(n, M.tor(.050, .072), dk, Vector3(0, .02, -.28 - k * .035), Vector3(90, 0, 0))
			M.add(n, M.cyl(.13, .055, .24, 28), te, Vector3(0, .02, -.60), Vector3(-90, 0, 0)); M.add(n, M.tor(.112, .145), ye, Vector3(0, .02, -.72), Vector3(90, 0, 0)); M.add(n, M.cyl(.115, .115, .01, 24), dk, Vector3(0, .02, -.705), Vector3(90, 0, 0))
			var f := Node3D.new(); f.name = "spin"; f.position = Vector3(.108, .02, .02); n.add_child(f)
			M.add(f, M.cyl(.075, .075, .02, 20), dk, Vector3.ZERO, Vector3(0, 0, 90))
			for k in 4: M.add(f, M.rbox(Vector3(.015, .12, .022), .005), ye, Vector3(.012, 0, 0), Vector3(k * 45, 0, 0))
			M.add(n, M.rbox(Vector3(.05, .15, .06), .022), dk, Vector3(0, -.13, .06), Vector3(-15, 0, 0)); tip.position = Vector3(0, .02, -.72)
			if hands: hand(n, Vector3(0, -.13, .08), Vector3(15, 0, 0)); hand(n, Vector3(-.02, -.08, -.26), Vector3(20, -20, 0), true, -1)
		"canon":
			M.add(n, M.cyl(.11, .11, .40, 28), M.mat(Color("3aa0ff"), .3), Vector3(0, .02, -.08), Vector3(90, 0, 0)); M.add(n, M.cyl(.085, .10, .36, 28), cr, Vector3(0, .02, -.44), Vector3(-90, 0, 0)); M.add(n, M.tor(.085, .125), M.mat(Color("8fe9ff"), .2, 0, .7), Vector3(0, .02, -.62), Vector3(90, 0, 0)); M.add(n, M.cyl(.08, .08, .02, 24), dk, Vector3(0, .02, -.615), Vector3(90, 0, 0))
			for k in 3: M.add(n, M.tor(.105, .128), ye, Vector3(0, .02, -.22 + k * .13), Vector3(90, 0, 0))
			M.add(n, M.cap(.05, .26), M.mat(Color("bff4ff"), .15, 0, .5), Vector3(.12, .10, -.05), Vector3(90, 0, 0)); M.add(n, M.cap(.05, .26), M.mat(Color("bff4ff"), .15, 0, .5), Vector3(-.12, .10, -.05), Vector3(90, 0, 0))
			for k in 5: M.add(n, M.cyl(.018, .0, .09, 6), M.mat(Color("d8fbff"), .15, 0, .4), Vector3(cos(k * 1.3) * .10, .02 - absf(sin(k * 1.3)) * .10 - .03, -.58 + k * .02))
			M.add(n, M.rbox(Vector3(.045, .035, .24), .016), wood, Vector3(0, .20, -.12)); M.add(n, M.rbox(Vector3(.05, .15, .06), .022), dk, Vector3(0, -.14, .06), Vector3(-15, 0, 0)); tip.position = Vector3(0, .02, -.62)
			if hands: hand(n, Vector3(0, -.14, .08), Vector3(15, 0, 0)); hand(n, Vector3(-.01, -.10, -.32), Vector3(20, -20, 0), true, -1)
		"rodillo":
			for s in [-1, 1]: M.add(n, M.cyl(.026, .026, .95, 12), ye, Vector3(.22 * s, .0, -.46), Vector3(78, 0, 0)); M.add(n, M.rbox(Vector3(.05, .07, .30), .02), ye, Vector3(.62 * s, -.12, -.98))
			M.add(n, M.cyl(.03, .03, .60, 12), dk, Vector3(0, .10, -.02), Vector3(0, 0, 90)); M.add(n, M.rbox(Vector3(.70, .30, .34), .10), red, Vector3(0, -.05, -.80)); M.add(n, M.rbox(Vector3(.34, .07, .02), .008), cr, Vector3(0, .01, -.625)); M.add(n, M.cyl(.045, .045, .20, 14), dk, Vector3(.24, .18, -.80)); M.add(n, M.rbox(Vector3(1.28, .05, .30), .02), dk, Vector3(0, -.02, -.98))
			var r := Node3D.new(); r.name = "roll"; r.position = Vector3(0, -.17, -1.10); n.add_child(r)
			M.add(r, M.cyl(.15, .15, 1.18, 24), M.mat(Color("ff8a1f"), .6), Vector3.ZERO, Vector3(0, 0, 90))
			for k in 10: M.add(r, M.rbox(Vector3(1.16, .05, .03), .012), cr, Vector3(0, cos(k * TAU / 10) * .155, sin(k * TAU / 10) * .155), Vector3(rad_to_deg(k * TAU / 10), 0, 0))
			tip.position = Vector3(0, .0, -.85)
			if hands: hand(n, Vector3(.20, .125, .0)); hand(n, Vector3(-.20, .125, .0), Vector3.ZERO, true, -1)
		"vapor":
			M.add(n, M.rbox(Vector3(.17, .19, .34), .07), ye, Vector3(0, .02, -.03)); M.add(n, M.rbox(Vector3(.178, .05, .35), .024), dk, Vector3(0, .02, -.03)); M.add(n, M.cyl(.032, .038, .34, 16), st, Vector3(0, .03, -.36), Vector3(-90, 0, 0))
			for k in 4: M.add(n, M.tor(.034, .052), dk, Vector3(0, .03, -.24 - k * .045), Vector3(90, 0, 0))
			M.add(n, M.cyl(.075, .038, .10, 20), red, Vector3(0, .03, -.56), Vector3(-90, 0, 0)); M.add(n, M.cap(.075, .26), M.mat(Color(.75, .95, 1, .5), .1), Vector3(0, .17, .0), Vector3(90, 0, 0)); M.add(n, M.cyl(.045, .045, .03, 18), cr, Vector3(.10, .05, -.05), Vector3(0, 0, 90)); M.add(n, M.rbox(Vector3(.012, .045, .010), .004), red, Vector3(.118, .06, -.05), Vector3(35, 0, 0))
			M.add(n, M.rbox(Vector3(.05, .15, .06), .022), dk, Vector3(0, -.12, .06), Vector3(-15, 0, 0)); tip.position = Vector3(0, .03, -.62)
			if hands: hand(n, Vector3(0, -.12, .08), Vector3(15, 0, 0)); hand(n, Vector3(-.01, -.05, -.26), Vector3(20, -20, 0), true, -1)
		"rayo":
			var vi := M.mat(Color("7a4dff"), .25); var gl := M.mat(Color("7dffd9"), .3, 0, 2.0)
			M.add(n, M.rbox(Vector3(.19, .20, .44), .085), cr, Vector3(0, .02, -.04)); M.add(n, M.rbox(Vector3(.10, .09, .40), .04), vi, Vector3(0, .13, -.02)); M.add(n, M.cyl(.05, .07, .32, 20), vi, Vector3(0, .02, -.40), Vector3(-90, 0, 0))
			for k in 4: M.add(n, M.tor(.075 - k * .006, .115 - k * .010), gl if k % 2 else ye, Vector3(0, .02, -.32 - k * .075), Vector3(90, 0, 0))
			M.add(n, M.sph(.055), gl, Vector3(0, .02, -.60)); M.add(n, M.sph(.075), M.mat(Color(.49, 1, .85, .35), .1, 0, .6), Vector3(.0, .21, .04)); M.add(n, M.sph(.04), M.mat(Color("ff5fa2"), .3, 0, 1.2), Vector3(0, .21, .04))
			for s in [-1, 1]: M.add(n, M.rbox(Vector3(.03, .16, .22), .014), ye, Vector3(.115 * s, .04, .08), Vector3(0, 0, -22 * s))
			M.add(n, M.rbox(Vector3(.05, .15, .06), .022), dk, Vector3(0, -.13, .06), Vector3(-15, 0, 0)); tip.position = Vector3(0, .02, -.64)
			if hands: hand(n, Vector3(0, -.13, .08), Vector3(15, 0, 0)); hand(n, Vector3(-.01, -.08, -.28), Vector3(20, -20, 0), true, -1)
	detail(n, Data.TOOLS[i][9])
	return n

## Tornillos, mangueras, relojes, pegatinas... lo que hace que parezcan de verdad
static func detail(n: Node3D, id: String) -> void:
	var st := M.mat(Color("cfd7e0"), .22, .85); var dk := M.mat(Color("2c2140"), .45); var bk := M.mat(Color("17121f"), .8); var ye := M.mat(Color("ffd23f"), .4); var red := M.mat(Color("ea4335"), .4); var pk := M.mat(Color("ff5fa2"), .3); var cu := M.mat(Color("d98a4a"), .28, .8); var cr := M.mat(Color("fff3e0"), .4)
	match id:
		"espatula":
			for k in 4: M.add(n, M.tor(.026, .034), dk, Vector3(0, 0, -.115 + k * .022), Vector3(90, 0, 0), Vector3(1.05, 1, .98))
			M.add(n, M.cyl(.030, .030, .022, 18), st, Vector3(0, 0, .135), Vector3(90, 0, 0)); M.add(n, M.tor(.012, .020), st, Vector3(0, 0, .158), Vector3(0, 0, 90))
			for s in [-1, 1]: M.bolt(n, Vector3(.018 * s, .010, -.262), Vector3.ZERO, .007)
			M.tag(n, "PORTERÍA", Vector3(0, .0305, .015), Vector3(-90, 90, 0), .62); M.add(n, M.tube([Vector3(-.05, .008, -.40), Vector3(-.02, .016, -.43), Vector3(.02, .010, -.41), Vector3(.05, .012, -.46)], .010), pk)
		"rasqueta":
			for s in [-1, 1]: M.add(n, M.tube([Vector3(0, .0, -.70), Vector3(.09 * s, .012, -.78), Vector3(.20 * s, .02, -.86)], .011), st); for q in [.10, .24]: M.bolt(n, Vector3(q * s, .034, -.87), Vector3.ZERO, .011)
			for k in 7: M.add(n, M.tor(.019, .0265), red if k % 2 else cr, Vector3(0, 0, -.42 + k * .0135), Vector3(90, 0, 0))
			for k in 6: M.add(n, M.tor(.019, .028), bk, Vector3(0, 0, .02 + k * .03), Vector3(90, 0, 0))
			M.add(n, M.sph(.032), red, Vector3(0, 0, .30)); M.tag(n, "RASCATOR XL", Vector3(0, .034, -.845), Vector3(-90, 0, 0), .8); M.add(n, M.tube([Vector3(.05, .0, -.97), Vector3(.10, .012, -1.0), Vector3(.17, .004, -.98)], .013), pk)
		"vapor":
			M.gauge(n, Vector3(-.005, .125, .115), Vector3(52, 0, 0), .034); M.add(n, M.tube([Vector3(-.07, .15, -.10), Vector3(-.115, .10, -.20), Vector3(-.075, .02, -.34), Vector3(-.03, .02, -.46)], .013, 10, 16), bk)
			for k in 10: M.add(n, M.cyl(.0055, .0055, .004, 8), bk, Vector3(cos(k * 1.26) * .036, .03 + sin(k * 1.26) * .036, -.44 - (k % 2) * .025), Vector3(0, 0, rad_to_deg(k * 1.26) - 90))
			var v := Node3D.new(); v.position = Vector3(.0, .262, -.02); n.add_child(v); M.add(v, M.tor(.026, .036), red); for a in 3: M.add(v, M.rbox(Vector3(.056, .006, .008), .003, 2), red, Vector3.ZERO, Vector3(0, a * 60, 0))
			M.add(n, M.cyl(.008, .008, .04, 8), st, Vector3(0, .245, -.02)); M.add(n, M.tor(.070, .082), cu, Vector3(0, .17, -.075), Vector3(90, 0, 0)); M.add(n, M.tor(.070, .082), cu, Vector3(0, .17, .075), Vector3(90, 0, 0)); M.tag(n, "¡QUEMA!", Vector3(-.0885, .055, -.03), Vector3(0, -90, 0), .7, Color.WHITE, Color("ea4335"))
			for q in [[-.06, .1], [.06, .1], [-.06, -.16], [.06, -.16]]: M.bolt(n, Vector3(q[0], .116, q[1]), Vector3.ZERO, .008)
		"aspira":
			M.add(n, M.tube([Vector3(-.07, -.06, .06), Vector3(-.17, -.05, -.06), Vector3(-.15, .0, -.26), Vector3(-.05, .0, -.40)], .026, 12, 22), bk); M.gauge(n, Vector3(.0, .125, .175), Vector3(48, 0, 0), .036)
			for k in 5: M.add(n, M.rbox(Vector3(.006, .012, .10), .003, 2), bk, Vector3(-.1, -.055 + k * .018, .06))
			M.add(n, M.tor(.080, .094), st, Vector3(0, .185, -.17), Vector3(90, 0, 0)); M.add(n, M.tor(.080, .094), st, Vector3(0, .185, .05), Vector3(90, 0, 0)); M.tag(n, "TRAGA-3000", Vector3(-.1055, .058, -.13), Vector3(0, -90, 0), .72)
			for s in [-1, 1]: M.add(n, M.sph(.014, 12), M.mat([Color("4fe08a"), Color("ff4f5f")][(s + 1) / 2], .3, 0, 1.6), Vector3(.045 * s, .118, .135)); M.bolt(n, Vector3(.07 * s, .118, -.20), Vector3.ZERO, .009)
			for k in 8: M.bolt(n, Vector3(cos(k * TAU / 8) * .128, .02 + sin(k * TAU / 8) * .128, -.738), Vector3(-90, 0, 0), .007)
		"canon":
			M.gauge(n, Vector3(-.055, .135, .09), Vector3(55, 0, 0), .032); M.gauge(n, Vector3(.055, .135, .09), Vector3(55, 0, 0), .032)
			for s in [-1, 1]:
				M.add(n, M.tube([Vector3(.12 * s, .10, -.17), Vector3(.13 * s, .07, -.27), Vector3(.09 * s, .06, -.36), Vector3(.07 * s, .04, -.46)], .010), cu)
				for k in 3: M.add(n, M.tor(.046, .058), st, Vector3(.12 * s, .10, -.14 + k * .09), Vector3(90, 0, 0))
			for k in 6: M.add(n, M.rbox(Vector3(.225, .010, .010), .004, 2), st, Vector3(0, .02, -.30 - k * .035), Vector3(0, 0, k * 30)); 
			for k in 9: M.bolt(n, Vector3(cos(k * TAU / 9) * .095, .02 + sin(k * TAU / 9) * .095, .125), Vector3(90, 0, 0), .009)
			M.tag(n, "-80 ºC", Vector3(-.113, .02, -.03), Vector3(0, -90, 0), .85, Color.WHITE, Color("1f6fd6")); M.add(n, M.rbox(Vector3(.05, .012, .05), .005), dk, Vector3(0, .165, -.10)); M.add(n, M.cyl(.075, .075, .02, 24), dk, Vector3(0, .02, .125), Vector3(90, 0, 0))
		"rodillo":
			for s in [-1, 1]:
				M.add(n, M.cyl(.055, .048, .03, 20), st, Vector3(.24 * s, .0, -.625), Vector3(90, 0, 0)); M.add(n, M.cyl(.043, .043, .012, 20), M.mat(Color("fff6cf"), .3, 0, 1.4), Vector3(.24 * s, .0, -.612), Vector3(90, 0, 0)); M.add(n, M.tube([Vector3(.30 * s, .06, -.72), Vector3(.40 * s, .16, -.70), Vector3(.40 * s, .20, -.86), Vector3(.40 * s, .24, -.92)], .022), st)
				M.add(n, M.rbox(Vector3(.30, .03, .34), .012), M.mat(Color("ea4335"), .35), Vector3(.48 * s, .09, -1.05), Vector3(-8, 0, 0)); M.add(n, M.cyl(.036, .036, .13, 18), bk, Vector3(.20 * s, .10, -.02), Vector3(0, 0, 90)); M.add(n, M.tube([Vector3(.14 * s, .10, -.03), Vector3(.10 * s, .02, -.20), Vector3(.12 * s, .06, -.62)], .006, 8), bk)
			M.gauge(n, Vector3(0, .125, -.70), Vector3(35, 0, 0), .05); M.tag(n, "1234 CHI", Vector3(0, .012, -.612), Vector3.ZERO, 1.5, Color("17121f"), Color.WHITE); for k in 5: M.add(n, M.rbox(Vector3(.30, .010, .012), .004, 2), bk, Vector3(0, -.05 - k * .022, -.628))
			M.add(n, M.rbox(Vector3(.10, .035, .05), .012), dk, Vector3(0, .115, -.02)); M.add(n, M.sph(.014, 12), M.mat(Color("ff4f5f"), .3, 0, 1.8), Vector3(0, .137, -.02))
		"rayo":
			for s in [-1, 1]:
				M.add(n, M.tube([Vector3(.09 * s, .09, .12), Vector3(.14 * s, .12, -.04), Vector3(.10 * s, .10, -.22), Vector3(.05 * s, .05, -.33)], .009), M.mat(Color("ff5fa2"), .3, 0, 1.3)); M.add(n, M.tube([Vector3(.07 * s, -.05, .10), Vector3(.12 * s, -.08, -.06), Vector3(.06 * s, -.03, -.28)], .008), bk)
				for k in 3: M.add(n, M.rbox(Vector3(.008, .05, .012), .003, 2), bk, Vector3(.097 * s, .0, -.02 - k * .03), Vector3(20, 0, 0))
			M.gauge(n, Vector3(0, .165, .165), Vector3(60, 0, 0), .034); M.add(n, M.cyl(.004, .004, .14, 6), st, Vector3(.05, .25, .10), Vector3(0, 0, -12)); M.add(n, M.sph(.012, 10), M.mat(Color("ff4f5f"), .3, 0, 2), Vector3(.064, .32, .10)); M.tag(n, "NO MIRAR", Vector3(-.0965, .03, .05), Vector3(0, -90, 0), .66, Color.WHITE, Color("7a4dff"))
			for k in 5: M.add(n, M.tor(.052, .060), cu, Vector3(0, .02, -.215 - k * .011), Vector3(90, 0, 0))
