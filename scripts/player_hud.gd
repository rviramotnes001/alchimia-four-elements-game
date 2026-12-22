class_name PlayerHud
extends Control
## HUD nuevo del jugador (esquina superior izquierda), todo con el arte de art/UI/hud:
## medallón con el arma, barra de vida con estela, barra de energía del elemento, esencias por elemento,
## ranura del objeto equipado y contador de flechas. Se dibuja por código para que el relleno se recorte por porcentaje.
## Lo crea Hud (scripts/hud.gd) y lo conecta al jugador; el HUD viejo sigue en la escena, solo oculto.

const DIR := "res://art/UI/hud/"

const GHOST_HOLD := 0.45      # la estela espera un momento antes de empezar a bajar
const GHOST_DRAIN := 0.7      # fracción de la barra por segundo
const FILL_SPEED := 1.6       # al curarse, la barra sube suave
const LOW_RATIO := 0.25

const POS_MEDAL := Vector2(4, 4)
const POS_HEALTH := Vector2(60, 8)       # marco 88x12
const POS_ENERGY := Vector2(60, 24)      # marco 72x8
const POS_ESSENCE := Vector2(60, 38)
const POS_SLOT := Vector2(4, 48)
const POS_ARROWS := Vector2(36, 54)
const POS_COIN := Vector2(156, 8)        # a la derecha de la barra de vida (se corre si la barra crece)
const BASE_MAX_HP := 100
const VESSEL_HP := 20

const ESSENCE_COLORS := [Color(0.35, 0.7, 1.0), Color(0.45, 0.9, 0.35), Color(1.0, 0.5, 0.2), Color(0.75, 0.6, 1.0)]

var _t := {}
var _bar_w := 84  # ancho del relleno de vida (crece con las Vasijas de vida)
var _weapon_icon: Texture2D
var _consumable_icon: Texture2D
var _consumable_count := 0
var _essence_counts: Array[int] = [0, 0, 0, 0, 0]
var _arrows_label: Label
var _arrow_icon: TextureRect
var _arrows_flash: Tween
var _count_label: Label
var _essence_labels: Array[Label] = []
var _coin_icon: TextureRect
var _coin_label: Label

var _health := 1.0       # fracción mostrada (sube suave)
var _health_target := 1.0
var _ghost := 1.0
var _hold := 0.0
var _flash := 0.0
var _shake := 0.0
var _blink := 0.0

var _unlocked: Array[bool] = [false, false, false, false]
var _element := Elements.NONE
var _energy := 1.0
var _energy_flash := 0.0


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for n in ["medallon", "health_frame", "health_back", "health_fill", "health_fill_low", "health_ghost", "health_gem",
			"energy_frame", "energy_back", "energy_fill_agua", "energy_fill_tierra", "energy_fill_fuego",
			"energy_fill_aire", "energy_fill_none", "item_slot", "item_slot_selected", "essence_agua",
			"essence_tierra", "essence_fuego", "essence_aire", "essence_alquimia", "arrow_icon"]:
		_t[n] = load(DIR + n + ".png")
	# Contador de cada esencia (números pequeños con contorno).
	# 0-3 = elementos, 4 = alquimia (sin elemento: siempre visible, va primero).
	for i in 5:
		var l := _make_label(10)
		l.position = POS_ESSENCE + Vector2(i * 28 + 16, 0)
		add_child(l)
		l.text = "0"
		l.visible = false
		_essence_labels.append(l)
	_essence_labels[4].visible = true  # alquimia: siempre se ve
	_coin_icon = TextureRect.new()
	_coin_icon.texture = load(DIR + "coin.png")
	_coin_icon.position = POS_COIN
	_coin_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_coin_icon)
	_coin_label = _make_label(10)
	_coin_label.position = POS_COIN + Vector2(15, -1)
	_coin_label.text = "0"
	add_child(_coin_label)
	_count_label = _make_label(8)
	_count_label.position = POS_SLOT + Vector2(14, 15)
	_count_label.visible = false
	add_child(_count_label)
	_arrow_icon = TextureRect.new()
	_arrow_icon.texture = _t["arrow_icon"]
	_arrow_icon.position = POS_ARROWS
	_arrow_icon.visible = false
	add_child(_arrow_icon)
	_arrows_label = _make_label(8)
	_arrows_label.position = POS_ARROWS + Vector2(12, -1)
	_arrows_label.visible = false
	add_child(_arrows_label)


