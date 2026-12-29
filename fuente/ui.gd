class_name UI
extends CanvasLayer
## Marcadores, tienda, diálogos, menú y controles táctiles.
signal play
signal shop_toggled(open)
signal end_next
signal quality
signal choice(i)
signal pause
signal interact
const INK := Color("3b1736")
const PANEL := Color("fff3e6")
const PINK := Color("ff5fa2")
const MINT := Color("38c9a4")
const YEL := Color("ffd23f")
const GREY := Color("eadfdb")
var root: Control
var hud: Control
var player: Player
var fl: Font
var fn: Font
var lb_n: Label
var lb_s: Label
var lb_h: Label
var bar: ProgressBar
var lb_m: Label
var coin: TextureRect
var bagbar: ProgressBar
var lb_b: Label
var slots := []
var hint: Label
var toast_l: Label
var toast_t := 0.0
var cross: Control
var shop: Panel
var shop_sc: ScrollContainer
var grid: GridContainer
var rows := []
var shop_tab := 0
var shop_tabs := []
var gaps := []
var lb_bad: Label
var fab: Factory
var story: Story
var games: Games
var secrets: Secrets
var build_m: Build
var lb_mis: Label
var lb_ord: Label
var bar_ord: ProgressBar
var prompt: Button
var prompt_t := ""
var bb: Control
var bb_i: Label
var bb_b := []
var bb_u: Button
var bb_s: Button
var bb_g: Button
var bb_a: Button
var btn_build: Button
var lb_game: Label
var end_c: Button
var end_d: Button
var lb_goal: Label
var goal := ""
var bola_l: Label
var menu_r: Label
var radio_rows: Array = []
var radio_note: Label
var shop_m: Label
var shop_x: Button
var btn_shop: Button
var menu: Control
var menu_b: Button
var menu_snd: Button
var menu_sens: HSlider
var dlg: Button
var dlg_i: TextureRect
var dlg_w: Label
var dlg_x: Label
var queue := []
var dlg_t := 0.0
var pops := []
var pop_layer: Control
var shown_m := 0.0
var touch := false
var bola: Node = null
var btn_jump: Control
var btn_pause: Button
var btn_put: Button
var btn_back: Button
var jump_id := -1
var menu_c: Button
var lb_coop: Label
var js_id := -1
var js_o := Vector2.ZERO
var js_p := Vector2.ZERO
var look_id := -1
var use_id := -1
var use_btn: Control
var rf := 0.0
var seek := -1
var seek_n := 0
var seek_d := 0.0
var radio: Panel
var radio_l: VBoxContainer
var radio_sc: ScrollContainer
var radio_s: Label
var radio_e: LineEdit
var radio_ok: Button
var radio_x: Button
var radio_v: HSlider
var radio_b := []
var btn_radio: Button
var lb_song: Label
var menu_q: Button
var menu_e: Button
var menu_x: Button
var menu_p: Button
var menu_t: Button
var waiting := false
var wait_t := 0.0
var splat: Control
var splats := []
var end_ui: Control
var end_l: Label
var end_b: Button

func box(c: Color, r := 14, bw := 3, sh := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.set_corner_radius_all(r); s.set_border_width_all(bw); s.border_color = INK; s.border_width_bottom = bw + sh; return s
func label(t: String, z: int, f: Font, c: Color, o := 0) -> Label:
	var l := Label.new(); l.text = t; l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", z); l.add_theme_color_override("font_color", c); l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if o: l.add_theme_constant_override("outline_size", o); l.add_theme_color_override("font_outline_color", INK)
	return l
func button(t: String, c: Color, z := 18) -> Button:
	var b := Button.new(); b.text = t; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_override("font", fl); b.add_theme_font_size_override("font_size", z); paint(b, c); return b
func paint(b: Button, c: Color) -> void:
	if b.has_meta("c") and b.get_meta("c") == c: return
	b.set_meta("c", c)
	for s in [["normal", c], ["hover", c.lightened(.25)], ["pressed", c.darkened(.08)], ["disabled", c]]: b.add_theme_stylebox_override(s[0], box(s[1], 14, 3, 0 if s[0] == "pressed" else 3))
	for s in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]: b.add_theme_color_override(s, INK)
func pic(n: String, s: float) -> TextureRect:
	var t := TextureRect.new(); t.texture = load("res://icons/%s.png" % n); t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; t.size = Vector2(s, s); t.mouse_filter = Control.MOUSE_FILTER_IGNORE; return t
func pbar(c: Color) -> ProgressBar:
	var b := ProgressBar.new(); b.show_percentage = false; b.max_value = 1.0; b.step = .0001; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.add_theme_stylebox_override("background", box(Color(1, 1, 1, .6), 11)); b.add_theme_stylebox_override("fill", box(c, 11)); return b

