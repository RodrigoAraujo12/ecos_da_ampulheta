extends Node2D
## Estandartes pintados no fundo balançando com o vento.
## Recorta cada retângulo do próprio Fundo e desenha por cima só o pano, balançando
## preso no topo; o mastro e o chão em volta ficam parados. Vai como filho do Fundo (coordenadas da imagem).

## Retângulos em pixels da imagem do Fundo (x, y, largura, altura), do topo preso à ponta solta.
@export var retangulos: Array[Rect2] = []
## Quanto a ponta balança, em pixels da imagem.
@export var amplitude := 1.6
@export var velocidade := 2.2
## Pixels da textura por pixel da arte original (2 quando o fundo foi ampliado 2x).
## Os retângulos e a amplitude continuam medidos na arte original.
@export var densidade := 1.0

const SHADER := """
shader_type canvas_item;
uniform vec4 regiao;      // região no atlas (UV)
uniform float amp_px = 1.6;
uniform float vel = 2.2;
uniform float fase = 0.0;
uniform sampler2D mascara : filter_nearest; // 1 = pano do estandarte
float pano(vec2 l) {
	if (l.x < 0.0 || l.y < 0.0 || l.x > 1.0 || l.y > 1.0) return 0.0;
	return texture(mascara, l).r;
}
void fragment() {
	vec2 l = (UV - regiao.xy) / regiao.zw;
	float v = clamp(l.y, 0.0, 1.0);
	float t = TIME * vel + fase;
	// balanço quase rígido preso no topo + uma ondinha leve
	float dx = amp_px * (pow(v, 1.5) * sin(t) + 0.25 * v * sin(t * 2.3 - v * 7.0));
	vec2 uvs = vec2(UV.x - dx * TEXTURE_PIXEL_SIZE.x, UV.y);
	vec2 ls = (uvs - regiao.xy) / regiao.zw;
	if (pano(ls) > 0.5) {
		COLOR = texture(TEXTURE, uvs);
	} else if (pano(l) > 0.5) {
		COLOR = texture(TEXTURE, UV);
	} else {
		COLOR = vec4(0.0); // fundo parado aparece por baixo
	}
}
"""


func _ready() -> void:
	var fundo := get_parent() as Sprite2D
	if fundo == null or fundo.texture == null:
		return
	var tam := fundo.texture.get_size()
	var img := fundo.texture.get_image()
	if img != null and img.is_compressed():
		img.decompress()
	var sh := Shader.new()
	sh.code = SHADER
	for i in retangulos.size():
		var r: Rect2 = Rect2(retangulos[i].position * densidade, retangulos[i].size * densidade).grow_individual(3 * densidade, 0, 3 * densidade, 0)
		r = r.intersection(Rect2(Vector2.ZERO, tam))
		var s := Sprite2D.new()
		s.texture = fundo.texture
		s.region_enabled = true
		s.region_rect = r
		s.centered = false
		s.position = r.position
		s.texture_filter = fundo.texture_filter
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("regiao", Vector4(r.position.x / tam.x, r.position.y / tam.y, r.size.x / tam.x, r.size.y / tam.y))
		m.set_shader_parameter("amp_px", amplitude * densidade)
		m.set_shader_parameter("vel", velocidade)
		m.set_shader_parameter("fase", i * 1.9)
		m.set_shader_parameter("mascara", _mascara(img, r))
		s.material = m
		add_child(s)


## Marca os pixels do pano (vermelho ou azul saturado, com o brasão de dentro e o
## contorno escuro) para só ele balançar; mastro e chão ficam parados.
func _mascara(img: Image, r: Rect2) -> ImageTexture:
	var w := int(r.size.x)
	var h := int(r.size.y)
	var x0 := int(r.position.x)
	var y0 := int(r.position.y)
	var base := Image.create(w, h, false, Image.FORMAT_L8)
	if img == null:
		base.fill(Color.WHITE)
		return ImageTexture.create_from_image(base)
	var pano := PackedByteArray()
	pano.resize(w * h)
	# tipo de cada pixel: 1 = vermelho saturado, 2 = azul saturado
	var tipo := PackedByteArray()
	tipo.resize(w * h)
	var n_verm := 0
	var n_azul := 0
	for y in h:
		for x in w:
			var c := img.get_pixel(x0 + x, y0 + y)
			if (c.h < 0.035 or c.h > 0.93) and c.s > 0.45 and c.v > 0.25:
				tipo[y * w + x] = 1
				n_verm += 1
			elif c.h > 0.53 and c.h < 0.72 and c.s > 0.35 and c.v > 0.2:
				tipo[y * w + x] = 2
				n_azul += 1
	var cor := 1 if n_verm >= n_azul else 2  # o pano é da cor que domina o retângulo
	for y in h:
		var esq := -1
		var dir := -1
		var n := 0
		for x in w:
			if tipo[y * w + x] == cor:
				if esq < 0:
					esq = x
				dir = x
				n += 1
		# linha com pouco pano no meio (ruído do fundo) não conta
		if esq >= 0 and dir - esq >= 2 and n >= (dir - esq + 1) * 0.3:
			for x in range(maxi(esq - 1, 0), mini(dir + 2, w)):
				pano[y * w + x] = 1
	# fecha falhas finas na vertical (linhas em que o brasão atravessa o pano)
	var fechado := pano.duplicate()
	for y in h:
		for x in w:
			if pano[y * w + x] == 1:
				continue
			var cima := false
			var baixo := false
			for d in range(1, 5):
				if y - d >= 0 and pano[(y - d) * w + x] == 1:
					cima = true
				if y + d < h and pano[(y + d) * w + x] == 1:
					baixo = true
			if cima and baixo:
				fechado[y * w + x] = 1
	pano = fechado
	for y in h:
		for x in w:
			if pano[y * w + x] == 1:
				base.set_pixel(x, y, Color.WHITE)
	return ImageTexture.create_from_image(base)