func _make_label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 0.95))
	l.add_theme_constant_override("outline_size", 3)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


# ------------------------------------------------------------------ Datos

func set_health(current: int, maximum: int) -> void:
	# Cada Vasija de vida (+20 de vida máxima) alarga la barra 12 px: así se VE que la vida creció.
	var extra := clampi(int(round((maximum - BASE_MAX_HP) / float(VESSEL_HP))), 0, 7)
	var bw := 84 + extra * 12
	if bw != _bar_w:
		_bar_w = bw
		_coin_icon.position = _coin_pos()
		_coin_label.position = _coin_pos() + Vector2(15, -1)
	var r := clampf(float(current) / maxf(float(maximum), 1.0), 0.0, 1.0)
	if r < _health_target - 0.0001:
		_hold = GHOST_HOLD     # daño: la barra baja de golpe y la estela la sigue
		_flash = 0.12
		_shake = 0.18
		_health = r
	elif r > _health_target + 0.0001:
		pass                   # cura: la barra sube suave (ver _process)
	else:
		_health = r
	_health_target = r
	if _ghost < _health:
		_ghost = _health
	queue_redraw()


func set_weapon_icon(texture: Texture2D) -> void:
	_weapon_icon = texture
	queue_redraw()


func set_bow_mode(on: bool) -> void:
	_arrow_icon.visible = on
	_arrows_label.visible = on


func set_arrows(current: int, maximum: int) -> void:
	_arrows_label.text = "%d/%d" % [current, maximum]


func flash_arrows() -> void:
	if _arrows_flash:
		_arrows_flash.kill()
	_arrows_label.modulate = Color(1, 0.3, 0.3)
	_arrows_flash = create_tween()
	_arrows_flash.tween_property(_arrows_label, "modulate", Color.WHITE, 0.4)


func set_coins(amount: int) -> void:
	_coin_label.text = str(amount)
	queue_redraw()


func set_energy(current: float, maximum: float) -> void:
	_energy = clampf(current / maxf(maximum, 0.001), 0.0, 1.0)
	queue_redraw()


func set_element(value: int) -> void:
	_element = value
	queue_redraw()


## Qué elementos ya se tienen: solo esos muestran esencia, y la barra de energía aparece con el primero.
func set_unlocked(flags: Array[bool]) -> void:
	_unlocked = flags.duplicate()
	var slot := 1  # la ranura 0 es la esencia de alquimia
	_essence_labels[4].visible = true
	_essence_labels[4].position = POS_ESSENCE + Vector2(16, 0)
	for i in 4:
		_essence_labels[i].visible = _unlocked[i]
		if _unlocked[i]:
			_essence_labels[i].position = POS_ESSENCE + Vector2(slot * 28 + 16, 0)
			slot += 1
	queue_redraw()


func _any_unlocked() -> bool:
	return true in _unlocked


func flash_energy_empty() -> void:
	_energy_flash = 0.3


func set_essences(counts: Array[int]) -> void:
	_essence_counts = counts.duplicate()
	for i in mini(_essence_counts.size(), _essence_labels.size()):
		_essence_labels[i].text = str(_essence_counts[i])
	queue_redraw()


func set_consumable(icon: Texture2D, count: int) -> void:
	_consumable_icon = icon
	_consumable_count = count
	_count_label.visible = icon != null
	_count_label.text = "x%d" % count
	queue_redraw()


