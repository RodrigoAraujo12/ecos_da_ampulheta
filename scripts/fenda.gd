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
uniform float pixels = 40.0;
uniform float giro = 1.0;
void fragment() {
	vec2 uv = floor(UV * pixels) / pixels - 0.5;
	float r = length(uv) * 2.0;
	float a = atan(uv.y, uv.x);
	float espiral = sin(a * 3.0 + r * 11.0 - TIME * 5.0 * giro);
	vec3 c = mix(cor_escura.rgb, cor_clara.rgb, clamp(espiral * 0.5 + 0.5, 0.0, 1.0));
	c = mix(c, vec3(0.02, 0.0, 0.06), smoothstep(0.28, 0.0, r));
	float borda_r = 0.92 + 0.06 * sin(a * 7.0 + TIME * 4.0) + 0.04 * sin(a * 13.0 - TIME * 6.0);
	float brilho = smoothstep(borda_r - 0.12, borda_r - 0.02, r) * (1.0 - smoothstep(borda_r - 0.02, borda_r, r));
	c = mix(c, vec3(1.0, 0.85, 1.0), brilho);
	c = floor(c * 6.0) / 6.0;
	float alfa = 1.0 - step(borda_r, r);
	COLOR = vec4(c, alfa * COLOR.a);
}
"""

var tamanho := Vector2(150, 230)
var _rasgo: ColorRect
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
	_areia.amount = 200
	_areia.lifetime = 1.8
	_areia.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	_areia.emission_sphere_radius = tamanho.y * 1.1
	_areia.gravity = Vector2(0, -60)
	_areia.radial_accel_min = -160.0
	_areia.radial_accel_max = -90.0
	_areia.tangential_accel_min = 60.0
	_areia.tangential_accel_max = 120.0
	_areia.scale_amount_min = 4.0
	_areia.scale_amount_max = 7.0
	_areia.color_ramp = _rampa_areia()
	_areia.emitting = false
	add_child(_areia)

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
	_faiscas.emitting = false
	add_child(_faiscas)


## O rasgo cresce e a areia começa a subir.
func abrir(segundos := 1.4) -> void:
	Som.efeito("fenda", 2.0, 0.0)
	_areia.emitting = true
	_faiscas.emitting = true
	var t := create_tween()
	t.tween_property(_rasgo, "scale", Vector2(0.25, 1.0), segundos * 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.tween_property(_rasgo, "scale", Vector2.ONE, segundos * 0.6).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished


## Puxa os personagens: andam até o centro girando, encolhem, ficam roxos e somem.
func puxar(membros: Array, segundos := 1.6) -> void:
	Som.efeito("areia", 3.0, 0.0)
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
	_faiscas.emitting = false
	var t := create_tween()
	t.tween_property(_rasgo, "scale", Vector2(1.2, 0.05), segundos * 0.5).set_ease(Tween.EASE_IN)
	t.tween_property(_rasgo, "scale", Vector2(0.0, 0.0), segundos * 0.5)
	await t.finished
	await get_tree().create_timer(0.5).timeout
	queue_free()


static func _rampa_areia() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.15, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.86, 0.45, 0.0), Color("ffd66b"), Color("e0a040"), Color(0.9, 0.6, 0.25, 0.0)])
	return g
