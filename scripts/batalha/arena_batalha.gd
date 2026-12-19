class_name ArenaBatalha
extends Node2D
## Arena da batalha, no estilo Pokémon (pedido dos amigos, 14/12): um fundo limpo com
## horizonte e chão, e uma plataforma embaixo de cada lado (inimigos à esquerda, heróis
## à direita). Chefe ganha arena própria: círculo mágico girando embaixo dele, cor e
## partículas do chefe.
##
## De onde vem o fundo, nesta ordem:
##   1. res://assets/arenas/chefe_<id>.png  (só em luta de chefe)
##   2. res://assets/arenas/<tema>.png      (arte pintada da região)
##   3. a foto do cenário, transformada num fundo com horizonte e chão (sempre funciona)
## Para trocar a arte de uma região basta salvar o PNG (1280x720) com o nome do tema.
## Com arte pintada as plataformas não são desenhadas (pedido do Rodrigo, 18/12); o círculo do chefe fica.
##
## O tema vem do cenário (`arena` no Inspector do cenario.gd); vazio = TEMA_DA_CENA.

const PASTA := "res://assets/arenas/"

## Cores de cada tema: céu (tinge o fundo), neblina do horizonte, chão longe/perto,
## plataforma (topo, borda clara, lado), partícula e quantas.
const TEMAS := {
	"campo": {
		"ceu": Color(0.95, 1.0, 0.95), "neblina": Color(0.85, 0.95, 1.0, 0.55),
		"chao_longe": Color("6f9a4a"), "chao_perto": Color("4f7a34"),
		"topo": Color("79b04a"), "borda": Color("a8d46a"), "lado": Color("7a5a36"),
		"particula": "folhas", "cor_particula": Color("8cc04e"),
	},
	"floresta": {
		"ceu": Color(0.75, 0.9, 0.8), "neblina": Color(0.6, 0.8, 0.65, 0.45),
		"chao_longe": Color("3f6a3a"), "chao_perto": Color("2c4d2a"),
		"topo": Color("4f8a3c"), "borda": Color("86c25a"), "lado": Color("5a4028"),
		"particula": "vagalumes", "cor_particula": Color(0.85, 1.0, 0.5),
	},
	"vila": {
		"ceu": Color(1.0, 0.97, 0.92), "neblina": Color(1.0, 0.92, 0.8, 0.4),
		"chao_longe": Color("a08a6c"), "chao_perto": Color("7c6650"),
		"topo": Color("b59f80"), "borda": Color("dcc8a4"), "lado": Color("5e4a3a"),
		"particula": "poeira", "cor_particula": Color(1.0, 0.95, 0.8),
	},
	"interior": {
		"ceu": Color(0.7, 0.68, 0.8), "neblina": Color(0.5, 0.45, 0.6, 0.45),
		"chao_longe": Color("4a4452"), "chao_perto": Color("332e3a"),
		"topo": Color("6a6272"), "borda": Color("9a90a4"), "lado": Color("2a2430"),
		"particula": "poeira", "cor_particula": Color(1.0, 0.9, 0.7),
	},
	"lava": {
		"ceu": Color(1.0, 0.7, 0.55), "neblina": Color(1.0, 0.45, 0.2, 0.45),
		"chao_longe": Color("4a2a22"), "chao_perto": Color("2e1a16"),
		"topo": Color("5a3a30"), "borda": Color("ff8a3a"), "lado": Color("24140f"),
		"particula": "brasas", "cor_particula": Color(1.0, 0.6, 0.25),
	},
	"futuro": {
		"ceu": Color(0.7, 0.82, 1.0), "neblina": Color(0.55, 0.75, 1.0, 0.5),
		"chao_longe": Color("3c4a5c"), "chao_perto": Color("27313f"),
		"topo": Color("4d5d72"), "borda": Color("7fe0ff"), "lado": Color("1c2430"),
		"particula": "motas", "cor_particula": Color(0.6, 0.85, 1.0),
	},
}