# ------------------------------------------------------------------ Animación

func _process(delta: float) -> void:
	if _health < _health_target:
		_health = minf(_health + FILL_SPEED * delta, _health_target)
		_ghost = maxf(_ghost, _health)
	if _hold > 0.0:
		_hold -= delta
	elif _ghost > _health:
		_ghost = maxf(_health, _ghost - GHOST_DRAIN * delta)
	_flash = maxf(_flash - delta, 0.0)
	_shake = maxf(_shake - delta, 0.0)
	_energy_flash = maxf(_energy_flash - delta, 0.0)
	_blink += delta
	queue_redraw()


func _energy_fill() -> Texture2D:
	match _element:
		Elements.Type.WATER: return _t["energy_fill_agua"]
		Elements.Type.EARTH: return _t["energy_fill_tierra"]
		Elements.Type.FIRE: return _t["energy_fill_fuego"]
		Elements.Type.AIR: return _t["energy_fill_aire"]
	return _t["energy_fill_none"]


var _glow: GradientTexture2D


func _glow_tex() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.9))
		g.set_color(1, Color(1, 1, 1, 0.0))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 28
		_glow.height = 28
	return _glow


func _bar(tex: Texture2D, pos: Vector2, ratio: float) -> void:
	var w := roundi(tex.get_width() * ratio)
	if w > 0:
		draw_texture_rect_region(tex, Rect2(pos, Vector2(w, tex.get_height())), Rect2(0, 0, w, tex.get_height()))


func _draw() -> void:
	if _t.is_empty():
		return
	# Medallón + arma en el centro.
	draw_texture(_t["medallon"], POS_MEDAL)
	if _weapon_icon != null:
		var tsz := _weapon_icon.get_size()
		var sz := tsz * maxf(floorf(minf(22.0 / tsz.x, 22.0 / tsz.y)), 1.0)   # escala entera: pixel art nítido dentro del medallón
		var c := POS_MEDAL + Vector2(24, 20)
		draw_texture_rect(_weapon_icon, Rect2((c - sz * 0.5).round(), sz), false)

	# Vida: fondo, estela (amarilla), relleno rojo (pálido y parpadeando con poca vida) y marco encima.
	var off := Vector2(randf_range(-1.0, 1.0), 0.0) if _shake > 0.0 else Vector2.ZERO
	var hp := POS_HEALTH + off
	_hbar(_t["health_back"], hp + Vector2(2, 2), _bar_w, 1.0)
	_hbar(_t["health_ghost"], hp + Vector2(2, 2), _bar_w, _ghost)
	var low := _health_target <= LOW_RATIO and _health_target > 0.0
	var fill: Texture2D = _t["health_fill_low"] if (low and int(_blink * 5.0) % 2 == 0) else _t["health_fill"]
	_hbar(fill, hp + Vector2(2, 2), _bar_w, _health)
	if _flash > 0.0:
		var w := roundi(float(_bar_w) * _health)
		draw_rect(Rect2(hp + Vector2(2, 2), Vector2(w, 8)), Color(1, 1, 1, 0.55))
	_hbar(_t["health_frame"], hp, _bar_w + 4, 1.0, 6)
	draw_texture(_t["health_gem"], hp + Vector2(-8, -1))

	# Energía del elemento activo (solo cuando ya se tiene algún elemento).
	if _any_unlocked():
		draw_texture(_t["energy_back"], POS_ENERGY + Vector2(2, 2))
		_bar(_energy_fill(), POS_ENERGY + Vector2(2, 2), _energy)
		if _energy_flash > 0.0 and int(_energy_flash * 20.0) % 2 == 0:
			draw_rect(Rect2(POS_ENERGY + Vector2(2, 2), Vector2(68, 4)), Color(0.88, 0.22, 0.17, 0.8))
		draw_texture(_t["energy_frame"], POS_ENERGY)

	# Esencias de los elementos que ya se tienen (agua, tierra, fuego, aire). El activo va brillante,
	# con un subrayado de su color y una flechita que late; los demás se ven apagados.
	var keys := ["essence_agua", "essence_tierra", "essence_fuego", "essence_aire"]
	# Esencia de alquimia (sin elemento), siempre a la izquierda.
	draw_texture(_t["essence_alquimia"], POS_ESSENCE)
	_essence_labels[4].modulate = Color.WHITE
	var n := 1
	for i in 4:
		if not _unlocked[i]:
			continue
		var pos := POS_ESSENCE + Vector2(n * 28, 0)
		n += 1
		if i == _element:
			var col: Color = ESSENCE_COLORS[i]
			var pulse := 0.65 + 0.35 * sin(_blink * 5.0)
			var c := pos + Vector2(6, 6)
			# Glow suave del color del elemento + anillo alrededor de la esencia activa.
			draw_texture_rect(_glow_tex(), Rect2(c - Vector2(14, 14), Vector2(28, 28)), false, Color(col.r, col.g, col.b, 0.55 + 0.35 * pulse))
			draw_arc(c, 7.5, 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.6 + 0.4 * pulse), 1.0, false)
			draw_texture(_t[keys[i]], pos)
			_essence_labels[i].modulate = Color.WHITE
		else:
			draw_texture(_t[keys[i]], pos, Color(1, 1, 1, 0.55))
			_essence_labels[i].modulate = Color(1, 1, 1, 0.6)

	# Ranura del objeto equipado.
	var slot: Texture2D = _t["item_slot_selected"] if _consumable_icon != null else _t["item_slot"]
	# Vacía se ve apagada (antes parecía un cuadro roto).
	draw_texture(slot, POS_SLOT, Color.WHITE if _consumable_icon != null else Color(1, 1, 1, 0.35))
	if _consumable_icon != null:
		# Cabe en 18x18 sin deformarse (la poción es 21x28: antes se aplastaba a un cuadrado).
		var isz := _consumable_icon.get_size()
		var k := minf(18.0 / isz.x, 18.0 / isz.y)
		var dsz := (isz * k).round()
		draw_texture_rect(_consumable_icon, Rect2((POS_SLOT + Vector2(13, 13) - dsz * 0.5).round(), dsz), false)


