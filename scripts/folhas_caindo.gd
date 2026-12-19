extends CPUParticles2D
## Folhas caindo de uma copa, girando e indo com o vento.
## Coloque o nó em cima da copa (coordenadas do cenário). Sem textura, desenha uma folhinha sozinho;
## com textura, use uma folha de quadros na horizontal (ex.: 4 quadros da folha virando).

## Área de onde as folhas soltam (largura x altura da copa), em pixels do cenário.
@export var area := Vector2(160, 60)
## Folhas por ciclo. 4 a 8 por árvore fica natural; mais que isso parece outono forte.
@export var folhas := 6
## Direção e força do vento (x positivo = para a direita).
@export var vento := Vector2(22, 0)
## Cor da folha desenhada (só vale sem textura).
@export var cor := Color(0.45, 0.68, 0.25)
## Quadros na horizontal da textura (só vale com textura).
@export var quadros_textura := 4
## Quanto a folha cai até sumir, em segundos.
@export var duracao := 5.0


func _ready() -> void:
	amount = folhas
	lifetime = duracao
	preprocess = duracao
	randomness = 1.0
	explosiveness = 0.0
	emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	emission_rect_extents = area / 2.0
	direction = vento.normalized() if vento.length() > 0.1 else Vector2.DOWN
	spread = 35.0
	initial_velocity_min = vento.length() * 0.5
	initial_velocity_max = vento.length() * 1.2
	gravity = Vector2(vento.x * 0.15, 18.0)
	damping_min = 2.0
	damping_max = 6.0
	angle_min = 0.0
	angle_max = 360.0
	angular_velocity_min = -120.0
	angular_velocity_max = 120.0
	scale_amount_min = 0.8
	scale_amount_max = 1.3
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.08, Color(1, 1, 1, 1))
	g.add_point(0.8, Color(1, 1, 1, 1))
	color_ramp = g
	var n := quadros_textura
	if texture == null:
		texture = _folha_desenhada()
		n = 4
	var m := CanvasItemMaterial.new()
	m.particles_animation = true
	m.particles_anim_h_frames = n
	m.particles_anim_v_frames = 1
	m.particles_anim_loop = true
	material = m
	anim_speed_min = 0.6
	anim_speed_max = 1.4
	anim_offset_min = 0.0
	anim_offset_max = 1.0


## 4 quadros de uma folha virando (larga, fina, de lado, fina).
func _folha_desenhada() -> Texture2D:
	var lado := 10
	var img := Image.create(lado * 4, lado, false, Image.FORMAT_RGBA8)
	var larguras: Array[float] = [1.0, 0.55, 0.15, 0.55]
	var escura := cor.darkened(0.35)
	for q in 4:
		var rx := 4.0 * larguras[q] + 0.5
		for y in lado:
			for x in lado:
				var dx := (x + 0.5 - lado / 2.0) / rx
				var dy := (y + 0.5 - lado / 2.0) / 2.6
				var d := dx * dx + dy * dy
				if d <= 1.0:
					img.set_pixel(q * lado + x, y, escura if d > 0.55 else cor)
	return ImageTexture.create_from_image(img)
