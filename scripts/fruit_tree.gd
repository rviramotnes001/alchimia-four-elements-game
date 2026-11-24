@tool
class_name FruitTree
extends Node2D
## Árbol con fruta: golpéalo (espada, flecha o salto + espada) y se cae una fruta que cura.
## Las frutas que ya tumbaste no vuelven (se recuerdan en las banderas de la partida).

@export var tree_kind: String = "round_l"
@export var tree_col: int = 0
## "apple" (cura un corazón) o "banana" (medio corazón).
@export var fruit: String = "apple"
@export var count: int = 3
## Probabilidad de que un golpe tumbe una fruta.
@export_range(0.0, 1.0) var drop_chance: float = 0.6
## "auto": decide por árbol (estable, según su nombre); "visible": muestra fruta; "hidden": no se ve fruta.
@export_enum("auto", "visible", "hidden") var fruit_look: String = "auto"

var _spr: Sprite2D
var _fruits: Array[Sprite2D] = []
var _taken := 0
var _key := ""
var _show := true


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	_spr = TreeArt.make(tree_kind, tree_col)
	_spr.z_index = 0
	add_child(_spr)
	_key = "fruit:%s:%s" % [TreeArt.room_id_of(self), name]
	var w := TreeArt.world_of(self)
	if w != null:
		_taken = int(w.get_flag(_key, 0))
	_show = fruit_look == "visible" or (fruit_look == "auto" and hash(_key) % 2 == 0)
	_add_glint()
	var tex := load("res://art/Collectibles/%s.png" % ("Apple" if fruit == "apple" else "Banana")) as Texture2D
	var h := _spr.texture.get_height()
	var spots := [Vector2(-18, -h * 0.42), Vector2(14, -h * 0.36), Vector2(-2, -h * 0.5), Vector2(24, -h * 0.5)]
	for i in count:
		var f := Sprite2D.new()
		f.texture = tex
		f.scale = Vector2.ONE * 0.4
		f.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		f.position = spots[i % spots.size()] + Vector2(0, 8.0 * floorf(i / 4.0))
		f.z_index = 0
		f.visible = _show and i >= _taken
		add_child(f)
		_fruits.append(f)
	var hb := Area2D.new()
	hb.collision_layer = 16
	hb.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(64, 52)
	cs.shape = rect
	cs.position = Vector2(0, -h * 0.42 - 6)
	hb.add_child(cs)
	add_child(hb)


## Marca fija de todos los árboles que sueltan fruta: un destello suave en la copa.
func _add_glint() -> void:
	var g := Sprite2D.new()
	g.texture = TreeArt.soft_glow_texture(16)
	g.material = TreeArt.additive()
	g.modulate = Color(1.0, 0.9, 0.5, 0.0)
	g.position = Vector2(8, -_spr.texture.get_height() * 0.55)
	g.z_index = 1
	add_child(g)
	var tw := create_tween().set_loops()
	tw.tween_interval(randf_range(0.2, 2.0))
	tw.tween_property(g, "modulate:a", 0.55, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(g, "modulate:a", 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(2.2)


func on_plain_hit(_source: Node) -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(_spr, "position:x", 1.5 if i % 2 == 0 else -1.5, 0.04)
	tw.tween_property(_spr, "position:x", 0.0, 0.04)
	# Probabilidad de que caiga una fruta (si aún quedan).
	if _taken >= count:
		var w0 := TreeArt.world_of(self)
		if w0 != null and w0.has_method("show_toast"):
			w0.show_toast("Este árbol ya no tiene fruta")
		return
	if randf() > drop_chance:
		return
	var f := _fruits[_taken]
	f.visible = false
	_taken += 1
	var w := TreeArt.world_of(self)
	if w != null:
		w.set_flag(_key, _taken)
	Pickup.spawn(get_parent(), f.global_position + Vector2(0, 6), Pickup.Kind.HEART, 2 if fruit == "apple" else 1)