## Cenário -> tema (pelo nome do arquivo .tscn, sem a pasta).
const TEMA_DA_CENA := {
	"vale_cachoeiras": "campo", "campos_moinho": "campo", "ruinas_oeste": "campo",
	"passagem_farol": "campo", "planalto_real": "campo", "coroas_planalto": "campo",
	"coroas_ponte": "campo", "vila_arvores": "floresta", "coroas_floresta": "floresta",
	"coroas_ninho_mae": "floresta", "praca_mare_alta": "vila", "coroas_mare_alta": "vila",
	"farol_topo": "vila", "cais_entre_horas": "vila", "caverna_lava": "lava",
	"serra_rachada": "lava", "futuro_mare_alta": "futuro", "futuro_porto": "futuro",
	"futuro_deposito": "futuro", "futuro_domo": "futuro", "futuro_torre": "futuro",
}

## Chefe -> cor e desenho do círculo embaixo dele.
##   relogio: mostrador com 12 marcas e ponteiros | runas: anéis com runas
##   scifi: hexágono e arcos em segmentos        | natureza: anel de folhas
const CHEFES := {
	"sentinela": {"cor": Color(1.0, 0.8, 0.35), "estilo": "relogio", "particula": "brasas"},
	"pendulo": {"cor": Color(0.75, 0.45, 1.0), "estilo": "runas", "particula": "motas"},
	"abade": {"cor": Color(0.85, 0.3, 0.45), "estilo": "runas", "particula": "brasas"},
	"abade_olho": {"cor": Color(0.7, 0.35, 1.0), "estilo": "runas", "particula": "motas"},
	"guardiao_domo": {"cor": Color(0.4, 0.9, 1.0), "estilo": "scifi", "particula": "motas"},
	"rainha_hoela": {"cor": Color(0.55, 1.0, 0.5), "estilo": "natureza", "particula": "folhas"},
}
const CHEFE_PADRAO := {"cor": Color(1.0, 0.4, 0.35), "estilo": "runas", "particula": "brasas"}

## Plataformas: centro e raio (no espaço da tela 1280x720) e altura do lado.
const PLAT_INIMIGOS := [Vector2(330, 425), Vector2(250, 112)]
const PLAT_HEROIS := [Vector2(1118, 445), Vector2(228, 118)]
const ALTURA_LADO := 16.0
const HORIZONTE := 0.40

const SHADER_FOTO := """
shader_type canvas_item;
uniform float horizonte = 0.40;
uniform vec4 ceu : source_color = vec4(1.0);
uniform vec4 neblina : source_color = vec4(0.8, 0.9, 1.0, 0.5);
uniform vec4 chao_longe : source_color = vec4(0.4, 0.6, 0.3, 1.0);
uniform vec4 chao_perto : source_color = vec4(0.3, 0.5, 0.2, 1.0);
uniform vec4 tinta_chefe : source_color = vec4(0.0);

vec3 borrado(sampler2D t, vec2 uv, float r, vec2 px) {
	vec3 s = vec3(0.0);
	s += texture(t, uv).rgb * 0.2;
	s += texture(t, uv + vec2(r, 0.0) * px).rgb * 0.1;
	s += texture(t, uv - vec2(r, 0.0) * px).rgb * 0.1;
	s += texture(t, uv + vec2(0.0, r) * px).rgb * 0.1;
	s += texture(t, uv - vec2(0.0, r) * px).rgb * 0.1;
	s += texture(t, uv + vec2(r, r) * px * 0.7).rgb * 0.1;
	s += texture(t, uv - vec2(r, r) * px * 0.7).rgb * 0.1;
	s += texture(t, uv + vec2(r, -r) * px * 0.7).rgb * 0.1;
	s += texture(t, uv - vec2(r, -r) * px * 0.7).rgb * 0.1;
	return s;
}

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	// paisagem ao fundo: a parte de cima do cenário, um pouco desfocada
	vec2 uc = vec2(0.5 + (UV.x - 0.5) * 0.85, 0.04 + min(UV.y, horizonte + 0.03) / horizonte * 0.5);
	vec3 ceu_c = borrado(TEXTURE, uc, 2.5, px) * ceu.rgb;
	ceu_c = mix(ceu_c, neblina.rgb, 0.12);
	// chão em perspectiva: a cor do tema, ladrilhos suaves e um pouco da textura do cenário
	float t = clamp((UV.y - horizonte) / (1.0 - horizonte), 0.0, 1.0);
	float z = 1.0 / (t * 2.6 + 0.35);
	vec2 u = vec2(0.5 + (UV.x - 0.5) * z * 0.28, fract(0.55 + z * 0.1));
	vec3 foto = borrado(TEXTURE, u, 3.0, px);
	vec3 base = mix(chao_longe.rgb, chao_perto.rgb, smoothstep(0.0, 1.0, t));
	vec2 g = vec2((UV.x - 0.5) * z * 7.0 + 0.5, z * 2.2);
	float xadrez = mod(floor(g.x) + floor(g.y), 2.0);
	base *= 0.95 + 0.07 * xadrez;
	vec3 chao = mix(base, foto * base * 2.0, 0.4);
	chao = mix(chao, neblina.rgb, pow(1.0 - t, 4.0) * 0.45 * neblina.a);
	float m = smoothstep(horizonte - 0.012, horizonte + 0.02, UV.y);
	vec3 c = mix(ceu_c, chao, m);
	// neblina clara na linha do horizonte (separa paisagem e chão)
	float n = exp(-abs(UV.y - horizonte) * 30.0);
	c = mix(c, neblina.rgb, n * neblina.a * 0.8);
	// chefe: tinge as bordas da tela com a cor dele
	vec2 d = (UV - 0.5) * vec2(1.0, 0.8);
	float v = smoothstep(0.3, 0.75, length(d));
	c = mix(c, c * 0.35 + tinta_chefe.rgb * 0.25, v * tinta_chefe.a);
	COLOR = vec4(c, 1.0);
}
"""