func build() -> void:
	fl = load("res://fonts/lilita.woff2"); fn = load("res://fonts/nunito.woff2")
	touch = OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")
	if OS.has_feature("web") and not touch: touch = str(JavaScriptBridge.eval("matchMedia('(pointer: coarse)').matches && navigator.maxTouchPoints > 0 ? 'si' : 'no'")) == "si"
	if touch: get_window().content_scale_factor = 1.35
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(root)
	var th := Theme.new(); th.default_font = fn; root.theme = th
	hud = Control.new(); hud.set_anchors_preset(Control.PRESET_FULL_RECT); hud.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hud)
	lb_n = label("1.000.000", 58, fl, Color.WHITE, 16); lb_s = label("", 16, fl, Color.WHITE, 7); bar = pbar(PINK); lb_m = label("0 €", 38, fl, YEL, 13); coin = pic("coin", 44); bagbar = pbar(PINK); lb_b = label("", 17, fl, Color.WHITE, 8); hint = label("", 15, fn, Color.WHITE, 6); toast_l = label("", 26, fl, YEL, 12)
	for l in [bar, bagbar, lb_n, lb_s, lb_m, coin, lb_b, hint, toast_l]: hud.add_child(l)
	lb_h = label("", 26, fl, Color("7dffd9"), 12); hud.add_child(lb_h)
	for l in [lb_n, lb_s, lb_b, toast_l, lb_h]: l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for i in Data.TOOLS.size():
		var b := button("", GREY); b.pressed.connect(func(): G.buy_tool(i) if i < G.owned else open_shop(true)); hud.add_child(b); var p := pic(Data.TOOLS[i][1], 32); p.position = Vector2(8, 7); b.add_child(p); var k := label(str(i + 1), 14, fl, INK); k.position = Vector2(6, 2); b.add_child(k); slots.append([b, p])
	splat = Control.new(); splat.set_anchors_preset(Control.PRESET_FULL_RECT); splat.mouse_filter = Control.MOUSE_FILTER_IGNORE; splat.draw.connect(_draw_splat); hud.add_child(splat); hud.move_child(splat, 0)
	cross = Control.new(); cross.mouse_filter = Control.MOUSE_FILTER_IGNORE; cross.draw.connect(func(): cross.draw_circle(Vector2.ZERO, 5, INK); cross.draw_circle(Vector2.ZERO, 3, Color.WHITE)); hud.add_child(cross)
	pop_layer = Control.new(); pop_layer.set_anchors_preset(Control.PRESET_FULL_RECT); pop_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE; pop_layer.draw.connect(_draw_pops); hud.add_child(pop_layer)
	btn_shop = button("Tienda", YEL, 20); btn_shop.pressed.connect(func(): open_shop(true)); hud.add_child(btn_shop)
	use_btn = Control.new(); use_btn.visible = touch; use_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE; use_btn.draw.connect(_draw_touch); hud.add_child(use_btn)
	btn_pause = button("II", PANEL, 20); btn_pause.visible = touch; btn_pause.pressed.connect(func(): pause.emit()); hud.add_child(btn_pause)
	btn_put = button("Poner", YEL, 22); btn_put.visible = false; btn_put.pressed.connect(func(): build_m.click()); hud.add_child(btn_put)
	btn_back = button("Atrás", PANEL, 18); btn_back.visible = false; btn_back.pressed.connect(func(): if not build_m.cancel(): build_m.toggle(false)); hud.add_child(btn_back)
	lb_coop = label("", 16, fl, Color("7dffd9"), 8); lb_coop.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; hud.add_child(lb_coop)
	lb_bad = label("", 17, fl, Color("ff7a6b"), 8); lb_bad.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; hud.add_child(lb_bad)
	lb_mis = label("", 16, fl, Color.WHITE, 8); lb_mis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; hud.add_child(lb_mis); bar_ord = pbar(YEL); hud.add_child(bar_ord); lb_ord = label("", 14, fl, Color.WHITE, 7); hud.add_child(lb_ord)
	lb_goal = label("", 21, fl, YEL, 10); lb_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hud.add_child(lb_goal)
	prompt = button("", YEL, 19); prompt.pressed.connect(func(): interact.emit()); prompt.visible = false; hud.add_child(prompt)
	lb_game = label("", 40, fl, YEL, 14); lb_game.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; hud.add_child(lb_game)
	btn_build = button("Construir" + ("" if touch else "  [B]"), MINT, 17); btn_build.pressed.connect(func(): build_m.toggle(not build_m.on)); hud.add_child(btn_build)
	_build_bar()
	btn_radio = button("Radio" + ("" if touch else "  [R]"), PANEL, 17); btn_radio.pressed.connect(func(): open_radio(true)); hud.add_child(btn_radio); lb_song = label("", 15, fl, Color.WHITE, 7); hud.add_child(lb_song)
	_dialog(); _shop(); _radio(); _menu()
	get_viewport().size_changed.connect(_layout); _layout()
	G.say.connect(func(k): for l in Data.LINES[k]: queue.append(l))
	G.changed.connect(refresh); refresh(); shown_m = G.money

func _dialog() -> void:
	dlg = button("", PANEL); dlg.visible = false; dlg.pressed.connect(_next); hud.add_child(dlg)
	dlg_i = pic("student", 76); dlg_i.position = Vector2(12, 12); dlg.add_child(dlg_i); dlg_w = label("", 17, fl, Color("c22a78")); dlg_w.position = Vector2(98, 9); dlg.add_child(dlg_w)
	dlg_x = label("", 16, fn, INK); dlg_x.position = Vector2(98, 31); dlg_x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; dlg_x.add_theme_constant_override("line_spacing", -2); dlg_x.custom_minimum_size = Vector2(330, 0); dlg.add_child(dlg_x)
func _next() -> void:
	if queue.is_empty(): dlg.visible = false; return
	var l: Array = queue.pop_front(); dlg.visible = true; dlg_i.texture = load("res://icons/%s.png" % l[0]); dlg_w.text = l[1]; dlg_x.text = l[2]; dlg_x.visible_ratio = 0; dlg_t = 8.5; Sfx.play("click", -10.0)

func _build_bar() -> void:
	bb = Control.new(); bb.mouse_filter = Control.MOUSE_FILTER_IGNORE; bb.visible = false; hud.add_child(bb)
	bb_i = label("", 18, fl, Color.WHITE, 8); bb_i.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bb.add_child(bb_i)
	var ks := [""] + Factory.ORDER
	for i in ks.size():
		var b := button("", PANEL); b.pressed.connect(func(): build_m.choose(ks[i])); bb.add_child(b); var p := pic("raising-hands" if i == 0 else Factory.KIND[ks[i]][1], 40); p.position = Vector2(12, 9); b.add_child(p); var n := label(str(i + 1), 14, fl, INK); n.position = Vector2(6, 2); b.add_child(n); var q := label("", 15, fl, Color("0c7a5e")); q.position = Vector2(18, 41); q.size = Vector2(40, 18); q.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; b.add_child(q); bb_b.append([b, q, ks[i]])
	bb_u = button("", YEL, 17); bb_u.pressed.connect(func(): build_m.do_up()); bb_s = button("", PINK, 17); bb_s.pressed.connect(func(): build_m.do_sell()); bb_g = button("Guardar" + ("" if touch else " [G]"), PANEL, 17); bb_g.pressed.connect(func(): build_m.do_sell(false)); bb_a = button("Montar solo" + ("" if touch else " [M]"), MINT, 17); bb_a.pressed.connect(func(): build_m.do_auto())
	for b in [bb_u, bb_s, bb_g, bb_a]: bb.add_child(b)
