extends CharacterBody2D
## Jogador: Ren Altair.
## Anda em 8 direções; nas diagonais segue o ângulo isométrico (2:1) dos cenários.
## Folha de sprites: 4 colunas (quadros da caminhada) x 3 linhas (direções):
##   linha 0 = de frente (andando para baixo)
##   linha 1 = de lado (olhando para a esquerda; espelhado para a direita)
##   linha 2 = de costas (andando para cima)
## A origem (0,0) fica nos PÉS do personagem, por causa do Y-Sort.

const LINHA_FRENTE := 0
const LINHA_LADO := 1
const LINHA_COSTAS := 2
## quadro usado quando o personagem está parado, em cada linha
const QUADRO_PARADO := [1, 0, 1]

@export var velocidade := 260.0
@export var quadros_por_segundo := 8.0

var direcao := Vector2.DOWN   # para onde está virado (útil para interação)
var _linha := LINHA_FRENTE
var _tempo := 0.0

@onready var sprite: Sprite2D = $Sprite


func _ready() -> void:
	_mostrar_parado()


func _physics_process(delta: float) -> void:
	if Jogo.em_transicao:
		velocity = Vector2.ZERO
		_mostrar_parado()
		return

	var entrada := Input.get_vector("mover_esquerda", "mover_direita", "mover_cima", "mover_baixo")
	if absf(entrada.x) > 0.3 and absf(entrada.y) > 0.3:
		# diagonal isométrica: anda 2 para o lado a cada 1 para cima/baixo
		entrada = Vector2(signf(entrada.x), signf(entrada.y) * 0.5).normalized()

	if entrada != Vector2.ZERO:
		direcao = entrada.normalized()
		_virar(entrada)
		_tempo += delta
		var quadro := int(_tempo * quadros_por_segundo) % sprite.hframes
		sprite.frame = _linha * sprite.hframes + quadro
	else:
		_mostrar_parado()

	velocity = entrada * velocidade
	move_and_slide()


func _virar(entrada: Vector2) -> void:
	if absf(entrada.x) > 0.1:
		_linha = LINHA_LADO
		sprite.flip_h = entrada.x > 0.0   # o desenho original olha para a esquerda
	elif entrada.y < 0.0:
		_linha = LINHA_COSTAS
		sprite.flip_h = false
	else:
		_linha = LINHA_FRENTE
		sprite.flip_h = false


func _mostrar_parado() -> void:
	_tempo = 0.0
	sprite.frame = _linha * sprite.hframes + QUADRO_PARADO[_linha]


func _draw() -> void:
	# sombra no chão (desenhada por baixo do sprite)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2.ZERO, 24.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
