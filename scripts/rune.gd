class_name Rune
extends Node2D
## Runa golpeable (espada o flecha) para puzzles de secuencia. Avisa a su SequenceLock.

@export var lock: NodePath
@export var rune_color: Color = Color(1, 0.4, 0.3)

var lit := false
var _gem: Polygon2D
var _rune_spr: Sprite2D
const ART := "res://art/Puzzle/"


func _ready() -> void:
	z_index = -2  # detrás del jugador (z -1): el jugador siempre pasa por delante de lo interactivo
	if ResourceLoader.exists(ART + "rune_off.png"):
		_rune_spr = Sprite2D.new()
		_rune_spr.centered = false
		_rune_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_rune_spr)
	else:
		var stem := Polygon2D.new()
		stem.color = Color(0.3, 0.3, 0.36)
		stem.polygon = PackedVector2Array([Vector2(-3, 0), Vector2(-3, -12), Vector2(3, -12), Vector2(3, 0)])
		add_child(stem)
		_gem = Polygon2D.new()
		_gem.polygon = PackedVector2Array([Vector2(0, -26), Vector2(7, -19), Vector2(0, -12), Vector2(-7, -19)])
		add_child(_gem)
	var hb := Area2D.new()
	hb.collision_layer = 16
	hb.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(18, 40)
	cs.shape = rect
	cs.position = Vector2(0, -20)
	hb.add_child(cs)
	add_child(hb)
	set_lit(false)
	if not Engine.is_editor_hint():
		Usable.register(self, Vector2(0, -40))


func use(player: Node) -> void:
	on_plain_hit(player)


## Con la cerradura ya resuelta no se muestra la tecla.
func can_use(_player: Node) -> bool:
	var l := get_node_or_null(lock)
	return not (l != null and bool(l.get("solved")))


func _show(name: String) -> void:
	var t: Texture2D = load(ART + name + ".png")
	_rune_spr.texture = t
	_rune_spr.offset = Vector2(-t.get_width() / 2.0, -t.get_height())


## Tono base de cada dibujo encendido (rojo / verde / azul). Se parte del más cercano al color de la runa
## y un shader mueve el tono el resto, para que la runa tenga EXACTAMENTE el color que muestra la cerradura.
const BASES := {"rune_red": 0.0, "rune_green": 0.33, "rune_blue": 0.61}
static var _hue_shader: Shader


func _lit_name() -> String:
	var h := rune_color.h
	var best := "rune_red"
	var best_d := 9.0
	for k in BASES:
		var d := absf(h - BASES[k])
		d = minf(d, 1.0 - d)
		if d < best_d:
			best_d = d
			best = k
	return best


func _apply_hue(name: String) -> void:
	if name == "rune_off" or name.begins_with("rune_fail"):
		_rune_spr.material = null
		return
	if _hue_shader == null:
		_hue_shader = Shader.new()
		_hue_shader.code = "shader_type canvas_item;\nuniform float shift = 0.0;\nvec3 rgb2hsv(vec3 c){vec4 K=vec4(0.,-1./3.,2./3.,-1.);vec4 p=mix(vec4(c.bg,K.wz),vec4(c.gb,K.xy),step(c.b,c.g));vec4 q=mix(vec4(p.xyw,c.r),vec4(c.r,p.yzx),step(p.x,c.r));float d=q.x-min(q.w,q.y);float e=1.0e-10;return vec3(abs(q.z+(q.w-q.y)/(6.*d+e)),d/(q.x+e),q.x);}\nvec3 hsv2rgb(vec3 c){vec4 K=vec4(1.,2./3.,1./3.,3.);vec3 p=abs(fract(c.xxx+K.xyz)*6.-K.www);return c.z*mix(K.xxx,clamp(p-K.xxx,0.,1.),c.y);}\nvoid fragment(){vec4 t=texture(TEXTURE,UV);vec3 h=rgb2hsv(t.rgb);if(h.y>0.25){h.x=fract(h.x+shift);}COLOR=vec4(hsv2rgb(h),t.a);}"
	var m := ShaderMaterial.new()
	m.shader = _hue_shader
	var d := rune_color.h - float(BASES[name])
	m.set_shader_parameter("shift", d)
	_rune_spr.material = m


func set_lit(value: bool) -> void:
	lit = value
	if _rune_spr:
		var n := _lit_name() if value else "rune_off"
		_show(n)
		_apply_hue(n)
	else:
		_gem.color = rune_color if value else rune_color.darkened(0.65)


func flash_wrong() -> void:
	var tw := create_tween()
	if _rune_spr:
		_apply_hue("rune_fail")
		if ResourceLoader.exists(ART + "rune_fail_03.png"):
			# Animación de fallo: 4 cuadros (el brillo rojo pulsa) en 0.25 s.
			for i in 4:
				tw.tween_callback(_show.bind("rune_fail_%02d" % i))
				tw.tween_interval(0.0625)
		else:
			_show("rune_fail")
			tw.tween_interval(0.25)
	else:
		_gem.color = Color(1, 1, 1)
		tw.tween_interval(0.25)
	tw.tween_callback(func(): set_lit(false))


func on_plain_hit(_source: Node) -> void:
	AudioManager.play_sfx(&"rune_hit", -2.0)
	var l := get_node_or_null(lock)
	if l and l.has_method("rune_hit"):
		l.rune_hit(self)
