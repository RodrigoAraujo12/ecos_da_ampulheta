extends StaticBody2D
## Personagem parado no cenário com quem dá para conversar.
## Quando o jogador chega perto, aparece um balãozinho "..." sobre a cabeça.
## Apertando Z (interagir), abre o diálogo de `falas`.
##
## Para um NPC com comportamento especial (ex.: entrar para a equipe),
## crie um script que estende este e sobrescreva `ao_terminar_conversa()`.

@export var nome := ""
@export var distancia_conversa := 115.0
## Se esta flag estiver true em Jogo.flags, o NPC não aparece mais no cenário.
@export var some_com_flag := ""
## Falas escritas no Inspetor, uma por linha (Nome: texto / * narração).
## Usadas quando o script não define `falas`.
@export_multiline var roteiro := ""
## Quando esta flag for true, o NPC passa a dizer `roteiro_troca` (ex.: depois que o Tobias entra).
@export var flag_troca := ""
@export_multiline var roteiro_troca := ""
## Flag marcada quando o jogador conversa com este NPC (ex.: "falou_pescador", usada no julgamento).
@export var flag_ao_falar := ""

## Falas padrão. Cada uma: {"quem": "Nome", "texto": "..."}
var falas: Array = []

var _perto := false
var _balao: Node2D

## Passeio: anda de um lado para o outro, até `passeio` pixels para a direita de onde
## foi colocado (0 = fica parado). Usa a linha "de lado" da folha 5 x 3 (quadros 0 a 3).
## Para quando o jogador chega perto ou durante diálogos.
@export var passeio := 0.0
@export var velocidade_passeio := 32.0
var _origem := Vector2.ZERO
var _sentido := 1.0
var _pausa := 0.0
var _tempo_passo := 0.0

## Respiração (leve sobe-e-desce da altura). Desligue para objetos ou estátuas.
@export var respirar := true
## Estátua do Futuro Parado: cinza, não respira e não se vira para o Ren.
@export var estatua := false
## Sem boneco: só um ponto de conversa (terminal, placa, objeto pintado no fundo).
@export var invisivel := false
var _fase := randf() * TAU

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	if some_com_flag != "" and Jogo.flags.get(some_com_flag, false):
		queue_free()
		return
	if invisivel:
		sprite.visible = false
	if falas.is_empty() and roteiro != "":
		falas = Roteiro.ler(roteiro)
	if estatua:
		respirar = false
		passeio = 0.0
		sprite.material = material_estatua()
	_origem = position
	_pausa = randf_range(0.5, 2.0)
	_balao = _criar_balao()
	_balao.visible = false
	add_child(_balao)


func _process(_delta: float) -> void:
	# respira: estica um tiquinho na altura (a folha toda fica viva sem quadros novos)
	if sprite and respirar:
		sprite.scale.y = absf(sprite.scale.x) * (1.0 + sin(Time.get_ticks_msec() / 1000.0 * 2.4 + _fase) * 0.014)
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	_perto = jogador.global_position.distance_to(global_position) < distancia_conversa
	if passeio > 0.0:
		_passear(_delta)
	_balao.visible = _perto and not Dialogo.ocupado() and not Jogo.em_transicao
	if _balao.visible:
		_balao.position.y = -128.0 + sin(Time.get_ticks_msec() / 200.0) * 3.0
	if _perto and not Dialogo.ocupado() and not Jogo.em_transicao \
			and Input.is_action_just_pressed("interagir"):
		if not estatua:
			_virar_para(jogador.global_position)
		conversar()


func _passear(delta: float) -> void:
	if _perto or Dialogo.ocupado() or Jogo.em_transicao:
		if sprite.frame >= sprite.hframes and sprite.frame < sprite.hframes + 4:
			sprite.frame = 1 * sprite.hframes + 4   # parou no meio do passo: fica parado de lado
		return
	if _pausa > 0.0:
		_pausa -= delta
		sprite.frame = 1 * sprite.hframes + 4
		return
	position.x += _sentido * velocidade_passeio * delta
	var fim := position.x - _origem.x
	if (_sentido > 0.0 and fim >= passeio) or (_sentido < 0.0 and fim <= 0.0):
		position.x = _origem.x + clampf(fim, 0.0, passeio)
		_sentido = -_sentido
		_pausa = randf_range(1.0, 3.0)
	sprite.flip_h = _sentido > 0.0
	_tempo_passo += delta
	# passos no ritmo da velocidade (uns 28 px por passo), para as pernas não "patinarem"
	sprite.frame = 1 * sprite.hframes + int(_tempo_passo * clampf(velocidade_passeio / 14.0, 3.0, 8.0)) % 4


## Material cinza de pedra (sem cor nenhuma), usado nas estátuas do Futuro Parado.
static func material_estatua() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(vec3(l * 0.85 + 0.08) * vec3(0.92, 0.95, 1.05), c.a);
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


func conversar() -> void:
	if flag_ao_falar != "":
		Jogo.flags[flag_ao_falar] = true
	if flag_troca != "" and Jogo.flags.get(flag_troca, false) and roteiro_troca != "":
		await Dialogo.falar(Roteiro.ler(roteiro_troca))
		ao_terminar_conversa()
		return
	await Dialogo.falar(falas)
	ao_terminar_conversa()


## Sobrescreva para fazer algo quando a conversa acabar.
func ao_terminar_conversa() -> void:
	pass


func _virar_para(alvo: Vector2) -> void:
	var d := alvo - global_position
	# folha 5 x 3: linha 0 frente, 1 lado (olhando para a esquerda), 2 costas; coluna 4 = parado
	if absf(d.x) > absf(d.y):
		sprite.frame = 1 * sprite.hframes + 4
		sprite.flip_h = d.x > 0.0
	elif d.y < 0.0:
		sprite.frame = 2 * sprite.hframes + 4
		sprite.flip_h = false
	else:
		sprite.frame = 0 * sprite.hframes + 4
		sprite.flip_h = false


func _criar_balao() -> Node2D:
	var b := BalaoFala.new()
	return b


## Balão de "..." animado, do pack PVFX (thinking-dots, quadros de 36 x 36).
class BalaoFala extends Node2D:
	const TEX := preload("res://assets/efeitos/pvfx/thinking-dots.png")
	const QUADROS := 18
	const MS_QUADRO := 75
	var _spr: Sprite2D
	func _ready() -> void:
		z_index = 20
		_spr = Sprite2D.new()
		_spr.texture = TEX
		_spr.hframes = 8
		_spr.vframes = 3
		_spr.centered = false
		_spr.scale = Vector2.ONE * 2.0
		# a pontinha de baixo do balão fica perto da origem, como no balão antigo
		_spr.position = Vector2(-36, -36)
		add_child(_spr)
	func _process(_delta: float) -> void:
		if visible:
			_spr.frame = int(Time.get_ticks_msec() / MS_QUADRO) % QUADROS
