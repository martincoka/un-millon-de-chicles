extends Node
## Estado de la partida, economía y guardado.
signal changed
signal say(key)
signal tool_changed
signal happy_hour
const SAVE := "user://chicles3d_v3.json"
var money := 0.0
var bag := 0            # pegotes en la mochila
var bag_value := 0.0
var tool := 0
var owned := 1          # herramientas compradas, en orden
var ups := {}
var alive := []          # PackedByteArray por zona, null si aún no existe
var totals := []
var left := []
var bosses := {}         # pegotones ya reventados
var happy := 0.0         # segundos de pago doble
var happy_in := 260.0
var nz := Data.ZONES.size()
var zone := 0           # zona activa (la última abierta)
var said := {}
var sound := true
var finished := false
var played := 0.0
var round_n := 0
var sens := 1.0
var station := "calma"      # "calma", "nada" o la dirección de una emisora
var music_vol := .6
var high := true
var foes_on := true
var hid_left := 0
var placed := []          # piezas de la fábrica colocadas en la zona
var store := []           # piezas guardadas
var belt_m := 0.0         # metros de cinta guardados
var next_id := 0
var mission := 0
var orders := 0
var eggs := {}           # rarezas encontradas
var best := {}           # récords de minijuegos
var talks := 0
var endings := {}
var hid := {}            # chicles escondidos ya encontrados
var saving := true
var guest := false       # en la partida de otro: aquí no se guarda ni se cobra solo
var _s := 0.0

func _blank() -> void:
	alive = []; totals = []; left = []; bosses = {}; hid = {}; happy = 0.0; happy_in = 260.0
	for z in nz: alive.append(null); totals.append(1); left.append(1)
	for k in Data.UPS: ups[k] = 0
func _ready() -> void:
	_blank()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"): saving = false
	if saving: load_game()

func cap() -> int: return int(round(20.0 * pow(1.45, ups.cap)))
func reach() -> float: return 1.0 + 0.05 * ups.reach
func power() -> float: return pow(Data.POW, ups.pow)
func speed() -> float: return 4.6 * (1.0 + 0.07 * ups.boots)
func price() -> float: return (1.0 + 0.15 * ups.talk) * (1.0 + 0.10 * zone) * pow(2.0, round_n) * (2.0 if happy > 0 else 1.0) * (1.0 + .03 * eggs.size())
func bot_speed() -> float: return 1.0 + 0.2 * ups.bspd
func bot_power() -> float: return pow(1.25, ups.bpow)
func up_cost(k: String) -> float: return ceil(Data.UPS[k][2] * pow(Data.UPS[k][3], ups[k]))
func up_max(k: String) -> bool: return ups[k] >= Data.UPS[k][4]

func locked(k: String) -> bool: return k in Data.NEEDS_BELT and not placed.any(func(p): return p.t == "belt")
func buy_up(k: String) -> bool:
	if up_max(k) or money < up_cost(k) or locked(k): return false
	money -= up_cost(k); ups[k] += 1
	if k in ["bots", "dron", "radio"]: tell(k)
	changed.emit(); return true
func buy_tool(i: int) -> bool:
	if i < owned: set_tool(i); return true
	if i != owned or money < Data.TOOLS[i][2]: return false
	money -= Data.TOOLS[i][2]; owned += 1; set_tool(i)
	if i == 5: tell("arma")
	if i == 7: tell("rayo")
	changed.emit(); return true
func set_tool(i: int) -> void:
	if i < 0 or i >= owned or i == tool: return
	tool = i; tool_changed.emit()
func tell(k: String) -> void:
	if said.has(k): return
	said[k] = true; say.emit(k)
func gums_left() -> int:
	var n := 0.0
	for z in nz: n += float(Data.ZONES[z][2]) * left[z] / maxf(1.0, totals[z])
	return mini(1000000, int(ceil(n)) + hid_left)
func clean(z: int) -> float: return 1.0 - float(left[z]) / maxf(1.0, totals[z])

func _process(d: float) -> void:
	played += d; _s += d
	if happy > 0: happy = maxf(0, happy - d)
	elif not guest and (money > 400 or zone > 0):
		happy_in -= d
		if happy_in <= 0: happy = 60.0; happy_in = randf_range(280, 420); tell("doble"); happy_hour.emit()
	if _s > 12.0: _s = 0.0; save_game()
func save_game() -> void:
	if not saving or alive[0] == null: return
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f == null: return
	f.store_string(to_text())
func to_text() -> String:
	var a := []
	for z in nz: a.append("" if alive[z] == null else Marshalls.raw_to_base64(alive[z].compress(FileAccess.COMPRESSION_DEFLATE)))
	return JSON.stringify({"v": 3, "bosses": bosses.keys(), "money": money, "bag": bag, "bv": bag_value, "tool": tool, "owned": owned, "ups": ups, "alive": a, "zone": zone, "said": said.keys(), "sound": sound, "played": played, "round": round_n, "sens": sens, "station": station, "mv": music_vol, "high": high, "foes": foes_on, "mission": mission, "placed": placed, "store": store, "belt_m": belt_m, "next_id": next_id, "orders": orders, "eggs": eggs.keys(), "best": best, "talks": talks, "endings": endings.keys(), "hid": hid.keys()})
var _loaded := []
func load_game() -> void:
	if not FileAccess.file_exists(SAVE): return
	var s = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if typeof(s) != TYPE_DICTIONARY or int(s.get("v", 0)) != 3: return
	_apply(s)
