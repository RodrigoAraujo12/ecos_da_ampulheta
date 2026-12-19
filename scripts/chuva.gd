extends Node2D
## Chuva cobrindo o cenário inteiro (efeito "rain" do PVFX, que emenda nas bordas).
## Vai dentro de Frente, para cair por cima dos personagens. O tamanho vem do Fundo.

## Comprimento das gotas (1 = pixel da folha vira 1 pixel da tela). Só estica na vertical:
## a gota fica longa e fina, não grossa (feedback dos amigos, 14/12).
@export var tamanho := 1.6
## Espessura das gotas. 1 = fina (1 pixel).
@export var largura := 0.5
## Quanto da tela tem chuva ao mesmo tempo (0 a 1). A chuva vem em faixas que andam com o vento.
@export_range(0.0, 1.0, 0.05) var densidade := 0.45
@export var cor := Color(0.8, 0.88, 1.0, 0.5)
## Inclinação da chuva (pixels de lado por pixel de queda).
@export var vento := 0.12

const SHADER := """
shader_type canvas_item;
uniform sampler2D folha : filter_linear, repeat_disable;
uniform vec2 area = vec2(1280.0, 720.0);
uniform vec2 lado = vec2(128.0, 256.0);
uniform float quadro = 0.0;
uniform float vento = 0.12;
uniform float densidade = 0.45;

float aleatorio(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(aleatorio(i), aleatorio(i + vec2(1.0, 0.0)), f.x),
			mix(aleatorio(i + vec2(0.0, 1.0)), aleatorio(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 px = UV * area;
	px.x += px.y * vento;
	vec2 celula = floor(px / lado);
	vec2 dentro = fract(px / lado);
	// cada quadrado começa num quadro diferente: a repetição some
	float q = mod(quadro + floor(aleatorio(celula) * 24.0), 24.0);
	float col = mod(q, 8.0);
	float lin = floor(q / 8.0);
	vec2 uv = (vec2(col, lin) + dentro) / vec2(8.0, 3.0);
	vec4 c = texture(folha, uv);
	// faixas de chuva que passam com o vento (o resto da tela fica sem chuva)
	float n = ruido(px / 260.0 + vec2(-TIME * 0.12, -TIME * 0.05)) * 0.7
			+ ruido(px / 90.0 + vec2(TIME * 0.2, 0.0)) * 0.3;
	float mascara = smoothstep(1.0 - densidade - 0.12, 1.0 - densidade + 0.12, n);
	COLOR = c * COLOR;
	COLOR.a *= mascara;
}
"""

var _rect: ColorRect
var _mat: ShaderMaterial
var _tempo := 0.0


func _ready() -> void:
	var fundo := get_node_or_null("../../Fundo") as Sprite2D
	var tam := Vector2(1280, 720)
	var origem := Vector2.ZERO
	if fundo and fundo.texture:
		tam = fundo.texture.get_size() * fundo.scale
		origem = fundo.position
	_rect = ColorRect.new()
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.position = origem - Vector2(tam.y * vento, 0)
	_rect.size = tam + Vector2(tam.y * vento, 0)
	_rect.color = cor
	var sh := Shader.new()
	sh.code = SHADER
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("folha", load(Pvfx.PASTA + "rain.png"))
	_mat.set_shader_parameter("area", _rect.size)
	_mat.set_shader_parameter("lado", Vector2(128.0 * largura, 128.0 * tamanho))
	_mat.set_shader_parameter("densidade", densidade)
	_mat.set_shader_parameter("vento", 0.0)
	_rect.material = _mat
	add_child(_rect)


func _process(delta: float) -> void:
	_tempo += delta
	_mat.set_shader_parameter("quadro", float(int(_tempo * 1000.0 / 60.0) % 24))
