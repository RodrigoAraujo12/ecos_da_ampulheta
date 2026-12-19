extends Sprite2D
## Folhagem mexendo com o vento sem precisar recortar nada (feedback dos amigos, 14/12).
## Vai como filho do Fundo. Redesenha o próprio Fundo por cima, empurrando de leve só os
## pixels verdes (copas, arbustos, grama) com ondas e rajadas. Como o Fundo original
## continua embaixo, nunca abre buraco; as folhas só "respiram" de um lado para o outro.
## Quem já tem recorte com balanço (quadros_vento, balanco_vento) continua por cima.

## Quanto as folhas mexem, em pixels da arte.
@export var amplitude := 2.0
@export var velocidade := 1.4
## Quão verde o pixel precisa ser para mexer (0.03 = qualquer verde; 0.1 = só verde forte).
@export_range(0.0, 0.3, 0.01) var verde_minimo := 0.05
## Rajadas: de tempos em tempos o vento fica mais forte e passa pela cena.
@export_range(0.0, 1.0, 0.05) var rajadas := 0.5
## Só nesta faixa do Fundo (0 a 1). Ex.: (0, 0, 1, 0.6) = só a parte de cima.
@export var faixa := Rect2(0, 0, 1, 1)

const SHADER := """
shader_type canvas_item;
uniform float amp = 2.0;
uniform float vel = 1.4;
uniform float verde_min = 0.05;
uniform float rajadas = 0.5;
uniform vec4 faixa = vec4(0.0, 0.0, 1.0, 1.0);

float verde(vec3 c) {
	// só verde (copas, arbustos, grama); madeira, pedra e água ficam paradas
	float g = c.g - max(c.r, c.b);
	return smoothstep(verde_min, verde_min + 0.08, g);
}

void fragment() {
	vec2 tam = 1.0 / TEXTURE_PIXEL_SIZE;
	vec2 px = UV * tam;
	float dentro = step(faixa.x, UV.x) * step(UV.x, faixa.x + faixa.z)
			* step(faixa.y, UV.y) * step(UV.y, faixa.y + faixa.w);
	float t = TIME * vel;
	// rajada: uma faixa de vento mais forte que atravessa a cena da esquerda para a direita
	float r = 1.0 + rajadas * 1.5 * smoothstep(0.75, 1.0, sin(px.x * 0.004 - t * 0.6) * 0.5 + 0.5);
	float onda = sin(px.y * 0.09 + px.x * 0.02 + t * 1.9) * 0.6
			+ sin(px.x * 0.05 - t * 1.3 + px.y * 0.03) * 0.4;
	vec2 d = vec2(onda, onda * 0.25) * amp * r;
	vec4 orig = texture(TEXTURE, UV);
	vec4 mov = texture(TEXTURE, UV + d * TEXTURE_PIXEL_SIZE);
	float m = verde(mov.rgb) * verde(orig.rgb) * dentro;
	COLOR = vec4(mov.rgb, m * mov.a);
}
"""


func _ready() -> void:
	var fundo := get_parent() as Sprite2D
	if fundo == null or fundo.texture == null:
		return
	texture = fundo.texture
	centered = fundo.centered
	offset = fundo.offset
	texture_filter = fundo.texture_filter
	var sh := Shader.new()
	sh.code = SHADER
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("amp", amplitude)
	m.set_shader_parameter("vel", velocidade)
	m.set_shader_parameter("verde_min", verde_minimo)
	m.set_shader_parameter("rajadas", rajadas)
	m.set_shader_parameter("faixa", Vector4(faixa.position.x, faixa.position.y, faixa.size.x, faixa.size.y))
	material = m
	# fica logo acima do Fundo, embaixo dos outros filhos dele (fumaça, água)
	get_parent().move_child.call_deferred(self, 0)
