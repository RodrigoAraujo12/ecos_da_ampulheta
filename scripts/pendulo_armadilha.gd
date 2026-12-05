extends Node2D
## Pêndulo-armadilha da nave da Catedral (Ato I).
## O nó fica no CHÃO, embaixo do ponto onde o pêndulo pendura (por causa do Y-Sort).
## O pêndulo balança de um lado para o outro; a sombra no chão mostra onde ele passa.
## Se acertar o Ren: "Ai!", perde 10% do PV e volta para `retorno` (não mata).

@export var textura: Texture2D
@export var comprimento := 300.0      ## do teto até o chão, em pixels do cenário
@export var amplitude_graus := 18.0
@export var periodo := 2.4            ## segundos para ir e voltar
@export var fase := 0.0               ## 0 a 1: desencontra os pêndulos
@export var largura_golpe := 26.0
@export var retorno := Vector2.ZERO   ## onde o jogador volta ao ser atingido
@export var escala_sprite := 1.0

var _braco: Node2D
var _sprite: Sprite2D
var _tempo := 0.0
var _recarga := 0.0


func _ready() -> void:
	_tempo = fase * periodo
	_braco = Node2D.new()
	_braco.position = Vector2(0, -comprimento)
	add_child(_braco)
	_sprite = Sprite2D.new()
	_sprite.texture = textura
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	if textura:
		# o sprite vai do teto (topo) até o chão (ponta da lâmina)
		var s := comprimento / float(textura.get_height()) * escala_sprite
		_sprite.scale = Vector2.ONE * s
		_sprite.centered = false
		_sprite.offset = Vector2(-textura.get_width() / 2.0, 0)
	_braco.add_child(_sprite)


func _angulo() -> float:
	return deg_to_rad(amplitude_graus) * sin(TAU * _tempo / periodo)


## Onde a ponta do pêndulo está no chão (em relação a este nó).
func ponta() -> Vector2:
	return Vector2(-sin(_angulo()) * comprimento, 0)


func _process(delta: float) -> void:
	_tempo += delta
	_recarga = maxf(0.0, _recarga - delta)
	_braco.rotation = _angulo()
	queue_redraw()
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null or Jogo.em_transicao or Dialogo.ocupado() or _recarga > 0.0:
		return
	var p := global_position + ponta()
	var d := jogador.global_position - p
	if absf(d.x) < largura_golpe and absf(d.y) < 14.0:
		_acertar(jogador)


func _acertar(jogador: Node2D) -> void:
	_recarga = 1.0
	Jogo.em_transicao = true
	var ren: Dictionary = Jogo.dados_heroi("ren")
	var ficha := DadosBatalha.ficha_heroi("ren", int(ren.get("nivel", 1)))
	var pv := int(ren.get("pv", -1))
	if pv < 0:
		pv = int(ficha["pv"])
	ren["pv"] = maxi(1, pv - int(ceil(ficha["pv"] * 0.1)))
	Jogo.piscar(Color(1, 0.3, 0.2), 0.3)
	Jogo.mostrar_aviso("Ai! O pêndulo acertou o Ren. (-10% PV)")
	var t := create_tween()
	t.tween_property(jogador, "global_position", jogador.global_position + Vector2(0, 30), 0.12)
	await t.finished
	await Jogo.escurecer()
	if retorno != Vector2.ZERO:
		jogador.global_position = retorno
		if jogador.has_method("reiniciar_rastro"):
			jogador.reiniciar_rastro()
	await Jogo.clarear()
	Jogo.em_transicao = false


func _draw() -> void:
	# sombra no chão: escurece quando a ponta está perto
	var p := ponta()
	var perto := 1.0 - absf(sin(_angulo())) / maxf(0.01, sin(deg_to_rad(amplitude_graus)))
	draw_set_transform(p, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2.ZERO, largura_golpe + 6.0, Color(0, 0, 0, 0.25 + 0.2 * perto))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