var fundo: TextureRect
var tema := "campo"
var chefe_id := ""
var _dados: Dictionary
var _chefe: Dictionary = {}
var _tempo := 0.0
var _plataformas: Node2D
var _circulo: Node2D
## Com arte pintada não tem plataforma (o chão da arte já serve); só o círculo do chefe.
var _com_plataformas := true


## Cria a arena. `foto` é a imagem do cenário (sem personagens) tirada pelo Jogo.batalha.
func montar(foto: Texture2D, p_tema: String, p_chefe_id := "") -> void:
	tema = p_tema if TEMAS.has(p_tema) else "campo"
	chefe_id = p_chefe_id
	_dados = TEMAS[tema]
	if chefe_id != "":
		_chefe = CHEFES.get(chefe_id, CHEFE_PADRAO)

	fundo = TextureRect.new()
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.size = Vector2(1280, 720)
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var arte := _arte_pintada()
	if arte:
		fundo.texture = arte
		_com_plataformas = false
		if not _chefe.is_empty():
			fundo.modulate = Color(0.85, 0.85, 0.9)
	else:
		fundo.texture = foto
		fundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var sh := Shader.new()
		sh.code = SHADER_FOTO
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("horizonte", HORIZONTE)
		m.set_shader_parameter("ceu", _dados["ceu"])
		m.set_shader_parameter("neblina", _dados["neblina"])
		m.set_shader_parameter("chao_longe", _dados["chao_longe"])
		m.set_shader_parameter("chao_perto", _dados["chao_perto"])
		if not _chefe.is_empty():
			var cc: Color = _chefe["cor"]
			m.set_shader_parameter("tinta_chefe", Color(cc.r, cc.g, cc.b, 0.85))
		fundo.material = m
	add_child(fundo)

	_plataformas = Node2D.new()
	if _com_plataformas:
		_plataformas.draw.connect(_desenhar_plataformas)
	add_child(_plataformas)

	if not _chefe.is_empty():
		_circulo = Node2D.new()
		_circulo.position = PLAT_INIMIGOS[0]
		_circulo.scale = Vector2(1.0, PLAT_INIMIGOS[1].y / PLAT_INIMIGOS[1].x)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_circulo.material = mat
		_circulo.draw.connect(_desenhar_circulo)
		add_child(_circulo)

	var particula: String = _chefe.get("particula", _dados["particula"])
	var cor_p: Color = _chefe.get("cor", _dados["cor_particula"])
	_criar_particulas(particula, cor_p)


