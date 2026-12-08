class_name AnimacaoAndar
extends RefCounted
## Escolhe o quadro certo de uma folha de caminhada 5 x 3:
##   linha 0 = de frente, linha 1 = de lado (olhando para a esquerda), linha 2 = de costas.
##   colunas 0 a 3 = os 4 quadros da caminhada; coluna 4 = parado.
## Usado pelo jogador e pelos seguidores da equipe.

const LINHA_FRENTE := 0
const LINHA_LADO := 1
const LINHA_COSTAS := 2
const QUADROS_ANDAR := 4
const COLUNA_PARADO := 4

var quadros_por_segundo := 8.0
## Toca um passo baixinho quando o pé encosta no chão (quadros 0 e 2). Só o jogador usa.
var som_passos := false
var _ultimo_quadro := -1
var linha := LINHA_FRENTE
var _tempo := 0.0


## Chame todo quadro. `movimento` é a direção em que o personagem está andando
## (Vector2.ZERO = parado).
func atualizar(sprite: Sprite2D, movimento: Vector2, delta: float) -> void:
	if movimento.length() < 0.01:
		_tempo = 0.0
		_ultimo_quadro = -1
		sprite.frame = linha * sprite.hframes + COLUNA_PARADO
		return
	if absf(movimento.x) > absf(movimento.y) * 0.4:
		linha = LINHA_LADO
		sprite.flip_h = movimento.x > 0.0
	elif movimento.y < 0.0:
		linha = LINHA_COSTAS
		sprite.flip_h = false
	else:
		linha = LINHA_FRENTE
		sprite.flip_h = false
	_tempo += delta
	var q := int(_tempo * quadros_por_segundo) % QUADROS_ANDAR
	if som_passos and q != _ultimo_quadro and (q == 0 or q == 2):
		Som.efeito("passo", -18.0, 0.1)
	_ultimo_quadro = q
	sprite.frame = linha * sprite.hframes + q
