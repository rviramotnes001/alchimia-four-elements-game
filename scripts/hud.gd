class_name Hud
extends CanvasLayer
## HUD del juego (se coloca en cada nivel como instancia de res://scenes/hud.tscn).
## Izquierda: arma activa y corazones de vida. Los objetos (llaves, esencias...) viven en el InventoryPanel (I / Select).
## Derecha: monedas y cristales (esencias).

const HEART_FULL := preload("res://art/UI/Health/Full_Heart.png")
const HEART_HALF := preload("res://art/UI/Health/Half_Heart.png")
const HEART_EMPTY := preload("res://art/UI/Health/No_Heart.png")

const ICON_SWORD := preload("res://art/Player/Weapons/sword.png")
const ICON_BOW := preload("res://art/Player/Weapons/bow.png")

@onready var hearts: HBoxContainer = $LeftHud/Hearts
@onready var element_energy: ElementEnergy = $LeftHud/ElementEnergy
@onready var element_wheel: ElementWheel = $ElementWheel
@onready var weapon_icon: TextureRect = $LeftHud/WeaponIcon
var arrows_label: Label
## HUD nuevo (arte de art/UI/hud). El viejo (corazones, medallón antiguo, barrita de energía) sigue en la escena, solo oculto.
const USE_NEW_HUD := true
var _new: PlayerHud
var _arrows_flash: Tween
@onready var coins_label: Label = $RightHud/Rows/CoinRow/CoinLabel
@onready var essences_label: Label = $RightHud/Rows/CrystalRow/CrystalLabel


func _ready() -> void:
	add_child(InventoryPanel.new())
	_build_consumable_slot()
	if USE_NEW_HUD:
		_build_new_hud()
	_build_minimap()
	set_coins(0)
	set_essences(0)
	_bind_player.call_deferred()


## Minimapa arriba a la derecha.
func _build_minimap() -> void:
	var mm := Minimap.new()
	mm.name = "Minimap"
	mm.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mm.position = Vector2(-Minimap.FRAME_SIZE.x - 8, 6)
	var holder := Control.new()
	holder.name = "MinimapHolder"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	holder.add_child(mm)
	add_child(holder)
	# Monedas y esencias de la derecha ya no se ven: las monedas están junto a la vida y las esencias a la izquierda.
	($RightHud as Control).visible = false


func _build_new_hud() -> void:
	for n in ["WeaponDisplay", "WeaponIcon", "LivesLabel", "Hearts", "ElementEnergy"]:
		var old := $LeftHud.get_node_or_null(n) as CanvasItem
		if old != null:
			old.visible = false
	_cons_box.visible = false
	_new = PlayerHud.new()
	_new.name = "PlayerHud"
	add_child(_new)
	# Monedas y cristales con el arte nuevo.
	var coin := $RightHud/Rows/CoinRow/CoinIcon as TextureRect
	var crystal := $RightHud/Rows/CrystalRow/CrystalIcon as TextureRect
	coin.texture = load("res://art/UI/hud/coin.png")
	crystal.texture = load("res://art/UI/hud/crystal.png")
	for t in [coin, crystal]:
		t.custom_minimum_size = Vector2(14, 14)
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _bind_player() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null:
		push_warning("Hud: no se encontró al jugador (grupo 'player').")
		return
	var world := get_tree().get_first_node_in_group("world")
	if world != null and world.has_signal("flag_changed"):
		world.flag_changed.connect(_on_flag_changed)
	player.health_changed.connect(_on_health_changed)
	player.weapon_changed.connect(_on_weapon_changed)
	player.coins_changed.connect(set_coins)
	player.consumables_changed.connect(_refresh_consumable.bind(player))
	_refresh_consumable(player)
	player.arrows_changed.connect(set_arrows)
	player.arrows_empty.connect(_flash_arrows)
	player.essences_changed.connect(set_essences)
	set_coins(player.coins)
	set_essences(player.essences_total())
	var power: ElementalPower = player.elemental
	power.energy_changed.connect(element_energy.set_values)
	power.element_changed.connect(element_energy.set_element)
	power.power_failed.connect(element_energy.flash_empty)
	element_wheel.bind(power)
	# Sincroniza el estado actual (las señales iniciales pudieron salir antes de conectar).
	element_energy.set_values(power.energy, power.max_energy)
	element_energy.set_element(power.current)
	_on_health_changed(player.health, player.max_health)
	set_arrows(player.arrows, player.max_arrows)
	_on_weapon_changed(player.weapon)
	if _new != null:
		power.energy_changed.connect(_new.set_energy)
		power.element_changed.connect(_new.set_element)
		power.power_failed.connect(_new.flash_energy_empty)
		player.essences_changed.connect(func(_t: int) -> void: _new.set_essences(player.essence_counts))
		_new.set_energy(power.energy, power.max_energy)
		_new.set_element(power.current)
		_new.set_essences(player.essence_counts)
		var sync_unlocked := func() -> void:
			var flags: Array[bool] = []
			for i in 4:
				flags.append(power.is_unlocked(i))
			_new.set_unlocked(flags)
		power.unlocked_changed.connect(sync_unlocked)
		sync_unlocked.call()


