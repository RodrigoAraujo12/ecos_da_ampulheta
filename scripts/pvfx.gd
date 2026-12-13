class_name Pvfx
extends Sprite2D
## Efeitos do pacote PVFX Foundry (CC0), em assets/efeitos/pvfx/<nome>.png.
## As folhas são grades: quadros de tamanho fixo, da esquerda para a direita
## e de cima para baixo. Os efeitos em laço ficam para sempre; os outros
## somem sozinhos no fim.
##
## Uso: Pvfx.tocar(pai, "alert-exclaim", posicao, 2.0)

const PASTA := "res://assets/efeitos/pvfx/"

## nome -> [largura, altura, colunas, linhas, quadros, ms por quadro, laço,
##          (opcional) apoio x, apoio y]. Com apoio, a posição do nó cai
##          nesse ponto do quadro (ex.: o pé de um raio) em vez do centro.
const DADOS := {
	"water-sparkle": [96, 48, 8, 3, 24, 80, true],
	"rain": [128, 128, 8, 3, 24, 60, true],
	"fireflies": [96, 64, 8, 5, 40, 80, true],
	"falling-leaves": [128, 128, 8, 12, 96, 70, true],
	"dust-motes": [96, 96, 8, 4, 32, 80, true],
	"pollen-drift": [64, 96, 8, 4, 32, 75, true, 32, 92],
	"cloud-drift": [128, 128, 8, 12, 96, 80, true],
	"fog-bank": [160, 56, 8, 15, 120, 100, true],
	"sunbeams": [128, 96, 8, 4, 30, 80, true],
	"chimney-smoke": [61, 64, 8, 3, 24, 80, true, 12, 61],
	"lava-bubbles": [64, 32, 8, 3, 20, 80, true, 32, 20],
	"campfire-sparks": [48, 54, 8, 3, 20, 75, true, 24, 45],
	"magic-motes": [64, 64, 8, 3, 24, 80, true],
	"rising-embers": [64, 96, 8, 4, 30, 80, true],
	"footstep-puff": [38, 28, 8, 2, 9, 60, false],
	"water-surface-ripples": [56, 36, 8, 2, 16, 75, true],
	"water-surface-ripples-ouro": [56, 36, 8, 2, 16, 75, true],
	"alert-exclaim": [36, 36, 8, 2, 13, 70, false],
	"question-mark": [36, 36, 8, 2, 13, 75, false],
	"thinking-dots": [36, 36, 8, 3, 18, 75, true],
	"music-notes": [48, 48, 8, 3, 24, 80, true],
	"sweat-drop": [34, 36, 8, 2, 13, 70, false],
	"anger-vein": [34, 34, 8, 2, 12, 70, true],
	# batalha (os dois últimos números: ponto de apoio dentro do quadro)
"fireball-impact": [96, 64, 8, 2, 15, 70, false, 72, 38],
	"big-explosion": [128, 128, 8, 3, 18, 70, false, 64, 113],
	"holy-smite": [80, 120, 8, 2, 14, 80, false, 40, 108],
	"holy-nova": [128, 108, 8, 4, 25, 70, false, 64, 48],
	"earth-spike": [128, 64, 8, 3, 22, 70, false, 62, 54],
	"rockfall": [128, 134, 8, 4, 31, 70, false, 64, 122],
	"air-burst": [112, 74, 8, 3, 17, 60, false, 8, 44],
	"wind-blade": [96, 44, 8, 2, 16, 60, false, 0, 22],
	"water-splash": [112, 80, 8, 3, 22, 70, false, 56, 66],
	"tidal-wave": [96, 56, 8, 3, 20, 70, false, 48, 47],
	"lightning-strike": [96, 128, 8, 3, 18, 80, false, 38, 118],
	"thunderclap": [128, 112, 8, 2, 11, 60, false, 64, 72],
	"shadow-burst": [112, 108, 8, 2, 14, 70, false, 56, 54],
	"fireball-flight": [72, 32, 6, 1, 6, 70, true, 58, 16],
	"holy-lance-flight": [72, 28, 8, 1, 8, 70, true, 64, 14],
	"shadow-bolt-flight": [68, 32, 6, 1, 6, 70, true, 50, 16],
	"water-bolt-flight": [56, 28, 6, 1, 6, 70, true, 40, 14],
	"lightning-bolt-flight": [72, 32, 8, 2, 10, 60, true, 58, 16],
	"thorn-shot-flight": [64, 28, 8, 1, 8, 70, true, 46, 14],
	"arcane-bolt-flight": [68, 32, 8, 1, 8, 60, true, 50, 16],
	"fire-cast": [64, 64, 8, 2, 15, 60, false, 32, 38],
	"holy-cast": [64, 64, 8, 2, 16, 60, false, 32, 28],
	"nature-cast": [64, 64, 8, 2, 13, 70, false, 32, 36],
	"water-cast": [64, 64, 8, 2, 13, 70, false, 32, 28],
	"lightning-cast": [64, 64, 8, 2, 15, 60, false, 32, 32],
	"shadow-cast": [64, 64, 8, 2, 13, 70, false, 32, 36],
	"arcane-cast": [64, 64, 8, 2, 13, 70, false, 32, 34],
	"hit-spark": [64, 64, 8, 1, 8, 80, false, 32, 32],
	"crit-hit": [96, 80, 8, 2, 11, 70, false, 48, 40],
	"magic-hit": [48, 48, 8, 2, 14, 60, false, 24, 24],
	"death-poof": [48, 48, 8, 2, 13, 70, false, 24, 28],
	"burning-aura": [48, 64, 8, 2, 12, 75, true, 24, 54],
	"slowed": [48, 56, 8, 2, 16, 80, true, 24, 50],
	"haste": [72, 52, 8, 2, 16, 60, true, 48, 47],
	"target-mark": [68, 68, 8, 2, 16, 60, true, 34, 34],
	"stun-stars": [48, 32, 8, 2, 16, 75, true, 24, 16],
	"blessed": [48, 64, 8, 2, 16, 80, true, 24, 58],
	"frost-armor": [60, 64, 8, 2, 16, 75, true, 30, 60],
	"angel-feathers": [56, 72, 8, 3, 21, 70, false, 28, 17],
	"barrier-block": [40, 56, 8, 2, 16, 55, false, 20, 28],
	"shield-bubble": [72, 88, 8, 2, 16, 75, true, 36, 84],
	"lock-on-reticle": [48, 48, 8, 2, 12, 60, false, 24, 24],
	"buff-arrow": [40, 48, 8, 2, 13, 60, false, 20, 42],
	"holy-heal": [64, 96, 8, 3, 21, 80, false, 32, 86],
	"heal-plus": [46, 48, 8, 2, 13, 70, false, 23, 38],
	"level-up": [64, 96, 8, 3, 20, 70, false, 32, 88],
	"poisoned": [64, 80, 8, 3, 18, 80, true, 32, 72],
	"arrow-flight": [51, 15, 8, 1, 8, 60, true, 45, 7],
	"arrow-impact": [64, 32, 8, 3, 17, 60, false, 50, 17],
	# golpes dos heróis
	"holy-sword-fall": [104, 112, 8, 2, 14, 60, false, 52, 100],
	"hammer-smash": [84, 56, 8, 2, 15, 60, false, 44, 44],
	"ground-slam": [128, 64, 8, 3, 19, 70, false, 64, 44],
	"shockwave-ring": [120, 52, 8, 2, 16, 70, false, 60, 30],
	"fire-nova": [96, 64, 8, 3, 19, 60, false, 48, 44],
	"fire-pillar": [64, 112, 8, 3, 24, 70, false, 32, 102],
	"rock-shatter": [64, 56, 8, 3, 18, 60, false, 30, 44],
	"hex-sigil": [64, 66, 8, 3, 22, 70, false, 32, 36],
	"water-bolt-impact": [72, 52, 8, 3, 18, 70, false, 50, 26],
	"sonic-boom": [128, 96, 8, 2, 16, 60, false, 44, 48],
	"lightning-whip": [138, 88, 8, 2, 14, 60, false, 14, 44],
	# círculos de magia
	"magic-circle": [96, 64, 8, 3, 20, 80, false, 48, 47],
	"magic-circle-cinza": [96, 64, 8, 3, 20, 80, false, 48, 47],  # cinza: pinta com a cor do elemento
	"rune-trap": [64, 48, 8, 3, 19, 65, false, 32, 39],
	# sci-fi e avisos de golpe
	"plasma-bolt-flight-violeta": [72, 28, 8, 1, 8, 60, true, 65, 14],
	"plasma-impact-violeta": [88, 64, 8, 3, 18, 60, false, 54, 32],
	"laser-impact-violeta": [80, 56, 8, 3, 18, 60, false, 64, 30],
	"arcane-beam": [168, 64, 8, 1, 8, 75, true, 18, 32],
	"laser-beam": [128, 24, 8, 1, 8, 60, true, 12, 12],
	"laser-impact": [80, 56, 8, 3, 18, 60, false, 64, 30],
	"plasma-bolt-flight": [72, 28, 8, 1, 8, 60, true, 65, 14],
	"plasma-impact": [88, 64, 8, 3, 18, 60, false, 54, 32],
	"emp-pulse": [120, 120, 8, 2, 14, 60, false, 60, 60],
	"scanner-sweep": [104, 64, 8, 3, 24, 70, true, 52, 30],
	"hologram-glitch": [48, 64, 8, 2, 16, 75, true, 24, 60],
	"energy-shield": [88, 64, 8, 2, 16, 75, true, 44, 57],
	"mech-explosion": [120, 128, 8, 3, 19, 70, false, 60, 119],
	"railgun-shot": [160, 32, 8, 2, 15, 60, false, 9, 16],
	"aoe-circle-warn": [96, 64, 8, 3, 19, 65, false, 48, 32],
	"enrage-flare": [64, 64, 8, 2, 12, 75, true, 32, 54],
	"laser-sightline": [128, 32, 8, 2, 12, 60, true, 14, 16],
	"boss-roar-wave": [128, 104, 8, 2, 15, 70, false, 64, 58],
	"danger-exclamation": [48, 48, 8, 2, 12, 60, false, 24, 28],
	"teleport-beam": [48, 72, 8, 2, 13, 60, false, 24, 66],
	"petal-gust": [96, 64, 8, 2, 15, 70, false, 48, 32],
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
	offset = Vector2(d[0] * 0.5 - d[7], d[1] * 0.5 - d[8]) if d.size() >= 9 else Vector2.ZERO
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