func _arte_pintada() -> Texture2D:
	var nomes := []
	if chefe_id != "":
		nomes.append("chefe_" + chefe_id)
	nomes.append(tema)
	for n in nomes:
		var caminho: String = PASTA + n + ".png"
		if ResourceLoader.exists(caminho):
			return load(caminho)
	return null


## Tema do cenário atual: o `arena` do cenário, senão pela tabela, senão "campo".
static func tema_do_cenario(cena: Node) -> String:
	if cena == null:
		return "campo"
	var proprio = cena.get("arena")
	if proprio is String and proprio != "":
		return proprio
	var nome := cena.scene_file_path.get_file().get_basename()
	if TEMA_DA_CENA.has(nome):
		return TEMA_DA_CENA[nome]
	if nome.begins_with("futuro"):
		return "futuro"
	return "interior" if not ["praca", "campo", "vale"].any(func(p): return nome.begins_with(p)) else "campo"


func _process(delta: float) -> void:
	_tempo += delta
	if _circulo:
		_circulo.queue_redraw()


# ------------------------------------------------------------------ plataformas

func _desenhar_plataformas() -> void:
	for p in [PLAT_INIMIGOS, PLAT_HEROIS]:
		_disco(p[0], p[1])


## Disco com topo e lado (como as plataformas de Pokémon), sombra e um aro claro.
func _disco(c: Vector2, r: Vector2) -> void:
	var topo: Color = _dados["topo"]
	var borda: Color = _dados["borda"]
	var lado: Color = _dados["lado"]
	# sombra no chão
	_elipse(c + Vector2(0, ALTURA_LADO + 10), r * Vector2(1.06, 1.05), Color(0, 0, 0, 0.28))
	# lado (a "espessura" da plataforma)
	var pts := PackedVector2Array()
	var n := 64
	for i in range(n + 1):
		var a := PI * float(i) / n
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y + ALTURA_LADO))
	for i in range(n, -1, -1):
		var a := PI * float(i) / n
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	_poligono_cheio(pts, lado)
	# faixa escura no pé do lado
	_elipse_arco(c + Vector2(0, ALTURA_LADO), r, lado.darkened(0.45), 3.0, 0.0, PI)
	# topo
	_elipse(c, r, topo)
	_elipse(c + Vector2(0, r.y * 0.12), r * Vector2(0.86, 0.78), topo.darkened(0.12))
	_elipse(c + Vector2(-r.x * 0.08, -r.y * 0.1), r * Vector2(0.6, 0.5), topo.lightened(0.06))
	# textura: pedrinhas/tufos espalhados sempre nos mesmos lugares
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(tema) + int(c.x)
	for i in 34:
		var ang := rng.randf() * TAU
		var dist := sqrt(rng.randf()) * 0.88
		var p := c + Vector2(cos(ang) * r.x, sin(ang) * r.y) * dist
		var claro := rng.randf() < 0.5
		var cor := topo.lightened(0.18) if claro else topo.darkened(0.25)
		_retangulo(Rect2(p.floor(), Vector2(rng.randi_range(2, 5), 2)), cor)
	# aro claro em cima e contorno
	_elipse_arco(c, r, borda, 4.0, PI, TAU)
	_elipse_arco(c, r, borda.darkened(0.2), 2.0, 0.0, PI)
	_elipse_arco(c, r * Vector2(1.004, 1.01), Color(0, 0, 0, 0.55), 2.0, 0.0, TAU)


func _poligono_cheio(pts: PackedVector2Array, cor: Color) -> void:
	var tri := Geometry2D.triangulate_polygon(pts)
	if tri.is_empty():
		return
	var cores := PackedColorArray()
	cores.resize(pts.size())
	cores.fill(cor)
	RenderingServer.canvas_item_add_triangle_array(_plataformas.get_canvas_item(), tri, pts, cores)


func _elipse(c: Vector2, r: Vector2, cor: Color) -> void:
	var pts := PackedVector2Array()
	for i in 64:
		var a := TAU * float(i) / 64.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	_plataformas.draw_colored_polygon(pts, cor)


func _elipse_arco(c: Vector2, r: Vector2, cor: Color, largura: float, de: float, ate: float) -> void:
	var pts := PackedVector2Array()
	var n := 48
	for i in range(n + 1):
		var a := lerpf(de, ate, float(i) / n)
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	_plataformas.draw_polyline(pts, cor, largura)


