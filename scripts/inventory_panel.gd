class_name InventoryPanel
extends CanvasLayer
## Inventario: I / Select lo abre (pausa el juego). Lista vertical por secciones (Llaves, Esencias, Cartera)
## con cursor ↑/↓ y descripción a la derecha. Preparado para "usar" el objeto seleccionado (`use_selected`).

const CREAM := Color("fff4dc")
const GOLD := Color("ffd27a")
const DIM := Color(1, 1, 1, 0.5)
const OUTLINE := Color(0.06, 0.04, 0.03, 0.95)
const ESSENCE_NAMES_ES := ["Esencia de agua", "Esencia de tierra", "Esencia de fuego", "Esencia de aire", "Esencia de alquimia"]
const ESSENCE_NAMES_EN := ["Water essence", "Earth essence", "Fire essence", "Air essence", "Alchemy essence"]
const ESSENCE_ICONS := [
	"res://art/UI/hud/essence_agua.png", "res://art/UI/hud/essence_tierra.png",
	"res://art/UI/hud/essence_fuego.png", "res://art/UI/hud/essence_aire.png",
	"res://art/UI/hud/essence_alquimia.png",
]

var _root: Control
var _list: VBoxContainer
var _desc: Label
var _title: Label
var _items: Array = []  # {section, name, icon, tint, count, desc, use: Callable?}
var _rows: Array[Control] = []
var _sel := 0
var _open := false


## ¿Hay un inventario abierto? (la pausa lo consulta para no abrirse encima ni quitar la pausa debajo de él)
static func any_open(tree: SceneTree) -> bool:
	for n in tree.get_nodes_in_group("inventory_panel"):
		if n._open:
			return true
	return false


func _ready() -> void:
	add_to_group("inventory_panel")
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.visible = false
	add_child(_root)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(dim)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.13, 0.09, 0.07, 0.96)
	sb.border_color = Color(0.55, 0.38, 0.2)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	_title = _label(14, GOLD)
	col.add_child(_title)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	col.add_child(hb)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(170, 130)
	_list.add_theme_constant_override("separation", 1)
	hb.add_child(_list)
	_desc = _label(9, CREAM)
	_desc.custom_minimum_size = Vector2(150, 0)
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb.add_child(_desc)


