extends Sprite2D
## Água correndo: brilhos que descem pelas cachoeiras.
## A textura é um recorte do próprio cenário só com a água (o resto transparente),
## na mesma posição e escala do Fundo. O shader soma listras claras que descem.

## Velocidade da descida (pixels da imagem por segundo).
@export var velocidade := 70.0
## Força do brilho (0 = some, 1 = bem forte).
@export_range(0.0, 1.0, 0.05) var forca := 0.45

const SHADER := """
shader_type canvas_item;
render_mode blend_add;
uniform float velocidade = 70.0;
uniform float forca = 0.45;
float rnd(float n) { return fract(sin(n * 12.9898) * 43758.5453); }
void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 px = UV / TEXTURE_PIXEL_SIZE;
	float coluna = floor(px.x / 3.0);
	float fase = rnd(coluna) * 30.0;
	float vel = velocidade * (0.8 + rnd(coluna + 7.0) * 0.5);
	float onda = sin((px.y - TIME * vel) * 0.18 + fase);
	float faisca = step(0.985, rnd(floor(px.x) * 3.1 + floor(px.y - TIME * vel)));
	float brilho = (smoothstep(0.6, 1.0, onda) + faisca * 0.6) * forca;
	COLOR = vec4(mix(vec3(1.0), t.rgb, 0.4) * brilho, t.a);
}
"""


func _ready() -> void:
	var sh := Shader.new()
	sh.code = SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("velocidade", velocidade)
	mat.set_shader_parameter("forca", forca)
	material = mat
