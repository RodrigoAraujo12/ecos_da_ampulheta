extends CharacterBody2D
## Jogador: Ren Altair.
## Anda em 8 direções; nas diagonais segue o ângulo isométrico (2:1) dos cenários.
## A animação usa a folha 5 x 3 (veja animacao_andar.gd).
## Guarda o caminho percorrido (`rastro`) para os seguidores da equipe andarem atrás.
## A origem (0,0) fica nos PÉS do personagem, por causa do Y-Sort.

const MAX_RASTRO := 400

@export var velocidade := 260.0
@export var quadros_por_segundo := 8.0

var direcao := Vector2.DOWN      # para onde está virado
var rastro: Array[Vector2] = []  # posições recentes, da mais nova para a mais antiga

var _anim := AnimacaoAndar.new()

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	_anim.quadros_por_segundo = quadros_por_segundo
	_anim.som_passos = true
	_anim.atualizar(sprite, Vector2.ZERO, 0.0)


func pode_andar() -> bool:
	return not Jogo.em_transicao and not Dialogo.ocupado() and not Jogo.config_aberta


func _physics_process(delta: float) -> void:
	# trapaça F3: o Ren fica meio transparente enquanto os monstros não o veem
	sprite.modulate.a = 0.55 if Jogo.trapacas["furtivo"] else 1.0
	if not pode_andar():
		velocity = Vector2.ZERO
		_anim.atualizar(sprite, Vector2.ZERO, delta)
		return

	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	if absf(entrada.x) > 0.3 and absf(entrada.y) > 0.3:
		# diagonal isométrica: anda 2 para o lado a cada 1 para cima/baixo
		entrada = Vector2(signf(entrada.x), signf(entrada.y) * 0.5).normalized()
	if entrada != Vector2.ZERO:
		direcao = entrada.normalized()

	_anim.atualizar(sprite, entrada, delta)
	velocity = entrada * velocidade
	move_and_slide()
	_registrar_rastro()


## Coloca o rastro todo "atrás" do jogador (usado ao entrar num cenário).
func reiniciar_rastro() -> void:
	rastro.clear()
	var atras := -direcao if direcao != Vector2.ZERO else Vector2.UP
	for i in 60:
		rastro.append(global_position + atras * float(i) * 2.0)


func _registrar_rastro() -> void:
	if rastro.is_empty() or rastro[0].distance_to(global_position) >= 2.0:
		rastro.push_front(global_position)
		if rastro.size() > MAX_RASTRO:
			rastro.pop_back()


func _draw() -> void:
	# sombra no chão (desenhada por baixo do sprite)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