func build_ui(o: bool) -> void: bb.visible = o; bagbar.visible = not o; lb_b.visible = not o; dlg.modulate.a = 0.0 if o else 1.0
func _build_tick() -> void:
	bb_i.text = build_m.info()
	for r in bb_b: paint(r[0], PINK if r[2] == build_m.sel else PANEL); var n: int = (int(G.belt_m) if r[2] == "belt" else fab.stored(r[2])) if r[2] != "" else 0; r[1].text = str(n) if n > 0 else ""
	var t: Dictionary = build_m.target; var has_t := not t.is_empty(); bb_u.visible = has_t and fab.up_price(t) < INF; bb_s.visible = has_t; bb_g.visible = has_t; bb_a.visible = not has_t and (not G.store.is_empty() or not fab.has("belt"))
	if has_t: bb_u.text = "Mejorar %s" % G.eur(fab.up_price(t)) + ("" if touch else " [U]"); paint(bb_u, YEL if G.money >= fab.up_price(t) else GREY); bb_s.text = "Vender %s" % G.eur(fab.sell_price(t)) + ("" if touch else " [X]")
func _shop() -> void:
	shop = Panel.new(); shop.visible = false; shop.add_theme_stylebox_override("panel", box(PANEL, 22, 4, 5)); root.add_child(shop)
	var t := label("Tienda", 30, fl, INK); t.position = Vector2(24, 14); shop.add_child(t); shop_m = label("", 28, fl, Color("0c7a5e")); shop_m.position = Vector2(150, 16); shop.add_child(shop_m)
	shop_x = button("Cerrar", PINK, 18); shop_x.pressed.connect(func(): open_shop(false)); shop.add_child(shop_x)
	shop_sc = ScrollContainer.new(); shop_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; shop_sc.position = Vector2(20, 66); shop.add_child(shop_sc)
	grid = GridContainer.new(); grid.columns = 2; grid.add_theme_constant_override("h_separation", 12); grid.add_theme_constant_override("v_separation", 8); shop_sc.add_child(grid)
	for i in 2: var b := button(["Equipo", "Fábrica"][i], PINK, 19); b.pressed.connect(func(): shop_tab = i; shop_sc.scroll_vertical = 0; refresh()); shop.add_child(b); shop_tabs.append(b)
	var ks: Array = Data.UPS.keys().filter(func(k): return not k in Data.FAB)
	for i in Data.TOOLS.size():
		rows.append(_row(Data.TOOLS[i][1], Data.TOOLS[i][0], Data.TOOLS[i][8], func(): if G.buy_tool(i): Sfx.play("buy", -7.0); refresh())); rows[-1].i = i
		if i < ks.size(): _urow(ks[i])
		else: var e := Control.new(); grid.add_child(e); gaps.append(e)
	for k in Data.FAB: _urow(k); rows[-1].t = 1
func _urow(k: String) -> void:
	var u: Array = Data.UPS[k]; rows.append(_row(u[1], u[0], u[5], func(): if G.buy_up(k): Sfx.play("buy", -7.0); refresh())); rows[-1].k = k
func _row(ic: String, n: String, tx: String, f: Callable) -> Dictionary:
	var b := button("", Color.WHITE); b.custom_minimum_size = Vector2(430, 59); b.pressed.connect(f); b.mouse_filter = Control.MOUSE_FILTER_PASS; grid.add_child(b)
	var p := pic(ic, 42); p.position = Vector2(12, 7); b.add_child(p); var a := label(n, 18, fl, INK); a.position = Vector2(66, 5); b.add_child(a); var d := label(tx, 14, fn, Color("6d4a66")); d.position = Vector2(66, 28); d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; d.custom_minimum_size = Vector2(230, 0); d.add_theme_constant_override("line_spacing", -3); b.add_child(d)
	var c := label("", 20, fl, INK); c.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; c.position = Vector2(284, 27); c.size = Vector2(130, 26); b.add_child(c); var l := label("", 15, fl, Color("8a6a80")); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l.position = Vector2(294, 6); l.size = Vector2(120, 20); b.add_child(l)
	return {"b": b, "p": p, "c": c, "l": l, "i": -1, "k": "", "t": 0}
func open_shop(o: bool) -> void:
	if shop.visible == o or menu.visible or radio.visible: return
	shop.visible = o; Sfx.play("click", -8.0); refresh(); shop_toggled.emit(o)

func _radio() -> void:
	radio = Panel.new(); radio.visible = false; radio.add_theme_stylebox_override("panel", box(PANEL, 22, 4, 5)); root.add_child(radio)
	var t := label("Radio", 30, fl, INK); t.position = Vector2(24, 14); radio.add_child(t); radio_s = label("", 16, fn, Color("6d4a66")); radio_s.position = Vector2(24, 54); radio_s.clip_text = true; radio.add_child(radio_s)
	radio_x = button("Cerrar", PINK, 18); radio_x.pressed.connect(func(): open_radio(false)); radio.add_child(radio_x)
	var v := label("Volumen", 16, fl, INK); v.position = Vector2(130, 22); radio.add_child(v); radio_v = HSlider.new(); radio_v.max_value = 1.0; radio_v.step = .02; radio_v.value = G.music_vol; radio_v.position = Vector2(204, 20); radio_v.size = Vector2(150, 26); radio_v.value_changed.connect(func(x): G.music_vol = x; Sfx.apply()); radio.add_child(radio_v)
	radio_sc = ScrollContainer.new(); radio_sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; radio_sc.position = Vector2(20, 84); radio.add_child(radio_sc); radio_l = VBoxContainer.new(); radio_l.add_theme_constant_override("separation", 7); radio_sc.add_child(radio_l)
	radio_e = LineEdit.new(); radio_e.placeholder_text = "Busca: rock, jazz, tu ciudad..."; radio_e.add_theme_font_size_override("font_size", 16); radio_e.add_theme_stylebox_override("normal", box(Color.WHITE, 12)); radio_e.add_theme_stylebox_override("focus", box(Color.WHITE, 12)); radio_e.add_theme_color_override("font_color", INK); radio_e.add_theme_color_override("font_placeholder_color", Color("8a6a80")); radio_e.add_theme_color_override("caret_color", INK); radio.add_child(radio_e)
	radio_ok = button("Poner", YEL, 16); radio.add_child(radio_ok)
	radio_e.text_changed.connect(func(_x): _rlist()); radio_ok.pressed.connect(_rgo); radio_e.text_submitted.connect(func(_x): _rgo())
	Radio.state.connect(func(_m): _rstate())
	if G.station.begins_with("http") and G.ups.radio > 0 and not Radio.web(): tune(G.station)
	elif G.station.begins_with("http"): G.station = "calma"; Sfx.apply()
