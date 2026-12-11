@tool
class_name Foliage
extends Sprite2D
## Follaje grande del escenario (arte en art/Decorations/foliage/ajustado/). Es parte del mundo: se queda fijo
## en su lugar, como el terreno. Se coloca a mano en cada sala (nodo Foliage); el origen es la esquina superior
## izquierda del dibujo.
##  - in_front = false: detrás de Erek y detrás del terreno (un arbusto apoyado en el suelo esconde su base).
##  - in_front = true: delante del terreno y de Erek. Solo donde Erek no camina ni pelea (bordes de acantilado,
##    junto a lagos...), para tapar cortes y dar profundidad.

const DIR := "res://art/Decorations/foliage/ajustado/"
const FG := "res://art/Decorations/foreground/"
## Las 6 primeras son follaje a color; las "silueta_*" son plantas oscuras de primer plano (como en la referencia):
## van delante de todo, metidas en la tierra oscura, asomando un poco por encima del pasto.
const PIECES := ["big_bush_00", "big_bush_01", "cliff_foliage_00", "cliff_foliage_01", "under_foliage_00", "under_foliage_01",
	"silueta_pasto_00", "silueta_pasto_01", "silueta_pasto_02", "silueta_mata_00", "silueta_mata_01", "silueta_franja_00", "silueta_franja_01"]
const FILES := {"silueta_pasto_00": "fg_grass_00", "silueta_pasto_01": "fg_grass_01", "silueta_pasto_02": "fg_grass_02",
	"silueta_mata_00": "fg_bush_00", "silueta_mata_01": "fg_bush_01", "silueta_franja_00": "fg_strip_bottom_00", "silueta_franja_01": "fg_strip_bottom_01"}

@export_enum("big_bush_00", "big_bush_01", "cliff_foliage_00", "cliff_foliage_01", "under_foliage_00", "under_foliage_01",
	"silueta_pasto_00", "silueta_pasto_01", "silueta_pasto_02", "silueta_mata_00", "silueta_mata_01", "silueta_franja_00", "silueta_franja_01")
var piece: int = 0:
	set(v):
		piece = v
		_apply()
@export var in_front := false:
	set(v):
		in_front = v
		_apply()
## Delante de Erek: si Erek pasa detrás, la pieza se vuelve medio transparente para que siempre se le vea.
@export var fade_when_behind := true
## Tamaño (1 = original, 2 = doble). Las siluetas de primer plano se ven bien grandes (2 o 3).
@export_range(1, 4, 1) var size_mult: int = 1:
	set(v):
		size_mult = v
		_apply()
## Siluetas: color (oscuro, del tono de la tierra) y el pie se desvanece para que no se vea el corte recto.
@export var silhouette_color := Color(0.05, 0.045, 0.08)
@export var flip := false:
	set(v):
		flip = v
		_apply()


static var _sil_shader: Shader


func _ready() -> void:
	_apply()


func _process(delta: float) -> void:
	if Engine.is_editor_hint() or not in_front or not fade_when_behind or texture == null:
		return
	var target := 1.0
	var p := get_tree().get_first_node_in_group("player") as Node2D
	if p:
		var r := Rect2(global_position, texture.get_size() * size_mult).grow(-6)
		if r.has_point(p.global_position + Vector2(0, -12)):
			target = 0.4
	modulate.a = move_toward(modulate.a, target, delta * 4.0)


func _apply() -> void:
	var name_: String = PIECES[clampi(piece, 0, PIECES.size() - 1)]
	texture = load(FG + FILES[name_] + ".png") if FILES.has(name_) else load(DIR + name_ + ".png")
	scale = Vector2(size_mult, size_mult)
	centered = false
	flip_h = flip
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = (6 if name_.begins_with("silueta") else 2) if in_front else -2
	if name_.begins_with("silueta"):
		if _sil_shader == null:
			_sil_shader = Shader.new()
			_sil_shader.code = """shader_type canvas_item;
uniform vec4 tint : source_color;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	COLOR = vec4(tint.rgb, c.a * (1.0 - smoothstep(0.5, 1.0, UV.y)));
}"""
		var m := ShaderMaterial.new()
		m.shader = _sil_shader
		m.set_shader_parameter("tint", silhouette_color)
		material = m
	else:
		material = null