func set_coins(amount: int) -> void:
	coins_label.text = str(amount)
	if _new != null:
		_new.set_coins(amount)


func set_essences(amount: int) -> void:
	essences_label.text = str(amount)


## Cambia el icono del arma activa (espada, arco...).
func set_weapon_icon(texture: Texture2D) -> void:
	if _new != null:
		_new.set_weapon_icon(texture)
	weapon_icon.texture = texture


func set_arrows(current: int, maximum: int) -> void:
	if _new != null:
		_new.set_arrows(current, maximum)
	if arrows_label == null:
		arrows_label = Label.new()
		arrows_label.add_theme_font_size_override("font_size", 10)
		arrows_label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.95))
		arrows_label.add_theme_constant_override("outline_size", 4)
		weapon_icon.add_child(arrows_label)
		arrows_label.position = Vector2(weapon_icon.size.x - 4, weapon_icon.size.y - 6)
		arrows_label.visible = false
	arrows_label.text = "%d/%d" % [current, maximum]


func _flash_arrows() -> void:
	if _new != null:
		_new.flash_arrows()
	if arrows_label == null:
		return
	if _arrows_flash:
		_arrows_flash.kill()
	arrows_label.modulate = Color(1, 0.3, 0.3)
	_arrows_flash = create_tween()
	_arrows_flash.tween_property(arrows_label, "modulate", Color.WHITE, 0.4)


func _on_weapon_changed(weapon: int) -> void:
	if _new != null:
		_new.set_bow_mode(weapon == Player.Weapon.BOW)
	if arrows_label:
		arrows_label.visible = weapon == Player.Weapon.BOW
	set_weapon_icon(ICON_BOW if weapon == Player.Weapon.BOW else ICON_SWORD)


func _on_health_changed(current: int, maximum: int) -> void:
	if _new != null:
		_new.set_health(current, maximum)
		return
	var count := ceili(maximum / 2.0)
	while hearts.get_child_count() < count:
		var heart := TextureRect.new()
		heart.stretch_mode = TextureRect.STRETCH_KEEP
		hearts.add_child(heart)
	while hearts.get_child_count() > count:
		hearts.get_child(hearts.get_child_count() - 1).queue_free()

	for i in count:
		var heart := hearts.get_child(i) as TextureRect
		var remaining := current - i * 2
		if remaining >= 2:
			heart.texture = HEART_FULL
		elif remaining == 1:
			heart.texture = HEART_HALF
		else:
			heart.texture = HEART_EMPTY


func _on_flag_changed(_k: String) -> void:
	pass


# ------------------------------------------------------------------ Consumible equipado (un solo slot)
var _cons_box: PanelContainer
var _cons_icon: TextureRect
var _cons_count: Label


func _build_consumable_slot() -> void:
	_cons_box = PanelContainer.new()
	_cons_box.position = Vector2(8, 52)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.07, 0.05, 0.78)
	sb.border_color = Color(0.55, 0.38, 0.2)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(2)
	sb.content_margin_left = 3
	sb.content_margin_right = 4
	sb.content_margin_top = 2
	sb.content_margin_bottom = 2
	_cons_box.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	_cons_box.add_child(row)
	_cons_icon = TextureRect.new()
	_cons_icon.custom_minimum_size = Vector2(14, 14)
	_cons_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cons_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_cons_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	row.add_child(_cons_icon)
	_cons_count = Label.new()
	_cons_count.add_theme_font_size_override("font_size", 8)
	_cons_count.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.95))
	_cons_count.add_theme_constant_override("outline_size", 3)
	row.add_child(_cons_count)
	_cons_box.visible = false
	$LeftHud.add_child(_cons_box)


func _refresh_consumable(player: Player) -> void:
	var id := player.equipped_consumable
	if id == "" or int(player.consumables.get(id, 0)) <= 0:
		_cons_box.visible = false
		if _new != null:
			_new.set_consumable(null, 0)
		return
	_cons_icon.texture = load(String(ConsumableDB.info(id)["icon"]))
	_cons_count.text = "x%d" % int(player.consumables[id])
	_cons_box.visible = _new == null
	if _new != null:
		_new.set_consumable(_cons_icon.texture, int(player.consumables[id]))