func _rgo() -> void:
	var q := radio_e.text.strip_edges()
	if q.begins_with("http"): tune(q)
	elif radio_b.size() > 0 and q != "": tune(radio_b[0][1])
	radio_e.release_focus()
func _rlist() -> void:
	for c in radio_l.get_children(): c.queue_free()
	radio_b = []; var lv: int = G.ups.radio; var q := radio_e.text.strip_edges() if lv > 0 else ""; radio_e.visible = lv > 0; radio_ok.visible = radio_e.visible; var ls: Array = []; var note := ""
	if q == "" or q.begins_with("http"):
		_rrow("Música tranquila", "La del juego", "calma"); _rrow("Silencio", "Solo el ruido del chicle", "nada")
		if lv > 0: _rrow("Radio Verbena", "Pachanga del barrio", "pachanga"); _rrow("Muiñeira FM", "Gaita y bombo", "muineira")
		if lv > 0: ls = Radio.LIST.slice(0, [0, 9, 18, 99][lv])
	else: ls = Radio.search(q)
	if lv == 0:
		var bt := button("Comprar transistor  %s" % G.eur(G.up_cost("radio")), YEL if G.money >= G.up_cost("radio") else GREY, 19); bt.custom_minimum_size = Vector2(440, 52); bt.pressed.connect(func():
			if G.buy_up("radio"): Sfx.play("buy", -6.0); _layout(); _rlist()
			else: radio_s.text = "Te faltan " + G.eur(G.up_cost("radio") - G.money))
		radio_l.add_child(bt); note = "Con el transistor sintonizas más emisoras."
	elif q != "" and ls.is_empty() and not q.begins_with("http"): note = "No encuentro ninguna con ese nombre."
	elif q == "" and lv < 3: note = "Mejora el transistor para tener más presintonías. El buscador ya llega a todas."
	for s in ls: _rrow(s[0], s[1], s[2])
	if note != "": var n := label(note, 16, fn, Color("6d4a66")); n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; n.custom_minimum_size = Vector2(430, 0); radio_l.add_child(n)
	_rstate()
func _rrow(a: String, b: String, id: String) -> void:
	var r := button("", Color.WHITE); r.custom_minimum_size = Vector2(440, 48); r.mouse_filter = Control.MOUSE_FILTER_PASS; r.pressed.connect(tune.bind(id)); radio_l.add_child(r)
	var l := label(a.left(30), 18, fl, INK); l.position = Vector2(16, 11); r.add_child(l); var k := label(b.left(24), 14, fn, Color("6d4a66")); k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; k.position = Vector2(180, 13); k.size = Vector2(244, 20); r.add_child(k); radio_b.append([r, id])
func tune(id: String) -> void:
	G.station = id
	if G.station.begins_with("http"): Radio.tune(G.station, _rname()); Sfx.play("static", -9.0, 1.0, 300)
	else: Radio.off()
	Sfx.apply(); _rstate()
func _rname() -> String:
	if G.station == "calma": return "Música tranquila"
	if G.station == "nada": return "Silencio"
	if G.station == "pachanga": return "Radio Verbena"
	if G.station == "muineira": return "Muiñeira FM"
	for s in Radio.big: if s[2] == G.station: return s[0]
	for s in Radio.LIST: if s[2] == G.station: return s[0]
	return "Tu emisora"
func _rstate() -> void:
	for r in radio_b: paint(r[0], Color("c9f5e6") if r[1] == G.station else Color.WHITE)
	radio_s.text = _rname() + (": " + Radio.msg if G.station.begins_with("http") else "")
func open_radio(o: bool) -> void:
	if radio.visible == o or menu.visible: return
	if o and shop.visible: shop.visible = false
	radio.visible = o; radio_e.text = ""; radio_e.release_focus(); Sfx.play("click", -8.0); _layout(); _rlist(); shop_toggled.emit(o)
func refresh() -> void:
	var can := 0; var canf := 0
	shop.size.y = minf(696 if shop_tab == 0 else 492, root.get_viewport_rect().size.y - 16); shop_sc.size.y = shop.size.y - 84
	for e in gaps: e.visible = shop_tab == 0
	for i in 2: paint(shop_tabs[i], PINK if shop_tab == i else GREY)
	for r in rows:
		r.b.visible = r.t == shop_tab
		var ok := false; var c := ""; var l := ""
		if r.i >= 0:
			var i: int = r.i
			if i < G.owned: c = "En mano" if i == G.tool else "Usar"; ok = true
			elif i == G.owned: c = G.eur(Data.TOOLS[i][2]); ok = G.money >= Data.TOOLS[i][2]; can += int(ok)
			else: c = G.eur(Data.TOOLS[i][2]); l = "Antes, la otra"
		else:
			l = "Nivel %d" % G.ups[r.k] if r.k != "bots" else "Tienes %d" % G.ups.bots
			if G.locked(r.k): l = "Antes, la cinta"
			if G.up_max(r.k): c = "Al máximo"
			else: c = G.eur(G.up_cost(r.k)); ok = G.money >= G.up_cost(r.k) and not G.locked(r.k); can += int(ok); canf += int(ok and r.t == 1)
		r.b.disabled = not ok; paint(r.b, (Color("c9f5e6") if r.i == G.tool else Color.WHITE) if ok else GREY); r.c.text = c; r.l.text = l; r.c.add_theme_color_override("font_color", Color("0c7a5e") if ok else Color("8a6a80"))
	btn_shop.text = ("Tienda (%d)" % can if can else "Tienda") + ("" if touch else "  [E]"); paint(btn_shop, YEL if can else GREY)
	shop_m.text = G.eur(floor(G.money)); shop_tabs[1].text = "Fábrica (%d)" % canf if canf else "Fábrica"; shop_tabs[0].text = "Equipo (%d)" % (can - canf) if can > canf else "Equipo"
	for i in slots.size(): slots[i][0].position = Vector2(root.get_viewport_rect().size.x - 16 - (mini(G.owned + 1, 8) - i) * 52, 14); slots[i][0].visible = i <= G.owned and i < Data.TOOLS.size(); paint(slots[i][0], PINK if i == G.tool else PANEL); slots[i][1].modulate = Color.WHITE if i < G.owned else Color(0, 0, 0, .3)

