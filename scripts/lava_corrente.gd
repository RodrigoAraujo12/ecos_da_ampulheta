extends Sprite2D
## Lava correndo no rio e descendo na cachoeira.
## A textura é um recorte do próprio cenário só com a lava (o resto transparente),
## na mesma posição e escala do Fundo. O shader desloca os pixels com um ruído que
## desce, acende veios claros que correm junto e escurece placas de crosta.
##
## Com `so_noite` ligado, o mesmo recorte vira um brilho somado que só aparece quando
## o relógio escurece a cena: assim a lava continua acesa de noite. Esse nó vai em
## Frente, DEPOIS do Clima.

## Velocidade do rio (pixels da imagem por segundo).
@export var velocidade := 12.0
## Velocidade da cachoeira.
@export var velocidade_cascata := 55.0
## Retângulo da cachoeira, em pixels da imagem original (fora dele é rio).
@export var cascata := Rect2()
## Quanto a lava ondula, em pixels da imagem.
@export_range(0.0, 8.0, 0.5) var ondulacao := 2.0
## Força dos veios claros (0 = sem).
@export_range(0.0, 1.0, 0.05) var brilho := 0.4
## Pixels da textura por pixel da arte original (2 quando o cenário foi ampliado 2x).
@export var densidade := 1.0
## Direção do rio acima e abaixo de `corte_y` (pixels da imagem). Ex.: rio que corre para a
## esquerda no alto e desce embaixo. A cachoeira sempre desce.
@export var direcao_alto := Vector2(0, 1)
@export var direcao_baixo := Vector2(0, 1)
@export var corte_y := 0.0
## Liga o modo "brilho de noite" (somado, só aparece no escuro).
@export var so_noite := false
## Força do brilho de noite.
@export_range(0.0, 1.5, 0.05) var forca_noite := 0.85

const SHADER := """
shader_type canvas_item;
%s
uniform float velocidade = 12.0;
uniform float velocidade_cascata = 55.0;
uniform vec4 cascata = vec4(0.0);
uniform float ondulacao = 2.0;
uniform float brilho = 0.4;
uniform float densidade = 1.0;
uniform vec2 direcao_alto = vec2(0.0, 1.0);
uniform vec2 direcao_baixo = vec2(0.0, 1.0);
uniform float corte_y = 0.0;
uniform sampler2D ruido : repeat_enable, filter_linear;
void fragment() {
	vec2 px = UV / TEXTURE_PIXEL_SIZE / densidade;
	float na_cascata = step(cascata.x, px.x) * step(px.x, cascata.x + cascata.z)
			* step(cascata.y, px.y) * step(px.y, cascata.y + cascata.w);
	float v = mix(velocidade, velocidade_cascata, na_cascata);
	// ruído esticado na direção da descida (bem mais na cachoeira)
	vec2 esc = mix(vec2(70.0, 70.0), vec2(22.0, 130.0), na_cascata);
	// eixo da correnteza: no rio segue a direção da região, na cachoeira desce
	vec2 dir = normalize(mix(direcao_alto, direcao_baixo, smoothstep(corte_y - 40.0, corte_y + 40.0, px.y)));
	dir = normalize(mix(dir, vec2(0.0, 1.0), na_cascata));
	vec2 lado = vec2(-dir.y, dir.x);
	float ao_longo = dot(px, dir);
	float de_lado = dot(px, lado);
	vec2 p1 = vec2(de_lado / esc.x, (ao_longo - TIME * v) / esc.y);
	vec2 p2 = vec2(de_lado / (esc.x * 0.55) + 0.37, (ao_longo - TIME * v * 1.4) / (esc.y * 0.55));
	float n1 = texture(ruido, p1).r;
	float n2 = texture(ruido, p2).r;
	vec4 t = texture(TEXTURE, UV);
	vec2 d = (lado * (n1 - 0.5) + dir * (n2 - 0.5) * 1.5) * ondulacao * densidade * TEXTURE_PIXEL_SIZE;
	vec4 c = texture(TEXTURE, UV + d);
	if (c.a < 0.5) { c = t; }
	// veios claros correndo e placas de crosta escura (só no rio)
	float veio = smoothstep(0.6, 0.8, n1 * 0.6 + n2 * 0.4);
	float crosta = smoothstep(0.3, 0.12, n2) * (1.0 - na_cascata);
	float pulso = 0.5 + 0.5 * sin(TIME * 1.6 + px.y * 0.03 + px.x * 0.01);
	vec3 cor = c.rgb + vec3(1.0, 0.78, 0.35) * veio * brilho + vec3(0.2, 0.06, 0.0) * pulso * 0.25;
	cor *= mix(1.0, 0.72, crosta);
	COLOR = vec4(cor, t.a);
}
"""

var _mat: ShaderMaterial
var _clima: Script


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
	sh.code = SHADER % ("render_mode blend_add;" if so_noite else "")
	_mat = ShaderMaterial.new()
	_mat.shader = sh
	_mat.set_shader_parameter("velocidade", velocidade)
	_mat.set_shader_parameter("velocidade_cascata", velocidade_cascata)
	_mat.set_shader_parameter("cascata", Vector4(cascata.position.x, cascata.position.y, cascata.size.x, cascata.size.y))
	_mat.set_shader_parameter("ondulacao", ondulacao)
	_mat.set_shader_parameter("brilho", brilho)
	_mat.set_shader_parameter("densidade", densidade)
	_mat.set_shader_parameter("direcao_alto", direcao_alto)
	_mat.set_shader_parameter("direcao_baixo", direcao_baixo)
	_mat.set_shader_parameter("corte_y", corte_y)
	_mat.set_shader_parameter("ruido", tex)
	material = _mat
	if so_noite:
		_clima = load("res://scripts/clima.gd")
		_atualizar_noite()


func _process(_delta: float) -> void:
	if so_noite:
		_atualizar_noite()


## Quanto a cena está escura agora (0 de dia, 1 de noite), pelo mesmo relógio do Clima.
func _atualizar_noite() -> void:
	var tinta: Color = _clima._periodo_da_hora(Jogo.hora)[0]
	var noite := clampf((1.0 - tinta.r) / 0.8, 0.0, 1.0)
	modulate.a = noite * forca_noite
