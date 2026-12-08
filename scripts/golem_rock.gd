class_name GolemRock
extends Area2D
## Roca que cae sobre el jugador: primero una sombra roja avisa dónde va a caer y luego baja.
## Se crea con GolemRock.spawn(parent, ground_pos). Origen = punto de impacto en el suelo.

var damage := 2
var warn_time := 0.9
var fall_speed := 320.0
var _t := 0.0
var _falling := false
var _rock: Node2D
var _mark: Node2D
var _landed := false
const ART := "res://art/Enemies/Forest/Water Boss/packed/"


static func spawn(parent: Node, ground_pos: Vector2, dmg := 2, warn := 0.9) -> GolemRock:
	var r := GolemRock.new()
	r.damage = dmg
	r.warn_time = warn
	parent.add_child(r)
	r.global_position = ground_pos
	return r


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = false
	var cs := CollisionShape2D.new()
	cs.shape = CircleShape2D.new()
	(cs.shape as CircleShape2D).radius = 8.0
	add_child(cs)
	if ResourceLoader.exists(ART + "rock.png"):
		var warn := AnimatedSprite2D.new()
		var wf := SpriteFrames.new()
		wf.add_animation("w")
		wf.set_animation_speed("w", 5.0)
		for i in 2:
			wf.add_frame("w", load(ART + "rock_warning-%02d.png" % i))
		warn.sprite_frames = wf
		warn.centered = false
		var wt: Texture2D = wf.get_frame_texture("w", 0)
		warn.offset = Vector2(-wt.get_width() / 2.0, -wt.get_height())
		warn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		warn.modulate.a = 0.85
		add_child(warn)
		warn.play("w")
		_mark = warn
		var spr := Sprite2D.new()
		var rt: Texture2D = load(ART + "rock.png")
		spr.texture = rt
		spr.centered = false
		spr.offset = Vector2(-rt.get_width() / 2.0, -rt.get_height())
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var holder := Node2D.new()
		holder.add_child(spr)
		holder.position = Vector2(0, -230)
		holder.visible = false
		add_child(holder)
		_rock = holder
	else:
		var mk := Polygon2D.new()
		mk.color = Color(1.0, 0.25, 0.2, 0.5)
		mk.polygon = PackedVector2Array([Vector2(-12, 0), Vector2(-6, -3), Vector2(6, -3), Vector2(12, 0), Vector2(6, 2), Vector2(-6, 2)])
		add_child(mk)
		_mark = mk
		var rk := Polygon2D.new()
		rk.color = Color(0.5, 0.55, 0.65)
		rk.polygon = PackedVector2Array([Vector2(-8, -6), Vector2(-3, -14), Vector2(6, -13), Vector2(9, -5), Vector2(4, 2), Vector2(-6, 2)])
		rk.position = Vector2(0, -230)
		rk.visible = false
		add_child(rk)
		_rock = rk
	z_index = 4


func _physics_process(delta: float) -> void:
	_t += delta
	if not _falling:
		if not (_mark is AnimatedSprite2D):
			_mark.modulate.a = 0.5 + 0.5 * sin(_t * 18.0)
		if _t >= warn_time:
			_falling = true
			_rock.visible = true
			monitoring = true
			set_deferred("monitoring", true)
		return
	if _landed:
		return
	_rock.position.y += fall_speed * delta
	if _rock.position.y >= 0.0:
		_land()
	else:
		position = position  # el área sigue al visual
		for b in get_overlapping_bodies():
			_on_body(b)
			if _landed:
				return


## Al tocar el suelo se rompe en pedazos (4 cuadros) y desaparece.
func _land() -> void:
	_landed = true
	monitoring = false
	_mark.visible = false
	if ResourceLoader.exists(ART + "rock_break-00.png"):
		_rock.visible = false
		var br := AnimatedSprite2D.new()
		var bf := SpriteFrames.new()
		bf.add_animation("b")
		bf.set_animation_speed("b", 10.0)
		bf.set_animation_loop("b", false)
		for i in 4:
			bf.add_frame("b", load(ART + "rock_break-%02d.png" % i))
		br.sprite_frames = bf
		br.centered = false
		var bt: Texture2D = bf.get_frame_texture("b", 0)
		br.offset = Vector2(-bt.get_width() / 2.0, -bt.get_height())
		br.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(br)
		br.play("b")
		br.animation_finished.connect(queue_free)
	else:
		queue_free()


func _on_body(body: Node) -> void:
	if not (_falling and not _landed and body.has_method("take_hit")):
		return
	# la roca solo daña cuando ya bajó hasta el jugador (no desde la sombra)
	var rock_bottom := global_position.y + _rock.position.y
	if rock_bottom < body.global_position.y - 30.0:
		return
	body.take_hit(global_position.x, damage)
	_land()
