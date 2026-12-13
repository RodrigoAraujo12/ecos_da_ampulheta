class_name Fenda
extends Node2D
## A Fenda: rasgo roxo girando no ar, com areia subindo e sendo puxada para dentro.
## Feita em código (shader + partículas), não precisa de arte.
##
## Uso numa cena:
##   var f := Fenda.criar(cena, posicao)    # aparece pequena e cresce
##   await f.abrir()
##   await f.puxar([jogador] + equipe)      # personagens giram, encolhem e somem nela
##   await f.fechar()
##
## Também serve só a areia: Fenda.areia_subindo(pai, posicao, largura)

const SHADER := """
shader_type canvas_item;
uniform vec4 cor_clara : source_color = vec4(0.70, 0.40, 1.0, 1.0);
uniform vec4 cor_escura : source_color = vec4(0.12, 0.02, 0.30, 1.0);
uniform float pixels = 56.0;
uniform float giro = 1.0;
void fragment() {
	vec2 uv = floor(UV * pixels) / pixels - 0.5;
	float r = length(uv) * 2.0;
	float a = atan(uv.y, uv.x);
	float espiral = sin(a * 3.0 + r * 11.0 - TIME * 5.0 * giro);
	vec3 c = mix(cor_escura.rgb, cor_clara.rgb, clamp(espiral * 0.5 + 0.5, 0.0, 1.0));
	float fio = smoothstep(0.86, 0.98, sin(a * 2.0 + r * 16.0 - TIME * 7.0 * giro)) * smoothstep(0.15, 0.5, r);
	c = mix(c, vec3(1.0, 0.82, 0.38), fio * 0.85);
	c = mix(c, vec3(0.02, 0.0, 0.06), smoothstep(0.28, 0.0, r));
	float estrela = step(0.985, fract(sin(dot(floor(UV * pixels), vec2(12.9898, 78.233))) * 43758.5453));
	c += estrela * vec3(0.8, 0.7, 1.0) * smoothstep(0.6, 0.1, r) * (0.5 + 0.5 * sin(TIME * 6.0 + a * 5.0));
	float borda_r = 0.92 + 0.06 * sin(a * 7.0 + TIME * 4.0) + 0.04 * sin(a * 13.0 - TIME * 6.0);
	float brilho = smoothstep(borda_r - 0.12, borda_r - 0.02, r) * (1.0 - smoothstep(borda_r - 0.02, borda_r, r));
	c = mix(c, vec3(1.0, 0.85, 1.0), brilho);
	c = floor(c * 6.0) / 6.0;
	float alfa = 1.0 - step(borda_r, r);
	COLOR = vec4(c, alfa * COLOR.a);
}
"""

const SHADER_HALO := """
shader_type canvas_item;
render_mode blend_add;
uniform vec4 cor : source_color = vec4(0.62, 0.35, 1.0, 1.0);
uniform float forca = 1.7;
void fragment() {
	vec2 uv = UV - 0.5;
	float r = length(uv) * 2.0;
	float a = atan(uv.y, uv.x);
	float pulso = 0.85 + 0.15 * sin(TIME * 5.0);
	float raios = 0.75 + 0.25 * sin(a * 9.0 + TIME * 2.0) * sin(a * 5.0 - TIME * 3.0);
	float g = pow(clamp(1.0 - r, 0.0, 1.0), 2.2) * pulso * mix(1.0, raios, smoothstep(0.3, 0.9, r));
	COLOR = vec4(cor.rgb * g * forca, 1.0);
}
"""

