extends Node2D
## Caranguejo-Relógio andando de lado no mapa (inimigo visível).
## Vai e volta entre a posição onde foi colocado e `patrulha` pixels de distância.
## Encostar nele começa a batalha. Vencido, some e não volta (flag `id_flag`).

@export var id_flag := ""                    ## ex.: "caranguejo_torre_1"
@export var patrulha := Vector2(160, 40)     ## até onde ele anda (ida e volta)
@export var velocidade := 45.0
@export var id_inimigo := "caranguejo"   ## qual inimigo de dados_batalha.gd ele vira na luta

const DISTANCIA_ENCONTRO := 48.0

var _inicio := Vector2.ZERO
var _progresso := 0.0
var _sentido := 1.0
var _tempo := 0.0
var _ocupado := false

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if id_flag != "" and Jogo.flags.get(id_flag, false):
		queue_free()
		return
	_inicio = position
	_progresso = randf()


func _process(delta: float) -> void:
	if _ocupado:
		return
	_tempo += delta
	if not Dialogo.ocupado() and not Jogo.em_transicao:
		var tamanho := maxf(patrulha.length(), 1.0)
		_progresso += _sentido * velocidade * delta / tamanho
		if _progresso > 1.0 or _progresso < 0.0:
			_sentido = -_sentido
			_progresso = clampf(_progresso, 0.0, 1.0)
			# para um pouquinho antes de voltar
			_ocupado = true
			await get_tree().create_timer(randf_range(0.4, 1.2)).timeout
			_ocupado = false
		position = _inicio + patrulha * _progresso
	# andando de lado: troca os 4 quadros das patas e balança um pouquinho
	if sprite.hframes > 1:
		sprite.frame = int(_tempo * 10.0) % sprite.hframes
	sprite.position = Vector2(sin(_tempo * 22.0) * 1.0, -abs(sin(_tempo * 11.0)) * 1.5)

	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador and Jogo.pode_encontrar() \
			and jogador.global_position.distance_to(global_position) < DISTANCIA_ENCONTRO:
		_lutar()


func _lutar() -> void:
	_ocupado = true
	var resultado := await Jogo.batalha([id_inimigo])
	if resultado != "vitoria":
		_ocupado = false
		return
	if id_flag != "":
		Jogo.flags[id_flag] = true
	var t := create_tween()
	for i in 3:
		t.tween_property(self, "modulate:a", 0.2, 0.08)
		t.tween_property(self, "modulate:a", 1.0, 0.08)
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	await t.finished
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 22.0, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
