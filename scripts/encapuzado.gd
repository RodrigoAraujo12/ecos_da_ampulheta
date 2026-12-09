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
## Flutua parado (um quadro só, olhando para a direita), como o Drone e a Gota do Futuro Parado.
@export var flutua := false

const QPS_ASAS := 10.0

@export_group("Andar pelo mapa (como em Chrono Cross)")
## Anda à toa perto de onde foi colocado (só se a folha tiver caminhada).
@export var vagar := true
@export var raio_vagar := 110.0
@export var velocidade_vagar := 45.0
## Vem atrás do Ren quando ele chega perto.
@export var persegue := true
@export var raio_perseguir := 190.0
@export var velocidade_perseguir := 95.0
@export_group("")

const DISTANCIA_ENCONTRO := 70.0

var _ocupado := false
var _andando := false
var _tempo := randf() * 10.0
var _anim := AnimacaoAndar.new()
var _casa := Vector2.ZERO
var _alvo_vagar := Vector2.INF
var _espera := randf_range(0.5, 2.5)
var _perseguindo := false
var _camada := -1   # camada de colisão original (F3 deixa o Ren passar por dentro)

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if id_flag != "" and Jogo.flags.get(id_flag, false):
		queue_free()
		return
	olhar_direcao(Vector2.DOWN)
	_casa = global_position


func _process(delta: float) -> void:
	_tempo += delta
	_atualizar_furtivo()
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null or _ocupado or not luta_ao_encostar:
		_animar_parado()
		return
	var distancia := jogador.global_position.distance_to(global_position)
	if tem_caminhada and not voa:
		_mover_sozinho(jogador, distancia, delta)
	else:
		_animar_parado()
		if distancia < 260.0 and not Jogo.trapacas["furtivo"]:
			olhar_para(jogador.global_position)
	if Jogo.pode_encontrar() and distancia < DISTANCIA_ENCONTRO:
		_lutar()


## Vaga perto de casa; se o Ren chegar perto, vai atrás dele; se ele fugir, desiste e volta.
func _mover_sozinho(jogador: Node2D, distancia: float, delta: float) -> void:
	var livre := Jogo.mapa_livre()
	var direcao := Vector2.ZERO
	var velocidade := velocidade_vagar
	var pode_ver := Jogo.pode_encontrar()   # false com a trapaça F3 ligada
	if persegue and pode_ver and distancia < raio_perseguir \
			and global_position.distance_to(_casa) < raio_vagar * 2.5:
		_perseguindo = true
	elif _perseguindo and (not pode_ver or distancia > raio_perseguir * 1.6 \
			or global_position.distance_to(_casa) > raio_vagar * 3.0):
		_perseguindo = false
		_alvo_vagar = _casa
	if _perseguindo:
		direcao = jogador.global_position - global_position
		velocidade = velocidade_perseguir
	elif vagar and livre:
		if _alvo_vagar == Vector2.INF:
			_espera -= delta
			if _espera <= 0.0:
				var a := randf() * TAU
				_alvo_vagar = _casa + Vector2(cos(a), sin(a) * 0.6) * randf_range(raio_vagar * 0.3, raio_vagar)
		else:
			direcao = _alvo_vagar - global_position
			if direcao.length() < 6.0:
				_alvo_vagar = Vector2.INF
				_espera = randf_range(1.0, 3.0)
				direcao = Vector2.ZERO
	if direcao == Vector2.ZERO:
		_andando = false
		_anim.atualizar(sprite, Vector2.ZERO, delta)
		_animar_parado()
		return
	_andando = true
	sprite.scale.y = absf(sprite.scale.x)
	var passo := direcao.normalized() * velocidade * delta
	var batida := move_and_collide(passo)
	if batida and not _perseguindo:
		# bateu numa parede: desiste desse ponto e espera um pouco
		_alvo_vagar = Vector2.INF
		_espera = randf_range(0.5, 1.5)
	_anim.quadros_por_segundo = 6.0 if velocidade < 60.0 else 10.0
	_anim.atualizar(sprite, direcao, delta)


## Trapaça F3: o Ren fica invisível para os monstros e atravessa eles.
func _atualizar_furtivo() -> void:
	if _camada < 0:
		_camada = collision_layer
	collision_layer = 0 if Jogo.trapacas["furtivo"] else _camada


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
	# Bicho que voa, ou folha de batalha usada no mapa (só olha para a direita): só espelha.
	if flutua or sprite.hframes * sprite.vframes < 5:
		if absf(d.x) > 2.0:
			sprite.flip_h = d.x < 0.0
		return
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
	if flutua:
		sprite.position.y = sin(_tempo * 2.2) * 4.0
		return
	if voa:
		sprite.frame = int(_tempo * QPS_ASAS) % 4
		sprite.position.y = sin(_tempo * 3.0) * 5.0
		return
	sprite.scale.y = absf(sprite.scale.x) * (1.0 + sin(_tempo * 2.4) * 0.014)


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
		sprite.scale.y = absf(sprite.scale.x)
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
