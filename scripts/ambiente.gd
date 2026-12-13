extends Node2D
## Efeito de ambiente espalhado pelo cenário (vaga-lumes, folhas caindo, poeira
## de luz, brasas...), usando as folhas do PVFX. Vai dentro de Frente.
## Os pontos são sorteados dentro do Fundo, sempre os mesmos para a mesma semente.

@export var efeito := "fireflies"
## Quantos efeitos espalhar pelo cenário.
@export var quantidade := 8
## Tamanho na tela (1 = pixel da folha vira 1 pixel da tela).
@export var tamanho := 2.0
@export var cor := Color(1, 1, 1, 1)
## Brilho somado (bom para vaga-lumes, brasas e poeira de luz).
@export var luz := true
## Só nesta faixa do cenário (0 a 1, em proporção do Fundo). Ex.: (0, 0, 1, 0.5) = metade de cima.
@export var faixa := Rect2(0, 0, 1, 1)
@export var semente := 3
## Se tiver pontos (coordenadas da cena), usa eles em vez de sortear. Ex.: chaminés.
@export var pontos: PackedVector2Array = []


func _ready() -> void:
	if not pontos.is_empty():
		for p in pontos:
			_criar(p)
		return
	var fundo := get_node_or_null("../../Fundo") as Sprite2D
	var tam := Vector2(1280, 720)
	var origem := Vector2.ZERO
	if fundo and fundo.texture:
		tam = fundo.texture.get_size() * fundo.scale
		origem = fundo.position
	var area := Rect2(origem + tam * faixa.position, tam * faixa.size)
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	# espalha numa grade embaralhada, para não amontoar
	var colunas := maxi(1, int(ceil(sqrt(quantidade * area.size.x / maxf(area.size.y, 1.0)))))
	var linhas := maxi(1, int(ceil(float(quantidade) / colunas)))
	var celulas: Array[Vector2i] = []
	for y in linhas:
		for x in colunas:
			celulas.append(Vector2i(x, y))
	for i in range(celulas.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var t := celulas[i]
		celulas[i] = celulas[j]
		celulas[j] = t
	var cel := area.size / Vector2(colunas, linhas)
	for k in mini(quantidade, celulas.size()):
		var c := celulas[k]
		var p := area.position + (Vector2(c) + Vector2(rng.randf_range(0.2, 0.8), rng.randf_range(0.2, 0.8))) * cel
		_criar(p)


func _criar(p: Vector2) -> void:
	var e := Pvfx.new()
	e.efeito = efeito
	e.luz = luz
	e.scale = Vector2.ONE * tamanho
	e.modulate = cor
	e.position = p
	add_child(e)