## Lente na tela inteira: a imagem em volta da Fenda é puxada e torcida para dentro,
## como um buraco negro. Fica numa camada por cima do mundo e lê a própria tela.
const SHADER_LENTE := """
shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_linear_mipmap;
uniform vec2 centro = vec2(0.5, 0.5);
uniform float forca = 0.0;
uniform float aspecto = 1.7778;
uniform float raio = 0.13;
void fragment() {
	vec2 d = SCREEN_UV - centro;
	d.x *= aspecto;
	float r = length(d);
	vec2 dir = r > 0.0001 ? d / r : vec2(0.0);
	float tremor = 1.0 + 0.06 * sin(TIME * 7.0) + 0.03 * sin(TIME * 13.0);
	// o miolo (o próprio rasgo) fica como está; em volta, a luz é puxada
	float fora = smoothstep(raio * 0.55, raio * 1.15, r);
	float lente = forca * tremor * raio * raio * 1.6 / max(r, 0.02) * fora;
	float giro = forca * 2.2 * raio / (r + raio * 0.6) * fora;
	float nr = r + lente;
	float ca = cos(giro), sa = sin(giro);
	vec2 nd = dir * nr;
	nd = vec2(nd.x * ca - nd.y * sa, nd.x * sa + nd.y * ca);
	nd.x /= aspecto;
	vec2 uv = centro + nd;
	// separação de cor leve na borda, como lente
	float ab = 0.004 * forca * fora * smoothstep(raio * 3.0, raio, r);
	vec3 c;
	c.r = textureLod(tela, uv + dir * ab, 0.0).r;
	c.g = textureLod(tela, uv, 0.0).g;
	c.b = textureLod(tela, uv - dir * ab, 0.0).b;
	// escurece perto do horizonte e acende um anel roxo
	c *= 1.0 - 0.45 * clamp(forca, 0.0, 1.0) * fora * smoothstep(raio * 2.2, raio, r);
	float anel = exp(-pow((r - raio * 1.15) / (raio * 0.18), 2.0));
	c += vec3(0.55, 0.3, 1.0) * anel * 0.45 * clamp(forca, 0.0, 1.2);
	COLOR = vec4(c, 1.0);
}
"""

var tamanho := Vector2(150, 230)
var _lente: ColorRect
var _camada_lente: CanvasLayer
## Força da lente: 0 = nada; ~0.6 aberta; ~1.3 puxando.
var forca_lente := 0.0:
	set(v):
		forca_lente = v
		if _lente:
			(_lente.material as ShaderMaterial).set_shader_parameter("forca", v)
			_camada_lente.visible = v > 0.001
var _halo: ColorRect
var _chao: ColorRect
var _graos: CPUParticles2D
const ARTE := "res://assets/efeitos/fenda.png"   # 8 quadros (Gemini); sem ela, usa o shader
const QUADROS_ARTE := 8
const ALTURA_PORTAL_ARTE := 230.0   # altura do oval dentro de cada quadro, em pixels

var _rasgo   # ColorRect (shader) ou Node2D com a arte animada; os tweens mexem no scale dele
var _arte: Sprite2D
var _tempo_arte := 0.0
var _areia: CPUParticles2D
var _faiscas: CPUParticles2D


static func criar(pai: Node, pos: Vector2, p_tamanho := Vector2(150, 230)) -> Fenda:
	var f := Fenda.new()
	f.tamanho = p_tamanho
	f.z_index = 30
	f.process_mode = Node.PROCESS_MODE_ALWAYS
	pai.add_child(f)
	f.global_position = pos
	return f


