extends Node2D
## Estandartes pintados no fundo balançando com o vento.
## Recorta cada retângulo do próprio Fundo e desenha por cima com uma ondulação que cresce
## de cima (preso no mastro) para baixo. Vai como filho do Fundo (coordenadas da imagem).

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
void fragment() {
	float v = clamp((UV.y - regiao.y) / regiao.w, 0.0, 1.0);
	float onda = sin(TIME * vel + fase - v * 4.0) + 0.35 * sin(TIME * vel * 2.3 + fase * 1.7 - v * 9.0);
	float dx = onda * amp_px * v * v * TEXTURE_PIXEL_SIZE.x;
	COLOR = texture(TEXTURE, vec2(UV.x - dx, UV.y));
}
"""


func _ready() -> void:
	var fundo := get_parent() as Sprite2D
	if fundo == null or fundo.texture == null:
		return
	var tam := fundo.texture.get_size()
	var sh := Shader.new()
	sh.code = SHADER
	for i in retangulos.size():
		var r: Rect2 = Rect2(retangulos[i].position * densidade, retangulos[i].size * densidade).grow_individual(3 * densidade, 0, 3 * densidade, 0)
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
		s.material = m
		add_child(s)