func _coin_pos() -> Vector2:
	return POS_COIN + Vector2(_bar_w - 84, 0)


## Dibuja una barra estirable en 3 partes (punta izquierda, centro estirado, punta derecha) de ancho `total`,
## recortada al porcentaje `ratio` (para los rellenos).
func _hbar(tex: Texture2D, pos: Vector2, total: int, ratio: float, cap: int = 3) -> void:
	var tw := tex.get_width()
	var th := tex.get_height()
	var vis := roundi(total * clampf(ratio, 0.0, 1.0))
	if vis <= 0:
		return
	if total == tw:
		draw_texture_rect_region(tex, Rect2(pos, Vector2(vis, th)), Rect2(0, 0, vis, th))
		return
	# Punta izquierda.
	var lw := mini(cap, vis)
	draw_texture_rect_region(tex, Rect2(pos, Vector2(lw, th)), Rect2(0, 0, lw, th))
	# Centro estirado.
	var mid_total := total - cap * 2
	var mid_vis := clampi(vis - cap, 0, mid_total)
	if mid_vis > 0:
		var src_w := (tw - cap * 2) * float(mid_vis) / float(mid_total)
		draw_texture_rect_region(tex, Rect2(pos + Vector2(cap, 0), Vector2(mid_vis, th)), Rect2(cap, 0, maxf(src_w, 1.0), th))
	# Punta derecha.
	var rv := vis - (total - cap)
	if rv > 0:
		draw_texture_rect_region(tex, Rect2(pos + Vector2(total - cap, 0), Vector2(rv, th)), Rect2(tw - cap, 0, rv, th))
