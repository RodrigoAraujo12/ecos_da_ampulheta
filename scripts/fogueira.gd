class_name FogueiraAnimada
extends Sprite2D
## Fogueira com chamas animadas (assets/objetos/fogueira.png: 6 quadros em linha).
## O ponto do nó é o meio da base do círculo de pedras. `scale` 1 = círculo com ~96 px.

const FOLHA := preload("res://assets/objetos/fogueira.png")
const QUADROS := 6

@export var quadros_por_segundo := 9.0
## Brilho alaranjado em volta, que pulsa com o fogo (bom de noite e em lugar escuro).
@export var com_brilho := false

var _tempo := 0.0
var _luz: PointLight2D


func _ready() -> void:
	texture = FOLHA
	hframes = QUADROS
	centered = true
	offset = Vector2(0, -FOLHA.get_height() / 2.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_tempo = randf() * 10.0
	if com_brilho:
		_luz = PointLight2D.new()
		var g := GradientTexture2D.new()
		g.fill = GradientTexture2D.FILL_RADIAL
		g.fill_from = Vector2(0.5, 0.5)
		g.fill_to = Vector2(0.5, 0.0)
		g.width = 256
		g.height = 256
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.75, 0.4, 1.0))
		grad.set_color(1, Color(1.0, 0.5, 0.2, 0.0))
		g.gradient = grad
		_luz.texture = g
		_luz.texture_scale = 1.7 / maxf(scale.x, 0.01)
		_luz.position = Vector2(0, -30)
		add_child(_luz)


func _process(delta: float) -> void:
	_tempo += delta
	frame = int(_tempo * quadros_por_segundo) % QUADROS
	if _luz:
		_luz.energy = 1.05 + sin(_tempo * 9.0) * 0.08 + sin(_tempo * 23.0) * 0.05
