extends Node2D
## Membro da equipe que anda atrás do jogador, como em Chrono Trigger.
## Segue o `rastro` do jogador, ficando `distancia` pixels atrás dele.
## `posicao_na_fila`: 1 = logo atrás do jogador, 2 = atrás do primeiro seguidor...

@export var distancia := 55.0
@export var posicao_na_fila := 1
@export var quadros_por_segundo := 8.0

var _anim := AnimacaoAndar.new()

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	_anim.quadros_por_segundo = quadros_por_segundo
	_anim.atualizar(sprite, Vector2.ZERO, 0.0)


func _physics_process(delta: float) -> void:
	var jogador := get_tree().get_first_node_in_group("jogador")
	if jogador == null or jogador.rastro.is_empty():
		return
	var alvo := _ponto_no_rastro(jogador.rastro, distancia * posicao_na_fila)
	var movimento := alvo - global_position
	global_position = alvo
	_anim.atualizar(sprite, movimento if movimento.length() > 0.5 else Vector2.ZERO, delta)


## Anda pelo rastro (da posição mais nova para a mais antiga) até somar `dist`.
func _ponto_no_rastro(rastro: Array[Vector2], dist: float) -> Vector2:
	var resto := dist
	for i in range(1, rastro.size()):
		var trecho := rastro[i - 1].distance_to(rastro[i])
		if trecho >= resto:
			return rastro[i - 1].lerp(rastro[i], resto / trecho)
		resto -= trecho
	return rastro[rastro.size() - 1]


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
