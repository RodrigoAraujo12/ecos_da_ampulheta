extends Node2D
## Brilho piscando em lampiões, tochas e janelas pintadas no fundo.
## Cada ponto de `pontos` (coordenadas da cena, como a posição de um nó) ganha um halo
## de luz quente que tremula como chama. Fica bom dentro do nó Frente.

@export var pontos: PackedVector2Array = []
## Raio do halo em pixels da cena.
@export var raio := 60.0
@export var cor := Color(1.0, 0.72, 0.32)
## Força média do brilho (0 a 1).
@export_range(0.0, 1.0, 0.05) var intensidade := 0.6
## Quanto o brilho varia (0 = parado).
@export_range(0.0, 1.0, 0.05) var tremor := 0.35

var _halos: Array[Sprite2D] = []
var _ruido := FastNoiseLite.new()
var _t := 0.0


func _ready() -> void:
	_ruido.frequency = 2.2
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.35, Color(1, 1, 1, 0.45))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for p in pontos:
		var s := Sprite2D.new()
		s.texture = tex
		s.material = mat
		s.position = p
		s.scale = Vector2.ONE * (raio * 2.0 / 128.0)
		s.modulate = cor
		add_child(s)
		_halos.append(s)


func _process(delta: float) -> void:
	_t += delta
	for i in _halos.size():
		var n := _ruido.get_noise_2d(_t * 3.0, i * 37.0)   # -1..1
		var a := clampf(intensidade * (1.0 + n * tremor), 0.0, 1.0)
		var s := _halos[i]
		s.modulate.a = a
		s.scale = Vector2.ONE * (raio * 2.0 / 128.0) * (1.0 + n * tremor * 0.12)
