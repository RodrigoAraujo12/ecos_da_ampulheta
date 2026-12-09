extends StaticBody2D
## Parede de cipós com espinhos que fecha uma escada da Floresta dos Ninhos.
## Quando a flag `id_flag` fica verdadeira, os cipós se abrem num arco e somem.

const TEXTURA := preload("res://assets/objetos/portao_cipo.png")
const QUADRO := Vector2(168, 101)

@export var tamanho := Vector2(60, 30)
@export var id_flag := ""

var _abrindo := false
var _spr: Sprite2D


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
	_spr = Sprite2D.new()
	_spr.texture = TEXTURA
	_spr.region_enabled = true
	_spr.region_rect = Rect2(Vector2.ZERO, QUADRO)
	_spr.centered = false
	_spr.offset = Vector2(-QUADRO.x / 2.0, -QUADRO.y)
	var esc := tamanho.x * 1.3 / QUADRO.x
	_spr.scale = Vector2(esc, esc)
	_spr.position = Vector2(0, 3)
	_spr.modulate = Color(0.9, 0.9, 0.85)   # um pouco mais escuro, para assentar no cenário
	add_child(_spr)
	queue_redraw()
	z_index = 1


func _process(_delta: float) -> void:
	if not _abrindo and id_flag != "" and Jogo.flags.get(id_flag, false):
		_abrir()


func _draw() -> void:
	# sombra no chão, embaixo dos cipós
	if not _abrindo:
		draw_set_transform(Vector2(0, 1), 0.0, Vector2(1.0, 0.28))
		draw_circle(Vector2.ZERO, tamanho.x * 0.62, Color(0, 0, 0, 0.28))


func _abrir() -> void:
	_abrindo = true
	queue_redraw()
	_spr.region_rect = Rect2(Vector2(QUADRO.x, 0), QUADRO)
	var t := create_tween()
	t.tween_interval(0.35)
	t.tween_property(_spr, "position:y", _spr.position.y - 30.0, 0.9).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(self, "modulate:a", 0.0, 0.9)
	await t.finished
	queue_free()
