extends Sprite2D
## Água correndo nas cachoeiras e no rio.
## A textura é um recorte do próprio cenário só com a água (o resto transparente),
## na mesma posição e escala do Fundo. O shader redesenha essa água deslocando os
## pixels com um ruído que desce, como se a água pintada estivesse rolando de verdade,
## e acende um pouco de espuma nas cristas.

## Velocidade da descida (pixels da imagem por segundo).
@export var velocidade := 70.0
## Força do brilho da espuma (0 = sem espuma).
@export_range(0.0, 1.0, 0.05) var forca := 0.45
## Quanto a água ondula, em pixels da imagem.
@export_range(0.0, 8.0, 0.5) var ondulacao := 3.0
## Pixels da textura por pixel da arte original (2 quando o cenário foi ampliado 2x).
## Velocidade e ondulação continuam medidas na arte original.
@export var densidade := 1.0

const SHADER := """
shader_type canvas_item;
uniform float velocidade = 70.0;
uniform float forca = 0.45;
uniform float ondulacao = 3.0;
uniform float densidade = 1.0;
uniform sampler2D ruido : repeat_enable, filter_linear;
// quanto o pixel parece água (azul ou espuma branca); pedra e terra ficam paradas
float agua(vec3 c) {
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	return clamp(max((c.b - c.r) * 3.0 - 0.2, (lum - 0.72) * 4.0), 0.0, 1.0);
}
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 px = UV / TEXTURE_PIXEL_SIZE / densidade;
	// ruído esticado na vertical, descendo
	vec2 p1 = vec2(px.x / 60.0, (px.y - TIME * velocidade) / 140.0);
	vec2 p2 = vec2(px.x / 35.0 + 0.37, (px.y - TIME * velocidade * 1.35) / 90.0);
	float n1 = texture(ruido, p1).r;
	float n2 = texture(ruido, p2).r;
	float w = agua(t.rgb);
	vec2 desl = vec2(n1 - 0.5, (n2 - 0.5) * 1.6) * ondulacao * densidade * w * TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, UV + desl);
	if (c.a < 0.5 || agua(c.rgb) < 0.4) { c = t; }
	// espuma: cristas claras que descem junto
	float crista = smoothstep(0.62, 0.8, n1 * 0.6 + n2 * 0.4);
	vec3 cor = c.rgb + vec3(0.85, 0.95, 1.0) * crista * forca * 0.5 * w;
	COLOR = vec4(cor, t.a);
}
"""


func _ready() -> void:
	var ruido := FastNoiseLite.new()
	ruido.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ruido.frequency = 0.04
	var tex := NoiseTexture2D.new()
	tex.width = 256
	tex.height = 256
	tex.seamless = true
	tex.noise = ruido
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("velocidade", velocidade)
	mat.set_shader_parameter("forca", forca)
	mat.set_shader_parameter("ondulacao", ondulacao)
	mat.set_shader_parameter("densidade", densidade)
	mat.set_shader_parameter("ruido", tex)
	material = mat
