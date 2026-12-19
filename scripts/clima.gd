extends Node2D
## Clima do cenário (feedback dos amigos, 14/12): sombras de nuvens passando pelo chão
## e a luz do ambiente (manhã, dia, tarde, noite, nublado).
## Vai dentro de Frente, para cobrir também os personagens (a sombra da nuvem passa por
## cima do Ren). O tamanho vem do Fundo, como na chuva.

## Segue o relógio do jogo (Jogo.hora): manhã, dia, tarde e noite mudam sozinhos, com
## transição suave. Desligado = usa sempre o `periodo` abaixo.
@export var seguir_relogio := true
## Luz do ambiente quando NÃO segue o relógio. "dia" quase não muda as cores; os outros tingem a cena.
@export_enum("dia", "manha", "tarde", "noite", "nublado") var periodo := "dia"
## Sombras de nuvens andando pelo chão.
@export var nuvens := true
## Quanto a sombra escurece (0 a 1).
@export_range(0.0, 1.0, 0.05) var forca_sombra := 0.45
## Quanto do céu tem nuvem (0 a 1).
@export_range(0.0, 1.0, 0.05) var cobertura := 0.45
## Tamanho das nuvens em pixels da cena.
@export var tamanho_nuvem := 380.0
## Para onde e quão rápido as nuvens andam (pixels da cena por segundo).
@export var vento := Vector2(30, 9)
## De onde vem o sol (0 a 1 na área do Fundo). Deixa esse lado mais quente e claro.
@export var sol := Vector2(0.1, -0.1)

## periodo -> [tinta (multiplica), cor da luz do sol (soma), força da luz, cor da sombra]
const PERIODOS := {
	"dia": [Color(1.0, 1.0, 1.0), Color(1.0, 0.92, 0.7), 0.10, Color(0.55, 0.6, 0.8)],
	"manha": [Color(1.0, 0.97, 0.92), Color(1.0, 0.85, 0.6), 0.14, Color(0.6, 0.62, 0.85)],
	"tarde": [Color(1.0, 0.88, 0.75), Color(1.0, 0.6, 0.3), 0.16, Color(0.55, 0.45, 0.7)],
	"noite": [Color(0.4, 0.47, 0.78), Color(0.5, 0.65, 1.0), 0.05, Color(0.5, 0.55, 0.8)],
	"nublado": [Color(0.86, 0.88, 0.92), Color(0.9, 0.92, 1.0), 0.04, Color(0.6, 0.65, 0.75)],
}

## Relógio: [hora, período]. Entre duas marcas a luz passa de um período para o outro aos poucos.
const MARCAS := [[0.0, "noite"], [5.0, "noite"], [6.5, "manha"], [8.5, "dia"], [15.5, "dia"],
		[17.5, "tarde"], [19.0, "tarde"], [20.5, "noite"], [24.0, "noite"]]

const SHADER_SOMBRA := """
shader_type canvas_item;
render_mode blend_mul;
uniform vec2 area = vec2(1280.0, 720.0);
uniform vec4 tinta : source_color = vec4(1.0);
uniform vec4 cor_sombra : source_color = vec4(0.55, 0.6, 0.8, 1.0);
uniform float forca = 0.28;
uniform float cobertura = 0.45;
uniform float escala = 420.0;
uniform vec2 deslocamento = vec2(0.0);
uniform bool com_nuvens = true;

// ruído de gradiente (sem a cara de grade quadrada do ruído de valor)
vec2 grad(vec2 p) {
	float a = fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453) * 6.2831853;
	return vec2(cos(a), sin(a));
}
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * f * (f * (f * 6.0 - 15.0) + 10.0);
	float a = dot(grad(i), f);
	float b = dot(grad(i + vec2(1.0, 0.0)), f - vec2(1.0, 0.0));
	float c = dot(grad(i + vec2(0.0, 1.0)), f - vec2(0.0, 1.0));
	float d = dot(grad(i + vec2(1.0, 1.0)), f - vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y) * 0.5 + 0.5;
}
float fbm(vec2 p) {
	// cada camada girada, para as bordas não alinharem em quadrado
	mat2 giro = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8));
	float v = 0.0;
	float a = 0.55;
	for (int i = 0; i < 5; i++) {
		v += ruido(p) * a;
		p = giro * p * 2.02 + vec2(3.1, 1.7);
		a *= 0.48;
	}
	return v;
}

void fragment() {
	vec3 c = tinta.rgb;
	if (com_nuvens) {
		vec2 p = (UV * area - deslocamento) / escala;
		// distorce o próprio ruído: contorno de nuvem, fofo e irregular
		vec2 q = vec2(fbm(p + vec2(0.0, 0.0)), fbm(p + vec2(5.2, 1.3)));
		float n = fbm(p + q * 1.6);
		// nuvens separadas, com borda macia mas definida
		float limiar = 0.66 - cobertura * 0.3;
		float s = smoothstep(limiar, limiar + 0.07, n) * forca;
		c *= mix(vec3(1.0), cor_sombra.rgb * 0.8, s);
	}
	COLOR = vec4(c, 1.0);
}
"""

