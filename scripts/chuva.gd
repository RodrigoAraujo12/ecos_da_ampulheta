extends Node2D
## Chuva cobrindo o cenário inteiro (efeito "rain" do PVFX, que emenda nas bordas).
## Vai dentro de Frente, para cair por cima dos personagens. O tamanho vem do Fundo.

@export var tamanho := 2.0
@export var cor := Color(0.8, 0.88, 1.0, 0.8)
## Inclinação da chuva (pixels de lado por pixel de queda).
@export var vento := 0.12

const SHADER := """
shader_type canvas_item;
uniform sampler2D folha : filter_nearest, repeat_disable;
uniform vec2 area = vec2(1280.0, 720.0);
uniform float lado = 256.0;
uniform float quadro = 0.0;
uniform float vento = 0.12;
void fragment() {
	vec2 px = UV * area;
	px.x += px.y * vento;
	vec2 dentro = fract(px / lado);
	float col = mod(quadro, 8.0);
	float lin = floor(quadro / 8.0);
	vec2 uv = (vec2(col, lin) + dentro) / vec2(8.0, 3.0);
	vec4 c = texture(folha, uv);
	COLOR = c * COLOR;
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
	_mat.set_shader_parameter("lado", 128.0 * tamanho)
	_mat.set_shader_parameter("vento", 0.0)
	_rect.material = _mat
	add_child(_rect)


func _process(delta: float) -> void:
	_tempo += delta
	_mat.set_shader_parameter("quadro", float(int(_tempo * 1000.0 / 60.0) % 24))