func _menu() -> void:
	menu = Control.new(); menu.set_anchors_preset(Control.PRESET_FULL_RECT); menu.mouse_filter = Control.MOUSE_FILTER_STOP; root.add_child(menu)
	var bg := ColorRect.new(); bg.color = Color(.23, .09, .21, .30); bg.set_anchors_preset(Control.PRESET_FULL_RECT); bg.mouse_filter = Control.MOUSE_FILTER_IGNORE; menu.add_child(bg)
	var a := label("Un millón", 104, fl, Color.WHITE, 30); a.name = "a"; menu.add_child(a); var b := label("de chicles", 104, fl, PINK, 30); b.name = "b"; menu.add_child(b)
	menu_b = button("Jugar", YEL, 32); menu_b.pressed.connect(func(): _full(); show_menu(false); play.emit()); menu.add_child(menu_b)
	menu_x = button("Salir", GREY, 18); menu_x.visible = not OS.has_feature("web"); menu_x.pressed.connect(func(): get_tree().root.propagate_notification(NOTIFICATION_WM_CLOSE_REQUEST)); menu.add_child(menu_x)
	menu_r = label("", 17, fl, YEL, 8); menu_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; menu.add_child(menu_r)
	menu_p = button("Sacar partida" if OS.has_feature("web") else "Traer partida del navegador", MINT, 18); menu_p.pressed.connect(_move_save); menu.add_child(menu_p)
	menu_t = button("Traer partida", MINT, 18); menu_t.visible = OS.has_feature("web"); menu_t.pressed.connect(func(): var w = JavaScriptBridge.get_interface("window"); if w: w.traerPartida(); waiting = true); menu.add_child(menu_t)
	menu_c = button("Jugar con colegas", PINK, 24); menu_c.visible = OS.has_feature("web"); menu_c.pressed.connect(func(): Net.panel()); menu.add_child(menu_c)
	menu_e = button("", PANEL, 18); menu_e.pressed.connect(func(): G.foes_on = not G.foes_on; _snd()); menu.add_child(menu_e)
	menu_q = button("", PANEL, 18); menu_q.pressed.connect(func(): G.high = not G.high; _snd(); quality.emit()); menu.add_child(menu_q)
	menu_snd = button("", PANEL, 18); menu_snd.pressed.connect(func(): G.sound = not G.sound; Sfx.apply(); _snd()); menu.add_child(menu_snd); _snd()
	var s := label("Sensibilidad", 17, fl, Color.WHITE, 8); s.name = "s"; menu.add_child(s); menu_sens = HSlider.new(); menu_sens.min_value = .3; menu_sens.max_value = 2.5; menu_sens.step = .05; menu_sens.value = G.sens; menu_sens.value_changed.connect(func(v): G.sens = v); menu.add_child(menu_sens)
	var h := label("Pulgar izquierdo para andar, a tope corres. Arrastra a la derecha para mirar. El botón rosa arranca" if touch else "WASD andar   Clic arrancar   E tienda   1-8 herramientas   R radio   B construir   F hablar y jugar   V verte por fuera   Mayús correr   Esc pausa", 17, fn, Color.WHITE, 7); h.name = "h"; h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; menu.add_child(h)
func _menu_layout(s: Vector2, cx: float) -> void:
	var low := s.y < 640; var y := 12.0 if low else 95.0; var a: Label = menu.get_node("a"); var b: Label = menu.get_node("b")
	var fs := 62 if low else 104; for l in [a, b]: l.add_theme_font_size_override("font_size", fs); l.add_theme_constant_override("outline_size", 20 if low else 30); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size = Vector2(s.x, fs * 1.2)
	a.position = Vector2(0, y); b.position = Vector2(0, y + fs * .95); y += fs * 2.2
	var gp := 10.0; var two := menu_c.visible
	menu_b.size = Vector2(290, 70); menu_b.position = Vector2(cx - (298 if two else 145), y); menu_c.size = Vector2(290, 70); menu_c.position = Vector2(cx + 8, y); y += 70 + gp + 4
	var r1 := [menu_snd, menu_q, menu_e]; var w1 := [150.0, 200.0, 220.0]; var x := cx - 295.0
	for i in 3: r1[i].size = Vector2(w1[i], 44); r1[i].position = Vector2(x, y); x += w1[i] + gp
	y += 44 + gp; var r2 := [menu_p]; if menu_t.visible: r2.append(menu_t)
	if menu_x.visible: r2.append(menu_x)
	x = cx - 295.0
	for q in r2: q.size = Vector2(290 if r2.size() == 2 and q == menu_p and not menu_t.visible else (150 if q != menu_x else 90), 44); q.position = Vector2(x, y); x += q.size.x + gp
	menu.get_node("s").position = Vector2(x + 6, y + 9); menu_sens.position = Vector2(x + 122, y + 8); menu_sens.size = Vector2(maxf(90, cx + 295 - x - 122), 28); y += 44 + gp
	var h: Label = menu.get_node("h"); h.size = Vector2(s.x, 26); h.position = Vector2(0, y); menu_r.size = Vector2(s.x, 26); menu_r.position = Vector2(0, y + 26)
func _snd() -> void: menu_snd.text = "Sonido: sí" if G.sound else "Sonido: no"; menu_q.text = "Gráficos: altos" if G.high else "Gráficos: rápidos"; menu_e.text = "Chicles malos: sí" if G.foes_on else "Chicles malos: no"
func _move_save() -> void:
	if OS.has_feature("web"):
		var c := G.export_code(); var w = JavaScriptBridge.get_interface("window")
		if c == "" or w == null: menu_r.text = "Aún no hay partida que llevar"
		else: w.pasarPartida(c)
		return
	if G.import_code(DisplayServer.clipboard_get()): get_tree().reload_current_scene()
	else: menu_r.text = "No hay ninguna partida copiada. En el navegador: Esc, «Sacar partida» y Copiar"
