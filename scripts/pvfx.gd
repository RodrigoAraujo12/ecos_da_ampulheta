class_name Pvfx
extends Sprite2D
## Efeitos do pacote PVFX Foundry (CC0), em assets/efeitos/pvfx/<nome>.png.
## As folhas são grades: quadros de tamanho fixo, da esquerda para a direita
## e de cima para baixo. Os efeitos em laço ficam para sempre; os outros
## somem sozinhos no fim.
##
## Uso: Pvfx.tocar(pai, "alert-exclaim", posicao, 2.0)

const PASTA := "res://assets/efeitos/pvfx/"

## nome -> [largura, altura, colunas, linhas, quadros, ms por quadro, laço]
const DADOS := {
	"water-sparkle": [96, 48, 8, 3, 24, 80, true],
	"rain": [128, 128, 8, 3, 24, 60, true],
	"fireflies": [96, 64, 8, 5, 40, 80, true],
	"falling-leaves": [128, 128, 8, 12, 96, 70, true],
	"dust-motes": [96, 96, 8, 4, 32, 80, true],
	"magic-motes": [64, 64, 8, 3, 24, 80, true],
	"rising-embers": [64, 96, 8, 4, 30, 80, true],
	"footstep-puff": [38, 28, 8, 2, 9, 60, false],
	"water-surface-ripples": [56, 36, 8, 2, 16, 75, true],
	"alert-exclaim": [36, 36, 8, 2, 13, 70, false],
	"question-mark": [36, 36, 8, 2, 13, 75, false],
	"thinking-dots": [36, 36, 8, 3, 18, 75, true],
	"music-notes": [48, 48, 8, 3, 24, 80, true],
	"sweat-drop": [34, 36, 8, 2, 13, 70, false],
	"anger-vein": [34, 34, 8, 2, 12, 70, true],
}

@export var efeito := "water-sparkle":
	set(v):
		efeito = v
		if is_inside_tree():
			_montar()
## Começa num quadro sorteado, para vários iguais não piscarem juntos.
@export var fase_aleatoria := true
## Brilho somado (luz) em vez de pintura normal.
@export var luz := false
## Segundos parado entre uma volta e outra (só nos efeitos em laço). 0 = direto.
@export var pausa := 0.0
## Se > 0, o efeito some sozinho depois desse tempo (segundos). Num efeito
## sem laço, o último quadro fica parado até lá (usado nos balões de emoção).
var duracao := 0.0

var _quadros := 1
var _ms := 80.0
var _laco := true
var _tempo := 0.0
var _vida := 0.0


static func tocar(pai: Node, nome: String, pos: Vector2, escala := 2.0, cor := Color.WHITE) -> Pvfx:
	if not DADOS.has(nome):
		push_warning("Pvfx: efeito desconhecido %s" % nome)
		return null
	var e := Pvfx.new()
	e.efeito = nome
	e.fase_aleatoria = false
	e.scale = Vector2.ONE * escala
	e.modulate = cor
	pai.add_child(e)
	e.global_position = pos
	return e


## Balão de emoção em cima de um personagem (segue ele enquanto anda).
## `nome`: "alert-exclaim" (!), "question-mark" (?), "thinking-dots" (...),
## "music-notes", "sweat-drop" ou "anger-vein". Os de laço somem após `segundos`.
static func emocao(alvo: Node2D, nome := "alert-exclaim", altura := 130.0, segundos := 1.6) -> Pvfx:
	if alvo == null or not DADOS.has(nome):
		return null
	var e := Pvfx.new()
	e.efeito = nome
	e.fase_aleatoria = false
	e.duracao = segundos
	e.scale = Vector2.ONE * 2.0
	e.z_index = 30
	e.position = Vector2(0, -altura)
	alvo.add_child(e)
	return e


func _ready() -> void:
	_montar()


func _montar() -> void:
	if not DADOS.has(efeito):
		return
	var d: Array = DADOS[efeito]
	texture = load(PASTA + efeito + ".png")
	hframes = d[2]
	vframes = d[3]
	_quadros = d[4]
	_ms = float(d[5])
	_laco = d[6]
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if luz:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	_tempo = randf() * _quadros * _ms / 1000.0 if fase_aleatoria else 0.0
	frame = 0


func _process(delta: float) -> void:
	_tempo += delta
	_vida += delta
	var volta := _quadros * _ms / 1000.0 + (pausa if _laco else 0.0)
	if not _laco and _tempo >= volta and duracao <= 0.0:
		queue_free()
		return
	if duracao > 0.0 and _vida >= duracao:
		queue_free()
		return
	var t := fmod(_tempo, volta) if _laco else _tempo
	var q := int(t * 1000.0 / _ms)
	if not _laco and duracao > 0.0:
		# balão: entra, segura um quadro cheio e só faz a saída no fim
		var segura := maxi(0, _quadros - 5)
		var saida := (_quadros - segura - 1) * _ms / 1000.0
		if _vida < duracao - saida:
			q = mini(q, segura)
		else:
			q = segura + 1 + int((_vida - (duracao - saida)) * 1000.0 / _ms)
	visible = q < _quadros or not _laco
	frame = clampi(q, 0, _quadros - 1)