func _retangulo(r: Rect2, cor: Color) -> void:
	_plataformas.draw_rect(r, cor)


# ------------------------------------------------------------- círculo do chefe

## Desenhado como círculo (raio = raio x da plataforma) e achatado pelo scale do nó.
func _desenhar_circulo() -> void:
	var cor: Color = _chefe["cor"]
	var r: float = PLAT_INIMIGOS[1].x * 0.86
	var pulso := 0.75 + 0.25 * sin(_tempo * 2.2)
	var c := Color(cor.r, cor.g, cor.b, pulso)
	var fraca := Color(cor.r, cor.g, cor.b, pulso * 0.45)
	# brilho no meio
	for i in 6:
		_circulo.draw_circle(Vector2.ZERO, r * (0.95 - i * 0.14), Color(cor.r, cor.g, cor.b, 0.035))
	match String(_chefe["estilo"]):
		"relogio":
			_anel(r, c, 3.0)
			_anel(r * 0.9, fraca, 2.0)
			for i in 12:
				var a := TAU * i / 12.0
				var dentro := r * (0.74 if i % 3 == 0 else 0.8)
				_circulo.draw_line(Vector2.from_angle(a) * dentro, Vector2.from_angle(a) * r * 0.88, c, 4.0 if i % 3 == 0 else 2.0)
			# ponteiros: o grande dá uma volta a cada 6 s, o pequeno a cada 72 s
			var grande := _tempo * TAU / 6.0 - PI / 2.0
			var pequeno := _tempo * TAU / 72.0 - PI / 2.0
			_circulo.draw_line(Vector2.ZERO, Vector2.from_angle(grande) * r * 0.7, c, 3.0)
			_circulo.draw_line(Vector2.ZERO, Vector2.from_angle(pequeno) * r * 0.45, c, 5.0)
			_circulo.draw_circle(Vector2.ZERO, 6.0, c)
		"scifi":
			var giro := _tempo * 0.6
			_poligono(6, r, giro, c, 3.0)
			_poligono(6, r * 0.62, -giro * 1.6, fraca, 2.0)
			for i in 8:
				var a0 := -giro * 1.2 + TAU * i / 8.0
				_circulo.draw_arc(Vector2.ZERO, r * 0.8, a0, a0 + TAU / 16.0, 8, c, 4.0)
			var varre := fmod(_tempo * 0.8, 1.0)
			_anel(r * varre, Color(cor.r, cor.g, cor.b, (1.0 - varre) * 0.6), 2.0)
		"natureza":
			var giro := _tempo * 0.25
			_anel(r, c, 2.0)
			_anel(r * 0.7, fraca, 2.0)
			for i in 14:
				var a := giro + TAU * i / 14.0
				var p := Vector2.from_angle(a) * r * 0.85
				_folha(p, a + PI / 2.0, 16.0, c)
		_:
			var giro := _tempo * 0.35
			_anel(r, c, 3.0)
			_anel(r * 0.88, c, 1.5)
			_anel(r * 0.55, fraca, 2.0)
			# estrela de 7 pontas
			var pts := PackedVector2Array()
			for i in 8:
				pts.append(Vector2.from_angle(giro + TAU * float(i * 3 % 7) / 7.0) * r * 0.86)
			_circulo.draw_polyline(pts, fraca, 2.0)
			# runas girando entre os dois anéis de fora
			for i in 10:
				var a := -giro * 1.4 + TAU * i / 10.0
				_runa(Vector2.from_angle(a) * r * 0.94, a, i, c)


func _anel(r: float, cor: Color, largura: float) -> void:
	if r > 1.0:
		_circulo.draw_arc(Vector2.ZERO, r, 0.0, TAU, 72, cor, largura)


func _poligono(lados: int, r: float, giro: float, cor: Color, largura: float) -> void:
	var pts := PackedVector2Array()
	for i in lados + 1:
		pts.append(Vector2.from_angle(giro + TAU * i / lados) * r)
	_circulo.draw_polyline(pts, cor, largura)


