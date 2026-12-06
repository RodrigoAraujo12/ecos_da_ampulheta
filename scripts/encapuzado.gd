extends StaticBody2D
## Inimigo parado no mapa (Encapuzado, Batedor Vaerin, Cavaleiro Oco, Morcego...).
## Usa a folha 5 x 3 de encapuzado_andar.png (frente / lado / costas; coluna 4 = parado).
## Encostar nele começa a batalha. Vencido, some e não volta mais (guarda a flag `id_flag`).
## Também é usado nas cenas da história (luta na Praça, sala do sino), controlado
## por um script de evento: nesse caso deixe `luta_ao_encostar` desligado.

@export var id_flag := ""              ## ex.: "encapuzado_torre_1" (vazio = volta sempre)
@export var luta_ao_encostar := true
@export var id_inimigo := "encapuzado"   ## qual inimigo de dados_batalha.gd ele vira na luta
## Se não estiver vazio, a luta é contra esta lista (ex.: ["vaerin", "vaerin"])
@export var inimigos: Array[String] = []
## A folha tem caminhada de verdade (colunas 0 a 3)? Então anda com os passos; senão, dá pulinhos.
@export var tem_caminhada := false
## Bicho que voa (ex.: Morcego-Pêndulo): bate as asas sem parar (linha 0, colunas 0 a 3) e flutua.
@export var voa := false

const QPS_ASAS := 10.0

const DISTANCIA_ENCONTRO := 70.0

var _ocupado := false
var _andando := false
var _tempo := randf() * 10.0
var _anim := AnimacaoAndar.new()

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if id_flag != "" and Jogo.flags.get(id_flag, false):
		queue_free()
		return
	olhar_direcao(Vector2.DOWN)


func _process(delta: float) -> void:
	_tempo += delta
	_animar_parado()
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null or _ocupado or not luta_ao_encostar:
		return
	if jogador.global_position.distance_to(global_position) < 260.0:
		olhar_para(jogador.global_position)
	if Jogo.pode_encontrar() \
			and jogador.global_position.distance_to(global_position) < DISTANCIA_ENCONTRO:
		_lutar()


func _lutar() -> void:
	_ocupado = true
	var lista: Array = inimigos.duplicate() if not inimigos.is_empty() else [id_inimigo]
	var resultado := await Jogo.batalha(lista)
	if resultado != "vitoria":
		_ocupado = false
		return
	if id_flag != "":
		Jogo.flags[id_flag] = true
	await derrotado()


func olhar_para(alvo: Vector2) -> void:
	olhar_direcao(alvo - global_position)


## linha 0 = frente, 1 = lado (olhando para a esquerda), 2 = costas
func olhar_direcao(d: Vector2) -> void:
	var linha := 0
	if absf(d.x) > absf(d.y):
		linha = 1
		sprite.flip_h = d.x > 0.0
	else:
		linha = 2 if d.y < 0.0 else 0
		sprite.flip_h = false
	_anim.linha = linha
	if voa:
		return
	sprite.frame = linha * sprite.hframes + 4


## Anda até `destino` dando pulinhos (a folha ainda não tem caminhada).
## Parado: respira (estica um tiquinho) ou, se voa, bate as asas e flutua.
func _animar_parado() -> void:
	if _andando or sprite == null:
		return
	if voa:
		sprite.frame = int(_tempo * QPS_ASAS) % 4
		sprite.position.y = sin(_tempo * 3.0) * 5.0
		return
	sprite.scale.y = 1.0 + sin(_tempo * 2.4) * 0.014


func correr_para(destino: Vector2, velocidade := 420.0) -> void:
	_ocupado = true
	olhar_para(destino)
	var tempo := global_position.distance_to(destino) / velocidade
	var t := create_tween().set_parallel()
	t.tween_property(self, "global_position", destino, tempo)
	if voa:
		await t.finished
		return
	if tem_caminhada:
		_andando = true
		sprite.scale.y = 1.0
		_anim.quadros_por_segundo = clampf(velocidade / 22.0, 7.0, 16.0)
		var direcao := destino - global_position
		while t.is_running():
			_anim.atualizar(sprite, direcao, get_process_delta_time())
			await get_tree().process_frame
		_anim.atualizar(sprite, Vector2.ZERO, 0.0)
		_andando = false
		return
	var pulos := create_tween().set_loops(maxi(1, int(tempo / 0.16)))
	pulos.tween_property(sprite, "position:y", -8.0, 0.08)
	pulos.tween_property(sprite, "position:y", 0.0, 0.08)
	await t.finished
	pulos.kill()
	sprite.position.y = 0.0


## Pisca e desaparece.
func derrotado() -> void:
	_ocupado = true
	var t := create_tween()
	for i in 3:
		t.tween_property(self, "modulate:a", 0.2, 0.08)
		t.tween_property(self, "modulate:a", 1.0, 0.08)
	t.tween_property(self, "modulate:a", 0.0, 0.3)
	await t.finished
	queue_free()


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