## Partículas de areia dourada subindo (podem ficar sozinhas, sem o rasgo).
static func areia_subindo(pai: Node, pos: Vector2, largura := 300.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = 90
	p.lifetime = 2.2
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(largura * 0.5, 30)
	p.direction = Vector2.UP
	p.spread = 15.0
	p.gravity = Vector2(0, -70)
	p.initial_velocity_min = 20.0
	p.initial_velocity_max = 60.0
	p.scale_amount_min = 3.0
	p.scale_amount_max = 5.0
	p.color_ramp = _rampa_areia()
	p.z_index = 31
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	pai.add_child(p)
	p.global_position = pos
	return p


func _ready() -> void:
	_criar_lente()
	# brilho roxo em volta do rasgo (soma luz no cenário) e uma mancha de luz no chão
	_halo = _criar_halo(tamanho * Vector2(2.6, 1.9), Color(0.62, 0.35, 1.0))
	_chao = _criar_halo(Vector2(tamanho.x * 2.4, tamanho.x * 0.8), Color(1.0, 0.75, 0.35))
	_chao.position.y += tamanho.y * 0.62
	if ResourceLoader.exists(ARTE):
		_rasgo = Node2D.new()
		_arte = Sprite2D.new()
		_arte.texture = load(ARTE)
		_arte.hframes = QUADROS_ARTE
		_arte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var esc := tamanho.y / ALTURA_PORTAL_ARTE
		_arte.scale = Vector2(esc, esc)
		_rasgo.add_child(_arte)
		_rasgo.scale = Vector2(0.05, 0.05)
		add_child(_rasgo)
	else:
		_rasgo = ColorRect.new()
		var mat := ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = SHADER
		mat.shader = sh
		_rasgo.material = mat
		_rasgo.size = tamanho
		_rasgo.position = -tamanho / 2.0
		_rasgo.pivot_offset = tamanho / 2.0
		_rasgo.scale = Vector2(0.05, 0.05)
		_rasgo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_rasgo)

	# areia subindo em volta e sendo sugada em espiral
	_areia = CPUParticles2D.new()
	_areia.amount = 260
	_areia.lifetime = 1.8
	_areia.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	_areia.emission_sphere_radius = tamanho.y * 1.1
	_areia.gravity = Vector2(0, -60)
	_areia.radial_accel_min = -160.0
	_areia.radial_accel_max = -90.0
	_areia.tangential_accel_min = 60.0
	_areia.tangential_accel_max = 120.0
	_areia.scale_amount_min = 0.5
	_areia.scale_amount_max = 1.0
	_areia.texture = _textura_grao()
	_areia.color_ramp = _rampa_areia()
	_areia.material = _mat_somar()
	_areia.emitting = false
	add_child(_areia)

	# grãos maiores girando em volta, numa espiral que sobe do chão e entra no rasgo
	_graos = CPUParticles2D.new()
	_graos.amount = 180
	_graos.lifetime = 2.4
	_graos.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_graos.emission_rect_extents = Vector2(tamanho.x * 1.1, 10)
	_graos.position.y = tamanho.y * 0.6
	_graos.gravity = Vector2(0, -90)
	_graos.radial_accel_min = -70.0
	_graos.radial_accel_max = -30.0
	_graos.tangential_accel_min = 90.0
	_graos.tangential_accel_max = 160.0
	_graos.initial_velocity_min = 10.0
	_graos.initial_velocity_max = 40.0
	_graos.direction = Vector2.UP
	_graos.spread = 30.0
	_graos.scale_amount_min = 0.45
	_graos.scale_amount_max = 0.9
	_graos.texture = _textura_grao()
	_graos.color_ramp = _rampa_areia()
	_graos.material = _mat_somar()
	_graos.emitting = false
	add_child(_graos)

	# faíscas roxas saindo da borda
	_faiscas = CPUParticles2D.new()
	_faiscas.amount = 40
	_faiscas.lifetime = 0.7
	_faiscas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	_faiscas.emission_sphere_radius = tamanho.x * 0.42
	_faiscas.spread = 180.0
	_faiscas.gravity = Vector2.ZERO
	_faiscas.initial_velocity_min = 40.0
	_faiscas.initial_velocity_max = 110.0
	_faiscas.scale_amount_min = 2.0
	_faiscas.scale_amount_max = 4.0
	var g := Gradient.new()
	g.set_color(0, Color("f0d0ff"))
	g.set_color(1, Color(0.55, 0.24, 1.0, 0.0))
	_faiscas.color_ramp = g
	_faiscas.material = _mat_somar()
	_faiscas.emitting = false
	add_child(_faiscas)


func _process(delta: float) -> void:
	if _lente and forca_lente > 0.001:
		var vp := get_viewport()
		var tam := vp.get_visible_rect().size
		var na_tela := vp.get_canvas_transform() * global_position
		var m := _lente.material as ShaderMaterial
		m.set_shader_parameter("centro", na_tela / tam)
		m.set_shader_parameter("aspecto", tam.x / tam.y)
		m.set_shader_parameter("raio", tamanho.y * 0.5 / tam.y)
	if _arte:
		_tempo_arte += delta
		_arte.frame = int(_tempo_arte * 10.0) % QUADROS_ARTE