func _runa(p: Vector2, a: float, tipo: int, cor: Color) -> void:
	var t := Transform2D(a + PI / 2.0, p)
	var s := 7.0
	var formas := [
		[Vector2(0, -s), Vector2(0, s), Vector2(-s * 0.6, 0), Vector2(s * 0.6, 0)],
		[Vector2(-s * 0.6, -s), Vector2(s * 0.6, s), Vector2(s * 0.6, -s), Vector2(-s * 0.6, s)],
		[Vector2(0, -s), Vector2(s * 0.7, s), Vector2(-s * 0.7, s), Vector2(0, -s)],
	]
	var f: Array = formas[tipo % formas.size()]
	for i in range(0, f.size() - 1, 2 if tipo % 3 != 2 else 1):
		_circulo.draw_line(t * f[i], t * f[i + 1], cor, 2.0)


func _folha(p: Vector2, a: float, tam: float, cor: Color) -> void:
	var t := Transform2D(a, p)
	var pts := PackedVector2Array([t * Vector2(0, -tam * 0.5), t * Vector2(tam * 0.25, 0),
			t * Vector2(0, tam * 0.5), t * Vector2(-tam * 0.25, 0)])
	_circulo.draw_colored_polygon(pts, Color(cor.r, cor.g, cor.b, cor.a * 0.7))


# ------------------------------------------------------------------- partículas

func _criar_particulas(tipo: String, cor: Color) -> void:
	if tipo == "folhas":
		var f: CPUParticles2D = preload("res://scripts/folhas_caindo.gd").new()
		f.area = Vector2(1400, 40)
		f.folhas = 10
		f.vento = Vector2(40, 0)
		f.cor = cor
		f.duracao = 9.0
		f.position = Vector2(560, -30)
		f.scale = Vector2.ONE * 1.6
		add_child(f)
		return
	var p := CPUParticles2D.new()
	p.texture = _ponto_de_luz()
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.randomness = 1.0
	p.color = cor
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.2, Color(1, 1, 1, 0.9))
	g.add_point(0.75, Color(1, 1, 1, 0.6))
	p.color_ramp = g
	match tipo:
		"brasas":
			p.amount = 26
			p.lifetime = 4.0
			p.position = Vector2(640, 740)
			p.emission_rect_extents = Vector2(680, 20)
			p.direction = Vector2(0.2, -1)
			p.spread = 20.0
			p.initial_velocity_min = 50.0
			p.initial_velocity_max = 110.0
			p.gravity = Vector2(8, -10)
			p.scale_amount_min = 0.4
			p.scale_amount_max = 0.9
		"vagalumes":
			p.amount = 18
			p.lifetime = 5.0
			p.position = Vector2(640, 420)
			p.emission_rect_extents = Vector2(660, 220)
			p.direction = Vector2(0, -1)
			p.spread = 180.0
			p.initial_velocity_min = 4.0
			p.initial_velocity_max = 16.0
			p.gravity = Vector2.ZERO
			p.scale_amount_min = 0.35
			p.scale_amount_max = 0.7
		"motas":
			p.amount = 22
			p.lifetime = 6.0
			p.position = Vector2(640, 400)
			p.emission_rect_extents = Vector2(660, 300)
			p.direction = Vector2(0, -1)
			p.spread = 40.0
			p.initial_velocity_min = 6.0
			p.initial_velocity_max = 18.0
			p.gravity = Vector2.ZERO
			p.scale_amount_min = 0.25
			p.scale_amount_max = 0.55
		_:  # poeira
			p.amount = 16
			p.lifetime = 8.0
			p.position = Vector2(640, 330)
			p.emission_rect_extents = Vector2(660, 300)
			p.direction = Vector2(1, 0.2)
			p.spread = 30.0
			p.initial_velocity_min = 5.0
			p.initial_velocity_max = 12.0
			p.gravity = Vector2(0, 1)
			p.scale_amount_min = 0.2
			p.scale_amount_max = 0.4
			p.color = Color(cor.r, cor.g, cor.b, 0.5)
	p.preprocess = p.lifetime
	add_child(p)


func _ponto_de_luz() -> Texture2D:
	var g := GradientTexture2D.new()
	g.width = 24
	g.height = 24
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	grad.add_point(0.3, Color(1, 1, 1, 0.7))
	g.gradient = grad
	return g
