extends StaticBody2D
## Cipós grossos que fecham uma escada da Floresta dos Ninhos.
## Somem (recolhem para cima) quando a flag `id_flag` fica verdadeira.

@export var tamanho := Vector2(60, 30)
@export var id_flag := ""

var _subida := 0.0
var _abrindo := false
var _cipos: Array = []


func _ready() -> void:
	if id_flag != "" and Jogo.flags.get(id_flag, false):
		queue_free()
		return
	var forma := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = tamanho
	forma.shape = r
	forma.position = Vector2(0, -tamanho.y / 2.0)
	add_child(forma)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name)
	for i in 9:
		_cipos.append([lerpf(-tamanho.x / 2.0, tamanho.x / 2.0, (i + 0.5) / 9.0), rng.randf() * TAU, rng.randf_range(3.0, 5.0)])
	z_index = 1


func _process(_delta: float) -> void:
	if not _abrindo and id_flag != "" and Jogo.flags.get(id_flag, false):
		_abrir()
	queue_redraw()


func _abrir() -> void:
	_abrindo = true
	var t := create_tween()
	t.tween_property(self, "_subida", 1.0, 0.9)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.9)
	await t.finished
	queue_free()


func _draw() -> void:
	var tempo := Time.get_ticks_msec() / 1000.0
	var alto := 90.0
	var base := tamanho.y * 0.2 - _subida * 70.0
	for c in _cipos:
		var x: float = c[0]
		var pts := PackedVector2Array()
		for k in 8:
			var y := lerpf(-alto - 40.0, base, k / 7.0)
			pts.append(Vector2(x + sin(k * 0.9 + c[1] + tempo * 0.8) * 3.0, y))
		draw_polyline(pts, Color("2f4a1e"), c[2] + 1.5)
		draw_polyline(pts, Color("5a7d2c"), c[2])
		for k in range(1, 8, 2):
			draw_circle(pts[k] + Vector2(3, 0), 2.5, Color("7aa83a"))