## O rasgo cresce e a areia começa a subir.
func abrir(segundos := 1.4) -> void:
	Som.efeito("fenda", 2.0, 0.0)
	_areia.emitting = true
	_graos.emitting = true
	_faiscas.emitting = true
	Jogo.piscar(Color(0.85, 0.7, 1.0, 0.55), 0.35)
	var luz := create_tween().set_parallel()
	luz.tween_property(_halo, "modulate:a", 1.0, segundos * 0.5).from(0.0)
	luz.tween_property(_halo, "scale", Vector2.ONE, segundos).from(Vector2(0.2, 0.2)).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	luz.tween_property(_chao, "modulate:a", 1.0, segundos).from(0.0)
	luz.tween_property(self, "forca_lente", 0.6, segundos).from(0.0).set_trans(Tween.TRANS_SINE)
	var t := create_tween()
	t.tween_property(_rasgo, "scale", Vector2(0.25, 1.0), segundos * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_rasgo, "scale", Vector2.ONE, segundos * 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished


## Puxa os personagens: andam até o centro girando, encolhem, ficam roxos e somem.
func puxar(membros: Array, segundos := 1.6) -> void:
	Som.efeito("areia", 3.0, 0.0)
	_areia.amount = 320
	var forte := create_tween()
	forte.tween_property(_halo, "scale", Vector2(1.25, 1.25), segundos * 0.5).set_trans(Tween.TRANS_SINE)
	forte.tween_property(_halo, "scale", Vector2.ONE, segundos * 0.5).set_trans(Tween.TRANS_SINE)
	var lente := create_tween()
	lente.tween_property(self, "forca_lente", 1.15, segundos * 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	lente.tween_property(self, "forca_lente", 0.8, segundos * 0.4).set_trans(Tween.TRANS_SINE)
	var t := create_tween().set_parallel()
	var atraso := 0.0
	for m in membros:
		if not is_instance_valid(m):
			continue
		m.set_physics_process(false)
		m.set_process(false)
		var s := m.get_node_or_null("Sprite") as Node2D
		var giro: Node2D = s if s else m
		t.tween_property(m, "global_position", global_position, segundos).set_delay(atraso).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(giro, "rotation_degrees", giro.rotation_degrees + 720.0, segundos).set_delay(atraso).set_ease(Tween.EASE_IN)
		t.tween_property(giro, "scale", giro.scale * 0.05, segundos).set_delay(atraso).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		t.tween_property(m, "modulate", Color(0.8, 0.5, 1.5, 0.0), segundos).set_delay(atraso + segundos * 0.5)
		atraso += 0.25
	await t.finished


## O rasgo se fecha e some.
func fechar(segundos := 0.6) -> void:
	_areia.emitting = false
	_graos.emitting = false
	_faiscas.emitting = false
	var luz := create_tween().set_parallel()
	luz.tween_property(_halo, "modulate:a", 0.0, segundos)
	luz.tween_property(_chao, "modulate:a", 0.0, segundos)
	luz.tween_property(self, "forca_lente", 0.0, segundos)
	var t := create_tween()
	t.tween_property(_rasgo, "scale", Vector2(1.2, 0.05), segundos * 0.5).set_ease(Tween.EASE_IN)
	t.tween_property(_rasgo, "scale", Vector2(0.0, 0.0), segundos * 0.5)
	await t.finished
	Jogo.piscar(Color(1.0, 0.92, 0.7, 0.45), 0.3)
	await get_tree().create_timer(0.5).timeout
	queue_free()


func _criar_lente() -> void:
	_camada_lente = CanvasLayer.new()
	_camada_lente.layer = 2   # por cima do mundo, embaixo das caixas de diálogo
	_camada_lente.visible = false
	add_child(_camada_lente)
	_lente = ColorRect.new()
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER_LENTE
	mat.shader = sh
	_lente.material = mat
	_lente.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada_lente.add_child(_lente)


static func _rampa_areia() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.86, 0.45, 0.0), Color("ffd66b"), Color("e0a040"), Color(0.9, 0.6, 0.25, 0.0)])
	return g


func _criar_halo(tam: Vector2, cor: Color) -> ColorRect:
	var h := ColorRect.new()
	var mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = SHADER_HALO
	mat.shader = sh
	mat.set_shader_parameter("cor", cor)
	h.material = mat
	h.size = tam
	h.position = -tam / 2.0
	h.pivot_offset = tam / 2.0
	h.modulate.a = 0.0
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(h)
	return h


## Mistura que soma luz (os grãos brilham sobre o cenário).
static func _mat_somar() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return m


## Grão de areia brilhante: miolo claro com brilho em volta (16 px).
static func _textura_grao() -> Texture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.25, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 16
	tex.height = 16
	return tex