func _full() -> void: # móvil: pantalla completa y apaisado
	if touch and OS.has_feature("web"): var w = JavaScriptBridge.get_interface("window"); if w: w.pantalla()
func show_menu(o: bool) -> void:
	var rk := ""
	for k in G.best: rk += "   %s: %d" % [Games.DEF[k][1], int(G.best[k])]
	menu_r.text = "Rarezas %d de %d   Pedidos %d%s" % [G.eggs.size(), Secrets.E.size(), G.orders, rk]
	if Net.on(): menu_r.text = "Cooperativo: %d jugadores" % (Net.peers.size() + 1)
	if Net.note != "" and o: menu_r.text = Net.note; Net.note = ""
	menu.visible = o; hud.visible = not o; menu_b.text = "Seguir" if G.played > 20 else "Jugar"

func _layout() -> void:
	var s := root.get_viewport_rect().size; var cx := s.x / 2
	lb_n.position = Vector2(0, 4); lb_n.size = Vector2(s.x, 66); bar.size = Vector2(minf(420, s.x * .4), 25); bar.position = Vector2(cx - bar.size.x / 2, 72); lb_s.position = Vector2(0, 74); lb_s.size = Vector2(s.x, 22); lb_h.position = Vector2(0, 128); lb_h.size = Vector2(s.x, 32)
	coin.position = Vector2(18, 14); lb_m.position = Vector2(68, 11); btn_shop.position = Vector2(18, 68); btn_shop.size = Vector2(190, 46)
	btn_build.position = Vector2(18, 170); btn_build.size = Vector2(160, 40); lb_mis.position = Vector2(20, 218); lb_mis.custom_minimum_size = Vector2(230, 0); lb_mis.size = Vector2(230, 40); bar_ord.position = Vector2(18, 268); bar_ord.size = Vector2(230, 24); lb_ord.position = Vector2(28, 270)
	lb_goal.position = Vector2(0, 96); lb_goal.size = Vector2(s.x, 28)
	prompt.size = Vector2(300, 48); prompt.position = Vector2(cx - 150, s.y * .62); lb_game.position = Vector2(0, 104); lb_game.size = Vector2(s.x, 50)
	bb_i.position = Vector2(0, s.y - 196); bb_i.size = Vector2(s.x, 50)
	for i in bb_b.size(): bb_b[i][0].size = Vector2(64, 62); bb_b[i][0].position = Vector2(cx - bb_b.size() * 35 + i * 70, s.y - 78)
	for i in 3: var b: Button = [bb_u, bb_s, bb_g][i]; b.size = Vector2([210, 200, 140][i], 44); b.position = Vector2(cx - 285 + [0, 220, 430][i], s.y - 134)
	bb_a.size = Vector2(190, 44); bb_a.position = Vector2(cx - 95, s.y - 134)
	lb_bad.position = Vector2(s.x - 416, 74); lb_bad.size = Vector2(400, 90)
	btn_radio.position = Vector2(18, 122); btn_radio.size = Vector2(118, 40); lb_song.position = Vector2(146, 131)
	radio.size = Vector2(500, minf(640, s.y - 24)); radio.position = (s - radio.size) / 2; radio_x.size = Vector2(100, 40); radio_x.position = Vector2(380, 14); radio_s.size = Vector2(450, 24); radio_sc.size = Vector2(466, radio.size.y - (146 if G.ups.radio > 0 else 98)); radio_e.position = Vector2(20, radio.size.y - 54); radio_e.size = Vector2(350, 38); radio_ok.position = Vector2(380, radio.size.y - 55); radio_ok.size = Vector2(100, 40)
	bagbar.size = Vector2(320, 27); bagbar.position = Vector2(cx - 160, s.y - 44); lb_b.position = Vector2(cx - 160, s.y - 43); lb_b.size = Vector2(320, 24)
	for i in slots.size(): slots[i][0].size = Vector2(48, 50); slots[i][0].position = Vector2(s.x - 16 - (mini(G.owned + 1, 8) - i) * 52, 14)
	toast_l.position = Vector2(0, s.y * .30); toast_l.size = Vector2(s.x, 34); cross.position = s / 2; hint.position = Vector2(18, 122)
	dlg.size = Vector2(minf(450, cx - 210), 108); dlg.position = Vector2(16, s.y - 124)
	if dlg.size.x < 380: dlg.size = Vector2(450, 108); dlg.position = Vector2(16, s.y - 236)
	use_btn.position = Vector2(s.x - 130, s.y - 150); btn_pause.size = Vector2(52, 50); btn_pause.position = Vector2(s.x - 68, 72)
	btn_put.size = Vector2(150, 74); btn_put.position = Vector2(s.x - 170, s.y - 240); btn_back.size = Vector2(150, 50); btn_back.position = Vector2(s.x - 170, s.y - 152)
	lb_coop.position = Vector2(s.x - 416, s.y - 30 if not touch else 128.0); lb_coop.size = Vector2(400, 24)
	if touch: lb_bad.position = Vector2(s.x - 480, 74); toast_l.position.y = s.y * .26; dlg.position = Vector2(cx - dlg.size.x / 2, s.y - 164); prompt.position = Vector2(cx - 150, s.y * .56)
	shop.size = Vector2(minf(924, s.x - 24), minf(696, s.y - 16)); shop.position = (s - shop.size) / 2; shop_x.size = Vector2(110, 42); shop_x.position = Vector2(shop.size.x - 130, 14); for i in 2: shop_tabs[i].size = Vector2(170, 42); shop_tabs[i].position = Vector2(shop.size.x * .5 - 130 + i * 178, 14)
	shop_sc.size = shop.size - Vector2(32, 84)
	var y := maxf(20, s.y * .5 - 265)
	for n in ["a", "b"]: var l: Label = menu.get_node(n); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size = Vector2(s.x, 110); l.position = Vector2(0, y + (96 if n == "b" else 0))
	_menu_layout(s, cx)
	if end_ui: _end_layout()

func add_splat() -> void:
	var s := root.get_viewport_rect().size; var e := randi() % 4
	for i in 3: splats.append({"p": [Vector2(randf() * s.x, randf_range(0, 60)), Vector2(randf() * s.x, s.y - randf_range(0, 60)), Vector2(randf_range(0, 90), randf() * s.y), Vector2(s.x - randf_range(0, 90), randf() * s.y)][(e + i) % 4], "r": randf_range(70, 150), "l": 1.0, "k": randf() * 9})
