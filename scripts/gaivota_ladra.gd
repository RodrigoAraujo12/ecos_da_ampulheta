extends Node2D
## Gaivota-Ladra voando no mapa (inimigo visível, sem encontro aleatório).
## Fica dando voltas em elipse em torno de onde foi colocada no cenário.
## A posição do nó é o CHÃO (onde fica a sombra); o desenho voa `altura` pixels acima.
## Pisar na sombra dela começa a batalha. Depois ela foge voando e volta mais tarde.

@export var raio := 150.0            ## tamanho da volta (na horizontal; na vertical é a metade)
@export var velocidade := 0.9        ## rapidez da volta (negativo = gira no sentido contrário)
@export var altura := 70.0           ## quão alto ela voa acima da sombra
@export var tempo_para_voltar := 8.0 ## segundos até reaparecer depois de uma batalha

const DISTANCIA_ENCONTRO := 42.0

var _centro := Vector2.ZERO
var _angulo := 0.0
var _tempo := 0.0
var _fugindo := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	_centro = position
	_angulo = randf() * TAU
	_tempo = randf() * 10.0
	sprite.z_index = 15  # voa por cima dos telhados e dos personagens


func _process(delta: float) -> void:
	_tempo += delta
	# bater de asas: estica e encolhe na largura
	sprite.scale.x = 1.0 + sin(_tempo * 11.0) * 0.12
	if _fugindo:
		return

	var antes := position
	_angulo += velocidade * delta
	position = _centro + Vector2(cos(_angulo) * raio, sin(_angulo) * raio * 0.5)
	var movimento := position - antes
	if movimento.length() > 0.01:
		# a imagem olha para baixo (+Y); gira para a direção do voo
		sprite.rotation = movimento.angle() - PI / 2.0
	sprite.position.y = -altura + sin(_tempo * 3.0) * 6.0
	queue_redraw()

	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador and Jogo.pode_encontrar() \
			and jogador.global_position.distance_to(global_position) < DISTANCIA_ENCONTRO:
		_encontro(jogador)


func _encontro(jogador: Node2D) -> void:
	_fugindo = true
	await Jogo.batalha(["gaivota"])
	# foge voando para longe do jogador e some
	var direcao := (global_position - jogador.global_position).normalized()
	if direcao == Vector2.ZERO:
		direcao = Vector2.RIGHT
	sprite.rotation = direcao.angle() - PI / 2.0
	var t := create_tween().set_parallel()
	t.tween_property(self, "position", position + direcao * 700.0, 1.4)
	t.tween_property(self, "modulate:a", 0.0, 1.4)
	await t.finished
	await get_tree().create_timer(tempo_para_voltar).timeout
	position = _centro + Vector2(cos(_angulo) * raio, sin(_angulo) * raio * 0.5)
	var volta := create_tween()
	volta.tween_property(self, "modulate:a", 1.0, 1.0)
	_fugindo = false


func _draw() -> void:
	# sombra no chão, menor e mais clara que a dos personagens (ela está no ar)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 20.0, Color(0, 0, 0, 0.25))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
