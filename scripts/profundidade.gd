extends Node2D
## Peças recortadas do próprio cenário (arcos, colunas, árvores, cercas) que ficam na
## frente ou atrás do personagem conforme a altura dos pés (Y-Sort).
## Cada filho é um Sprite2D com `position.y` na base do objeto e `offset` para cima.
## Por padrão a peça tampa o jogador de verdade (alfa_atras = 1). Se quiser que uma
## peça grande fique meio transparente com o jogador atrás, baixe alfa_atras no nó
## Profundidade da cena. Peças finas e as marcadas com o metadado `sem_transparencia`
## nunca mudam.

## Transparência da peça com o jogador atrás (1 = não muda).
@export_range(0.2, 1.0, 0.05) var alfa_atras := 1.0
## Fração do corpo coberta pela peça para ela ficar transparente.
@export_range(0.1, 1.0, 0.05) var cobertura_minima := 0.55
## Velocidade da transição de transparência.
@export var velocidade := 6.0

var _jogador: Node2D
var _imagens := {}  # Sprite2D -> Image (para saber se o pixel é transparente)


func _ready() -> void:
	y_sort_enabled = true


func _process(delta: float) -> void:
	if _jogador == null or not is_instance_valid(_jogador):
		_jogador = get_tree().get_first_node_in_group("jogador") as Node2D
		if _jogador == null:
			return
	# corpo aproximado do jogador: pés na posição, ~100 px para cima
	var pes := _jogador.global_position
	var pontos := []
	for dy in [-85, -65, -45, -25, -8]:
		for dx in [-15, -5, 5, 15]:
			pontos.append(pes + Vector2(dx, dy))
	for filho in get_children():
		var s := filho as Sprite2D
		if s == null or s.texture == null:
			continue
		var atras := not s.has_meta("sem_transparencia") and pes.y < s.global_position.y and _cobertos(s, pontos) > pontos.size() * cobertura_minima
		var alvo := alfa_atras if atras else 1.0
		s.modulate.a = move_toward(s.modulate.a, alvo, velocidade * delta)


## Quantos destes pontos (em coordenadas globais) caem num pixel visível da peça.
func _cobertos(s: Sprite2D, pontos: Array) -> int:
	if not _imagens.has(s):
		_imagens[s] = s.texture.get_image()
	var img: Image = _imagens[s]
	var n := 0
	for p in pontos:
		var local: Vector2 = (p - s.global_position) / s.global_scale - s.offset
		var area := Rect2(Vector2.ZERO, img.get_size())
		if s.region_enabled:
			area = s.region_rect
		var x := int(local.x + area.position.x)
		var y := int(local.y + area.position.y)
		if area.has_point(Vector2(x, y)) and x < img.get_width() and y < img.get_height() \
				and img.get_pixel(x, y).a > 0.5:
			n += 1
	return n