func _draw_splat() -> void:
	splat.modulate.a = .82 * (minf(1, splats[-1].l * 1.8) if splats else 0.0)
	for q in splats:
		var c := Color("8fdc2a", 1.0); splat.draw_circle(q.p, q.r, c)
		for i in 9: var a: float = i * .698 + q.k; var l: float = q.r * (.86 + .34 * absf(sin(i * 2.7 + q.k))); splat.draw_circle(q.p + Vector2.from_angle(a) * l, q.r * (.24 + .16 * absf(sin(i * 1.9 + q.k))), c); splat.draw_line(q.p, q.p + Vector2.from_angle(a) * l, c, q.r * .36)
		splat.draw_circle(q.p + Vector2(-q.r * .3, -q.r * .35), q.r * .16, Color(1, 1, 1, .5 * q.l))
func toast(t: String, c := YEL) -> void: toast_l.text = t; toast_l.add_theme_color_override("font_color", c); toast_t = 2.4
func pop(p: Vector3, t: String, c := Color.WHITE, z := 26) -> void:
	if pops.size() > 14: pops.pop_front()
	pops.append({"p": p, "t": t, "c": c, "z": z, "l": 1.0, "o": Vector2(randf_range(-26, 26), 0)})
func _draw_pops() -> void:
	var cam := root.get_viewport().get_camera_3d()
	if cam == null: return
	for q in pops:
		if cam.is_position_behind(q.p): continue
		var v: Vector2 = cam.unproject_position(q.p) + q.o + Vector2(0, -90 * (1 - q.l)); var a := minf(1, q.l * 2.5); var w := fl.get_string_size(q.t, 0, -1, q.z).x
		pop_layer.draw_string_outline(fl, v - Vector2(w / 2, 0), q.t, 0, -1, q.z, 10, Color(INK, a)); pop_layer.draw_string(fl, v - Vector2(w / 2, 0), q.t, 0, -1, q.z, Color(q.c, a))

func _process(d: float) -> void:
	if waiting: # la página devuelve el código pegado
		wait_t -= d
		if wait_t <= 0:
			wait_t = .3; var c := str(JavaScriptBridge.get_interface("window").partidaTraida())
			if c == "cancelar": waiting = false
			elif c != "":
				waiting = false
				if G.import_code(c): get_tree().reload_current_scene(); return
				menu_r.text = "Ese código no vale. Cópialo entero desde «Sacar partida»"
	shown_m = lerpf(shown_m, G.money, 1.0 - exp(-d * 9.0)); lb_m.text = G.eur(round(shown_m)); lb_n.text = G.dots(G.gums_left()); lb_h.visible = G.happy > 0; lb_h.text = "¡PAGAN DOBLE! %d s" % int(ceil(G.happy))
	var z: int = G.zone
	while z > 0 and G.left[z] == 0 and G.left[z - 1] > 0: z -= 1
	bar.value = G.clean(z); lb_s.text = "%s: %d %% limpio" % [Data.ZONES[z][0], int(G.clean(z) * 100)]
	if seek >= 0:
		var hot: Array = [["¡Quemas!", Color("ff4f3f")], ["Caliente", Color("ff8a1f")], ["Templado", Color("ffd23f")], ["Frío", Color("5ab4ff")], ["Helado", Color("9fe8ff")]][0 if seek_d < 2.5 else (1 if seek_d < 5 else (2 if seek_d < 10 else (3 if seek_d < 18 else 4)))]
		lb_s.text = "%s: quedan %d por encontrar" % [Data.ZONES[seek][0], seek_n]; bar.value = 1.0
		if G.happy <= 0: lb_h.visible = true; lb_h.text = hot[0]
		lb_h.add_theme_color_override("font_color", hot[1] if G.happy <= 0 else Color("7dffd9"))
	else: lb_h.add_theme_color_override("font_color", Color("7dffd9"))
	lb_song.text = (_rname() + ("  ·  " + Radio.title if Radio.title != "" else "  ·  " + Radio.msg)).left(58) if G.station.begins_with("http") else ""
	if fab:
		var bt := ""
		for q in fab.broken(): bt += "Avería: %s, a %d m\n" % [q.name, int(player.global_position.distance_to(q.p))]
		lb_bad.text = bt
	if story:
		var mt := story.text(); lb_mis.text = "Misión: " + mt if mt != "" else ""; var od := story.order; bar_ord.visible = not od.is_empty(); lb_ord.visible = bar_ord.visible
		if not od.is_empty(): bar_ord.value = od.got / od.need; lb_ord.text = "Pedido: %s/%s %s" % [G.dots(od.got), G.dots(od.need), Story.ST[od.st]]
	if build_m and build_m.on: _build_tick()
	if games: lb_game.text = "%s: %d puntos   %d s" % [Games.DEF[games.cur][1], games.score, int(ceil(games.time))] if games.cur != "" else ""; lb_h.visible = lb_h.visible and games.cur == ""
	lb_goal.text = goal if games == null or games.cur == "" else ""; lb_goal.visible = not bb.visible
	prompt.visible = prompt_t != "" and not bb.visible; prompt.text = prompt_t + ("" if touch else "  [F]")
	bagbar.value = float(G.bag) / G.cap(); lb_b.text = "Mochila %s / %s" % [G.dots(G.bag), G.dots(G.cap())]
	toast_t -= d; toast_l.modulate.a = clampf(toast_t * 2, 0, 1)
	for q in pops: q.l -= d * 1.1
	for q in splats: q.l -= d * .55; q.p.y += d * 26
	splats = splats.filter(func(q): return q.l > 0); splat.queue_redraw()
	pops = pops.filter(func(q): return q.l > 0); pop_layer.queue_redraw(); use_btn.queue_redraw()
	btn_put.visible = touch and build_m.on and build_m.sel != ""; btn_back.visible = touch and build_m.on; use_btn.visible = touch and not build_m.on
	lb_coop.text = "%d jugadores" % (Net.peers.size() + 1) if Net.on() else ""
	rf -= d
	if rf <= 0: rf = .25; refresh()
	if hud.visible and not shop.visible and not radio.visible:
		if dlg.visible:
			dlg_t -= d; dlg_x.visible_ratio = minf(1, dlg_x.visible_ratio + d * 48.0 / maxf(1, dlg_x.text.length()))
			if dlg_t <= 0: _next()
		elif not queue.is_empty(): _next()

