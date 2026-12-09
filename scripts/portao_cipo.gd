extends StaticBody2D
## Parede de cipós com espinhos que fecha uma escada da Floresta dos Ninhos.
## A arte é um recorte do próprio cenário (a mesma floresta desenhada com as escadas fechadas),
## então encaixa certinho no lugar. Quando a flag `id_flag` fica verdadeira, a parede afunda no chão.
## O ponto do nó é o meio da base da parede; `canto` é onde fica o canto de cima à esquerda da
## figura, em relação ao nó. `tamanho` é o bloqueio (um retângulo em cima da base).

@export var textura: Texture2D
@export var canto := Vector2.ZERO
@export var escala := 0.55
@export var tamanho := Vector2(60, 16)
@export var id_flag := ""

var _abrindo := false
var _spr: Sprite2D
var _altura := 0.0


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
	if textura:
		_spr = Sprite2D.new()
		_spr.texture = textura
		_spr.centered = false
		_spr.region_enabled = true
		_spr.region_rect = Rect2(Vector2.ZERO, textura.get_size())
		_spr.position = canto
		_spr.scale = Vector2.ONE * escala
		add_child(_spr)
		_altura = textura.get_height()


func _process(_delta: float) -> void:
	if not _abrindo and id_flag != "" and Jogo.flags.get(id_flag, false):
		_abrir()


## Afunda: a figura desce e é cortada por baixo, como se entrasse no chão.
func _abrir() -> void:
	_abrindo = true
	Som.efeito("golpe", -10.0)
	var t := create_tween()
	t.tween_method(_afundar, 0.0, 1.0, 1.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	await t.finished
	queue_free()


func _afundar(p: float) -> void:
	if _spr == null:
		return
	var desce := _altura * p
	_spr.region_rect = Rect2(0, 0, _spr.texture.get_width(), maxf(_altura - desce, 0.0))
	_spr.position = canto + Vector2(sin(p * 60.0) * 0.6, desce * escala)
