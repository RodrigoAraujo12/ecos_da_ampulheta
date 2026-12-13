extends Node2D
## Faz a fumaça pintada no fundo se mexer: recorta cada retângulo do próprio Fundo e
## desenha por cima com uma ondulação que sobe, sumindo nas bordas para não aparecer
## o recorte. Vai como filho do Fundo (coordenadas em pixels da imagem).

@export var retangulos: Array[Rect2] = []
## Quanto a fumaça ondula, em pixels da imagem.
@export var amplitude := 3.0
@export var velocidade := 1.6
## Pixels da textura por pixel da arte original (2 quando o fundo foi ampliado 2x).
## Os retângulos e a amplitude continuam medidos na arte original.
@export var densidade := 1.0

const SHADER := """
shader_type canvas_item;
uniform vec4 regiao;
uniform float amp_px = 3.0;
uniform float vel = 1.6;
uniform float fase = 0.0;
void fragment() {
	vec2 l = clamp((UV - regiao.xy) / regiao.zw, 0.0, 1.0);
	// some nas bordas: o recorte encaixa no fundo sem emenda
	float borda = smoothstep(0.0, 0.22, l.x) * smoothstep(1.0, 0.78, l.x)
			* smoothstep(0.0, 0.15, l.y) * smoothstep(1.0, 0.85, l.y);
	float t = TIME * vel + fase;
	// ondas que sobem (crista andando para cima) e balançam de lado
	float dx = sin(l.y * 9.0 + t * 1.3 + sin(l.x * 4.0 + t * 0.5)) * 0.7
			+ sin(l.y * 17.0 + t * 2.1) * 0.3;
	float dy = sin(l.x * 7.0 + l.y * 5.0 + t * 1.7) * 0.5;
	// mais solta no alto da coluna do que perto da chaminé
	float solta = mix(1.0, 0.35, l.y);
	vec2 d = vec2(dx, dy) * amp_px * solta * borda * TEXTURE_PIXEL_SIZE;
	COLOR = texture(TEXTURE, UV + d);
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
		var r: Rect2 = Rect2(retangulos[i].position * densidade, retangulos[i].size * densidade)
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
		m.set_shader_parameter("fase", i * 2.3)
		s.material = m
		add_child(s)