# ---------- táctil ----------
const JR := 62.0
func _draw_touch() -> void:
	use_btn.draw_circle(Vector2(20, 20), 70, Color(INK, .5)); use_btn.draw_circle(Vector2(20, 20), 64, Color(PINK, .95 if use_id >= 0 else .72)); var t: Texture2D = load("res://icons/%s.png" % Data.TOOLS[G.tool][1]); use_btn.draw_texture_rect(t, Rect2(-16, -16, 72, 72), false)
	var j := Vector2(-92, 62); use_btn.draw_circle(j, 44, Color(INK, .5)); use_btn.draw_circle(j, 39, Color(MINT, .95 if jump_id >= 0 else .72)); use_btn.draw_colored_polygon(PackedVector2Array([j + Vector2(0, -20), j + Vector2(20, 6), j + Vector2(-20, 6)]), INK); use_btn.draw_rect(Rect2(j + Vector2(-8, 4), Vector2(16, 14)), INK)
	var o := (js_o if js_id >= 0 else Vector2(120, root.get_viewport_rect().size.y - 110)) - use_btn.position; var a := .30 if js_id >= 0 else .16
	use_btn.draw_circle(o, JR, Color(1, 1, 1, a)); use_btn.draw_arc(o, JR, 0, TAU, 40, Color(INK, .5), 3.0, true); use_btn.draw_circle(o + ((js_p - js_o).limit_length(JR) if js_id >= 0 else Vector2.ZERO), 28, Color(YEL if player.touch_run else Color.WHITE, .8 if js_id >= 0 else .35))
func release() -> void: # al abrir menús se sueltan todos los dedos
	js_id = -1; look_id = -1; use_id = -1; jump_id = -1
	if player: player.move_in = Vector2.ZERO; player.touch_use = false; player.touch_jump = false; player.touch_run = false
func _free_at(p: Vector2) -> bool: # ¿hay un botón debajo del dedo?
	for c in hud.find_children("*", "Button", true, false): if c.is_visible_in_tree() and c.get_global_rect().has_point(p): return false
	return true
func _input(e: InputEvent) -> void:
	if not touch: return
	if e is InputEventScreenTouch and not e.pressed or e is InputEventScreenTouch and e.canceled:
		if e.index == use_id: use_id = -1; player.touch_use = false
		if e.index == jump_id: jump_id = -1; player.touch_jump = false
		if e.index == js_id: js_id = -1; player.move_in = Vector2.ZERO; player.touch_run = false
		if e.index == look_id: look_id = -1
		return
	if menu.visible or shop.visible or radio.visible or (end_ui and bola_l == null): return
	if e is InputEventScreenTouch:
		var s := root.get_viewport_rect().size; var p: Vector2 = e.position
		if bola_l == null and not _free_at(p): return
		if use_btn.visible and bola_l == null and p.distance_to(use_btn.position + Vector2(20, 20)) < 82: use_id = e.index; player.touch_use = true
		elif use_btn.visible and bola_l == null and p.distance_to(use_btn.position + Vector2(-92, 62)) < 54: jump_id = e.index; player.touch_jump = true
		elif p.x < s.x * .42 and p.y > s.y * .3 and js_id < 0: js_id = e.index; js_o = p; js_p = p
		elif look_id < 0: look_id = e.index
	elif e is InputEventScreenDrag:
		if e.index == js_id: js_p = e.position; player.move_in = ((js_p - js_o) / JR).limit_length(1); player.touch_run = js_p.distance_to(js_o) > JR * 1.25
		elif e.index in [look_id, use_id]:
			if is_instance_valid(bola): bola.yaw -= e.relative.x * .006 * G.sens; bola.pitch = clampf(bola.pitch - e.relative.y * .003, -.7, .1)
			else: player.look(e.relative * 2.6)

# ---------- final ----------
func bola_ui(o: bool) -> void:
	end_b.visible = not o
	if o and bola_l == null: bola_l = label("", 26, fl, YEL, 12); bola_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; bola_l.mouse_filter = Control.MOUSE_FILTER_IGNORE; end_ui.add_child(bola_l)
	end_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE if o else Control.MOUSE_FILTER_STOP; end_l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not o: bola_l.text = ""
	_end_layout()
func ending() -> void:
	hud.visible = false; shop.visible = false; radio.visible = false
	end_ui = Control.new(); end_ui.set_anchors_preset(Control.PRESET_FULL_RECT); root.add_child(end_ui)
	end_l = label("", 32, fl, Color.WHITE, 13); end_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; end_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; end_ui.add_child(end_l); end_b = button("Seguir", YEL, 24); end_b.pressed.connect(func(): end_next.emit()); end_ui.add_child(end_b); _end_layout()
func ask(a: String, b: String, c: String) -> void:
	end_d = button(c, PINK, 21); end_d.pressed.connect(func(): choice.emit(2)); end_ui.add_child(end_d)
	end_b.text = a; end_c = button(b, MINT, 21); end_c.pressed.connect(func(): choice.emit(1)); end_ui.add_child(end_c); end_b.add_theme_font_size_override("font_size", 21); _end_layout()
func ask_done(t: String) -> void: end_c.queue_free(); end_c = null; end_d.queue_free(); end_d = null; end_b.text = t; _end_layout()
func _end_layout() -> void:
	var s := root.get_viewport_rect().size; end_l.custom_minimum_size = Vector2(s.x * .8, 0); end_l.size = Vector2(s.x * .8, 90); end_l.position = Vector2(s.x * .1, s.y * .68); end_b.size = Vector2(400, 62); end_b.position = Vector2(s.x / 2 - 200, s.y * .85)
	if bola_l: bola_l.position = Vector2(0, 26); bola_l.size = Vector2(s.x, 36)
	if end_c: end_b.size.x = 300; end_b.position.x = s.x / 2 - 470; end_c.size = Vector2(300, 62); end_c.position = Vector2(s.x / 2 - 150, s.y * .85); end_d.size = Vector2(300, 62); end_d.position = Vector2(s.x / 2 + 170, s.y * .85)