func _wipe() -> void:
	said = {}; placed = []; store = []; best = {}; talks = 0; endings = {}; eggs = {}; finished = false; mission = 0; orders = 0; belt_m = 0.0; _loaded = []; _blank()
var _was_saving := true
func adopt(s: Dictionary) -> void: # entrar en la partida de un colega, con tus ajustes
	if not guest: _was_saving = saving
	for k in ["sens", "sound", "station", "mv", "high", "foes"]: s.erase(k)
	guest = true; saving = false; var me := [sens, sound, station, music_vol, high, foes_on]; _wipe(); _apply(s); bag = 0; bag_value = 0.0; tool = owned - 1; sens = me[0]; sound = me[1]; station = me[2]; music_vol = me[3]; high = me[4]; foes_on = me[5]
func back_home() -> void:
	guest = false; saving = _was_saving; _wipe(); money = 0; bag = 0; bag_value = 0; owned = 1; tool = 0; zone = 0; round_n = 0; played = 0; next_id = 0; load_game()
func _apply(s: Dictionary) -> void:
	money = s.get("money", 0.0); bag = int(s.get("bag", 0)); bag_value = s.get("bv", 0.0); owned = clampi(int(s.get("owned", 1)), 1, Data.TOOLS.size()); tool = clampi(int(s.get("tool", 0)), 0, owned - 1)
	for k in ups: ups[k] = int(s.get("ups", {}).get(k, 0))
	zone = clampi(int(s.get("zone", 0)), 0, nz - 1); sound = s.get("sound", true); played = s.get("played", 0.0); round_n = int(s.get("round", 0)); sens = s.get("sens", 1.0); station = s.get("station", "calma"); music_vol = s.get("mv", .6); high = s.get("high", true); foes_on = s.get("foes", true); mission = int(s.get("mission", 0)); placed = s.get("placed", []); store = s.get("store", []); belt_m = s.get("belt_m", 0.0); next_id = int(s.get("next_id", 0))
	if not s.has("placed"): _convert(s.get("ups", {}))
	orders = int(s.get("orders", 0)); best = s.get("best", {}); talks = int(s.get("talks", 0))
	for k in s.get("eggs", []): eggs[k] = true
	for k in s.get("endings", []): endings[k] = true
	for k in s.get("hid", []): hid[k] = true
	for k in s.get("said", []): said[k] = true
	for k in s.get("bosses", []): bosses[k] = true
	_loaded = s.get("alive", [])
## Partida en texto, para llevarla del navegador a Windows o al revés
func export_code() -> String:
	save_game(); var t := FileAccess.get_file_as_string(SAVE)
	if t == "": return ""
	var b := t.to_utf8_buffer(); return "CHICLES1:%d:%s" % [b.size(), Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE))]
func import_code(c: String) -> bool:
	c = c.strip_edges()
	for w in ["\n", "\r", " "]: c = c.replace(w, "")
	var p := c.split(":")
	if p.size() != 3 or p[0] != "CHICLES1" or int(p[1]) < 10 or int(p[1]) > 4000000: return false
	var b := Marshalls.base64_to_raw(p[2]).decompress(int(p[1]), FileAccess.COMPRESSION_DEFLATE); var s = JSON.parse_string(b.get_string_from_utf8())
	if typeof(s) != TYPE_DICTIONARY or int(s.get("v", 0)) != 3 or not s.has("alive"): return false
	if FileAccess.file_exists(SAVE): DirAccess.copy_absolute(SAVE, SAVE + ".antes") # por si te equivocas
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f == null: return false
	f.store_string(b.get_string_from_utf8()); f.close(); said = {}; placed = []; store = []; best = {}; talks = 0; endings = {}; eggs = {}; finished = false; _loaded = []; _blank(); load_game(); return true
func _convert(u: Dictionary) -> void: # partidas de la 0.4: lo comprado pasa a piezas en el almacén
	if int(u.get("belt", 0)) > 0: belt_m = 130.0; ups["motor"] = int(u.belt) - 1
	for i in int(u.get("crane", 0)): next_id += 1; store.append({"id": next_id, "t": "crane", "lv": 1, "paid": 4500.0})
	for k in ["ball", "flav", "pack"]:
		if int(u.get(k, 0)) > 0: next_id += 1; store.append({"id": next_id, "t": k, "lv": int(u[k]), "paid": {"ball": 8000.0, "flav": 70000.0, "pack": 450000.0}[k]})
## Devuelve el estado guardado de una zona, o null si no cuadra con el tamaño actual
func saved_alive(z: int, n: int):
	if z >= _loaded.size() or _loaded[z] == "": return null
	var b := Marshalls.base64_to_raw(_loaded[z]).decompress(n, FileAccess.COMPRESSION_DEFLATE)
	return b if b.size() == n else null
func restart() -> void:
	round_n += 1; money = 0; bag = 0; bag_value = 0; tool = 0; owned = 1; zone = 0; finished = false; _loaded = []
	said = {}; mission = 0; orders = 0; placed = []; store = []; belt_m = 0.0; _blank()
func _notification(w: int) -> void:
	if w in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]: save_game()

static func dots(n: float) -> String:
	var s := str(int(n)); var o := ""
	while s.length() > 3: o = "." + s.right(3) + o; s = s.left(-3)
	return s + o
static func eur(n: float) -> String:
	if n >= 1e6: return (("%.0f" if n >= 1e8 else "%.2f") % (floor(n / 1e4) / 100.0)).replace(".", ",") + " M€"
	return dots(floor(n + 1e-6)) + " €" if n >= 100 or n == floor(n) else ("%.1f €" % n).replace(".", ",")
