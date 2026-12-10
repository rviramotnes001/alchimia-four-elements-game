class_name EarthMotes
extends Node2D
## Motas de luz flotando sobre el interior oscuro de la tierra (esporas / luciérnagas muy tenues): le dan
## movimiento a lo negro sin cambiar su color. Se reparten solas sobre las celdas de relleno de la sala.

const COLORS := [Color(0.55, 0.95, 0.88), Color(0.62, 0.86, 1.0), Color(1.0, 0.86, 0.55)]

var _motes: Array = []   # [origen, fase, velocidad, color, deriva_x, alto]
var _t := 0.0


## `cells`: celdas (Vector2i) del interior; `tile`: tamaño de celda. Densidad ~1 mota cada `per_cells` celdas.
func setup(cells: Array, tile: float, seed_value: int, per_cells: int = 22, max_motes: int = 140) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var n := mini(cells.size() / per_cells, max_motes)
	for i in n:
		var c: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
		var origin := Vector2(c) * tile + Vector2(rng.randf_range(2, tile - 2), rng.randf_range(2, tile - 2))
		var col: Color = COLORS[0] if rng.randf() < 0.55 else (COLORS[1] if rng.randf() < 0.6 else COLORS[2])
		_motes.append([origin, rng.randf() * TAU, rng.randf_range(0.35, 0.8), col, rng.randf_range(4.0, 9.0),
			rng.randf_range(10.0, 22.0)])


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	for m in _motes:
		var ph: float = m[1] + _t * float(m[2])
		# Sube despacio y vuelve a empezar; aparece y se apaga suave en cada ciclo.
		var k := fposmod(ph / TAU, 1.0)
		var a := sin(k * PI) * 0.55
		var pos: Vector2 = m[0] + Vector2(sin(ph * 1.3) * float(m[4]) * 0.5, -k * float(m[5]))
		var col: Color = m[3]
		draw_rect(Rect2(pos.round(), Vector2.ONE), Color(col.r, col.g, col.b, a))
		if a > 0.35:
			# Halo de 1 px alrededor en el pico del brillo.
			var h := Color(col.r, col.g, col.b, (a - 0.35) * 0.5)
			for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				draw_rect(Rect2(pos.round() + o, Vector2.ONE), h)
