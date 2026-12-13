extends Node2D
## Brilhos piscando na água (efeito "water-sparkle" do PVFX).
## Vai como filho do nó AguaViva: sorteia pontos onde a textura da água é
## opaca e põe um brilho em cada um. Os pontos são sempre os mesmos.

## Quantos brilhos por 10 000 pixels de água da imagem (o total fica entre 3 e `maximo`).
@export var densidade := 0.8
@export var maximo := 24
## Tamanho do brilho na tela (1 = pixel da folha vira 1 pixel da tela).
@export var tamanho := 2.0
@export var cor := Color(1, 1, 1, 1)
@export var semente := 7


func _ready() -> void:
	var pai := get_parent() as Sprite2D
	if pai == null or pai.texture == null:
		return
	var img := pai.texture.get_image()
	if img == null:
		return
	if img.is_compressed():
		img.decompress()
	var rng := RandomNumberGenerator.new()
	rng.seed = semente
	# conta a água numa grade grossa para saber a área
	var passo := 8
	var area := 0
	for y in range(0, img.get_height(), passo):
		for x in range(0, img.get_width(), passo):
			if img.get_pixel(x, y).a > 0.5:
				area += passo * passo
	var n := clampi(int(area / 10000.0 * densidade), 3, maximo)
	var escala_local := tamanho / maxf(pai.scale.x, 0.01)
	# meia largura do brilho, em pixels da imagem: o ponto precisa ter água em volta
	var mx := int(30.0 * escala_local)
	var my := int(12.0 * escala_local)
	var postos: Array[Vector2] = []
	var tentativas := 0
	while postos.size() < n and tentativas < 4000:
		tentativas += 1
		var x := rng.randi_range(mx, img.get_width() - 1 - mx)
		var y := rng.randi_range(my, img.get_height() - 1 - my)
		if not (_agua(img, x, y) and _agua(img, x - mx, y) and _agua(img, x + mx, y)
				and _agua(img, x, y - my) and _agua(img, x, y + my)):
			continue
		var p := Vector2(x, y)
		var perto := false
		for q in postos:
			if q.distance_to(p) < mx * 1.6:
				perto = true
				break
		if perto:
			continue
		postos.append(p)
		var b := Pvfx.new()
		b.efeito = "water-sparkle"
		b.luz = true
		b.pausa = rng.randf_range(0.0, 1.2)
		b.scale = Vector2.ONE * escala_local
		b.modulate = cor
		b.position = p
		add_child(b)


func _agua(img: Image, x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return false
	return img.get_pixel(x, y).a > 0.5