func _label(size: int, color: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", OUTLINE)
	l.add_theme_constant_override("outline_size", 4)
	return l


func _t(es: String, en: String) -> String:
	return es if Localization.language == "es" else en


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if _open:
			_close()
		else:
			var world := get_tree().get_first_node_in_group("world")
			if world and world.has_method("can_pause") and world.can_pause() and not get_tree().paused:
				_show()
		get_viewport().set_input_as_handled()
		return
	if not _open:
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_down"):
		_move(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_up"):
		_move(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept"):
		equip_selected()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("interact") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_Y):
		use_selected()
		get_viewport().set_input_as_handled()


func _show() -> void:
	_open = true
	_sel = 0
	get_tree().paused = true
	_root.visible = true
	_refresh()


func _close() -> void:
	_open = false
	_root.visible = false
	get_tree().paused = false


func _collect() -> void:
	_items.clear()
	var world := get_tree().get_first_node_in_group("world")
	var player := get_tree().get_first_node_in_group("player")
	for id in KeyDB.KEYS:
		var n := int(world.get_flag(KeyDB.flag(id), 0)) if world != null else 0
		if n > 0:
			var info := KeyDB.info(id)
			_items.append({"section": _t("Llaves", "Keys"), "name": KeyDB.key_name(id), "icon": KeyDB.texture_path(id),
					"tint": KeyDB.color(id).lerp(Color.WHITE, 0.4), "count": n, "rot": true,
					"desc": KeyDB.hint(id) if KeyDB.hint(id) != "" else _t("Abre un cofre concreto. Se gasta al usarla.", "Opens one specific chest. Used up on opening.")})
	if player != null:
		for cid in player.consumables:
			var cd := ConsumableDB.info(String(cid))
			var eq: bool = player.equipped_consumable == cid
			_items.append({"section": _t("Consumibles", "Consumables"), "name": ConsumableDB.item_name(String(cid)) + ("  [E]" if eq else ""),
					"icon": cd["icon"], "tint": Color.WHITE, "count": player.consumables[cid], "id": String(cid),
					"desc": ConsumableDB.desc(String(cid)) + _t("\n\nAceptar: equipar\nY / E: usar ahora\nEn juego: %s\n(%s cambia de elemento)" % [InputGlyphs.action_text(&"use_item"), InputGlyphs.action_text(&"element_wheel")], "\n\nAccept: equip\nY / E: use now\nIn game: %s\n(%s switches element)" % [InputGlyphs.action_text(&"use_item"), InputGlyphs.action_text(&"element_wheel")])})
		var names: Array = ESSENCE_NAMES_ES if Localization.language == "es" else ESSENCE_NAMES_EN
		for i in player.essence_counts.size():
			if player.essence_counts[i] > 0:
				_items.append({"section": _t("Esencias", "Essences"), "name": names[i], "icon": ESSENCE_ICONS[i],
						"tint": Color.WHITE, "count": player.essence_counts[i],
						"desc": _t("Deposítala en una piedra elemental de su color.", "Place it in a matching elemental stone.") if i != Pickup.ALCHEMY_ESSENCE else _t("Esencia sin elemento. Las rocas y piedras antiguas del bosque la absorben.", "Essence with no element. The forest's ancient rocks and stones absorb it.")})
		_items.append({"section": _t("Cartera", "Wallet"), "name": _t("Monedas", "Coins"),
				"icon": "res://art/UI/hud/coin.png", "tint": Color.WHITE, "count": player.coins,
				"desc": _t("Para comprar en tiendas.", "To buy in shops.")})


func _refresh() -> void:
	_title.text = _t("INVENTARIO", "INVENTORY")
	_collect()
	for c in _list.get_children():
		_list.remove_child(c)
		c.queue_free()
	_rows.clear()
	_sel = clampi(_sel, 0, maxi(_items.size() - 1, 0))
	var last := ""
	for i in _items.size():
		var it: Dictionary = _items[i]
		if it["section"] != last:
			last = it["section"]
			var h := _label(8, GOLD)
			h.text = String(last).to_upper()
			_list.add_child(h)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 5)
		var ic := TextureRect.new()
		ic.texture = load(it["icon"])
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.custom_minimum_size = Vector2(18, 14)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = it["tint"]
		row.add_child(ic)
		var nm := _label(9, CREAM)
		nm.text = "%s%s" % [it["name"], "  x%d" % it["count"] if int(it["count"]) > 1 or it["section"] != _t("Llaves", "Keys") else ""]
		row.add_child(nm)
		_list.add_child(row)
		_rows.append(row)
	if _items.is_empty():
		var e := _label(9, DIM)
		e.text = _t("Aún no llevas nada.", "You carry nothing yet.")
		_list.add_child(e)
	_paint()


func _paint() -> void:
	for i in _rows.size():
		var l := _rows[i].get_child(1) as Label
		var on := i == _sel
		l.add_theme_color_override("font_color", GOLD if on else CREAM)
		l.text = l.text.trim_prefix("▶ ")
		if on:
			l.text = "▶ " + l.text
	_desc.text = String(_items[_sel]["desc"]) if not _items.is_empty() else ""


func _move(d: int) -> void:
	if _items.is_empty():
		return
	_sel = wrapi(_sel + d, 0, _items.size())
	_paint()


## Aceptar: equipa el consumible elegido (queda en el slot del HUD y se usa con Q).
func equip_selected() -> void:
	if _items.is_empty() or not _items[_sel].has("id"):
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null:
		player.equip_consumable(String(_items[_sel]["id"]))
		_refresh()


## Y / E: usa ahora el consumible elegido (si sirve).
func use_selected() -> void:
	if _items.is_empty() or not _items[_sel].has("id"):
		return
	var player := get_tree().get_first_node_in_group("player") as Player
	if player != null and player.use_consumable(String(_items[_sel]["id"])):
		_refresh()