const SHADER_LUZ := """
shader_type canvas_item;
render_mode blend_add;
uniform vec4 cor_luz : source_color = vec4(1.0, 0.9, 0.7, 1.0);
uniform float forca = 0.1;
uniform vec2 sol = vec2(0.1, -0.1);
uniform vec2 proporcao = vec2(1.0, 0.56);
void fragment() {
	float d = length((UV - sol) * proporcao);
	float l = (1.0 - smoothstep(0.0, 0.95, d)) * forca;
	COLOR = vec4(cor_luz.rgb * l, 1.0);
}
"""

var _sombra: ColorRect
var _mat_sombra: ShaderMaterial
var _mat_luz: ShaderMaterial
var _deslocamento := Vector2.ZERO


func _ready() -> void:
	var fundo := get_node_or_null("../../Fundo") as Sprite2D
	var tam := Vector2(1280, 720)
	var origem := Vector2.ZERO
	if fundo and fundo.texture:
		tam = fundo.texture.get_size() * fundo.scale
		origem = fundo.position
	_deslocamento = Vector2(randf() * 2000.0, randf() * 2000.0)

	_sombra = _retangulo(origem, tam)
	_mat_sombra = _material(SHADER_SOMBRA)
	_mat_sombra.set_shader_parameter("area", tam)
	_mat_sombra.set_shader_parameter("cobertura", cobertura)
	_mat_sombra.set_shader_parameter("escala", tamanho_nuvem)
	_mat_sombra.set_shader_parameter("com_nuvens", nuvens)
	_sombra.material = _mat_sombra

	var luz := _retangulo(origem, tam)
	_mat_luz = _material(SHADER_LUZ)
	_mat_luz.set_shader_parameter("sol", sol)
	_mat_luz.set_shader_parameter("proporcao", Vector2(1.0, tam.y / maxf(tam.x, 1.0)))
	luz.material = _mat_luz
	_aplicar_luz()


func _process(delta: float) -> void:
	if nuvens:
		_deslocamento += vento * delta
		_mat_sombra.set_shader_parameter("deslocamento", _deslocamento)
	if seguir_relogio:
		_aplicar_luz()


## Cores do período atual (do relógio, misturando dois períodos, ou o fixo).
func _aplicar_luz() -> void:
	var p: Array = PERIODOS.get(periodo, PERIODOS["dia"])
	if seguir_relogio:
		p = _periodo_da_hora(Jogo.hora)
	_mat_sombra.set_shader_parameter("tinta", p[0])
	_mat_sombra.set_shader_parameter("cor_sombra", p[3])
	# de noite a sombra de nuvem quase some (não tem sol para fazer sombra)
	var noite := _quanto_noite(p[0])
	_mat_sombra.set_shader_parameter("forca", forca_sombra * (1.0 - noite * 0.8))
	_mat_luz.set_shader_parameter("cor_luz", p[1])
	_mat_luz.set_shader_parameter("forca", p[2])


func _quanto_noite(tinta: Color) -> float:
	var dia: Color = PERIODOS["dia"][0]
	var noite: Color = PERIODOS["noite"][0]
	return clampf((dia.r - tinta.r) / maxf(dia.r - noite.r, 0.01), 0.0, 1.0)


static func _periodo_da_hora(h: float) -> Array:
	for i in MARCAS.size() - 1:
		var a: Array = MARCAS[i]
		var b: Array = MARCAS[i + 1]
		if h >= a[0] and h <= b[0]:
			var t: float = 0.0 if b[0] == a[0] else (h - float(a[0])) / (float(b[0]) - float(a[0]))
			t = t * t * (3.0 - 2.0 * t)
			var pa: Array = PERIODOS[a[1]]
			var pb: Array = PERIODOS[b[1]]
			return [(pa[0] as Color).lerp(pb[0], t), (pa[1] as Color).lerp(pb[1], t),
					lerpf(pa[2], pb[2], t), (pa[3] as Color).lerp(pb[3], t)]
	return PERIODOS["dia"]


func _retangulo(origem: Vector2, tam: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.position = origem
	r.size = tam
	add_child(r)
	return r


func _material(codigo: String) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = codigo
	var m := ShaderMaterial.new()
	m.shader = sh
	return m
