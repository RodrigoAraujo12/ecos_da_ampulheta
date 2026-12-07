class_name BrilhoSaida
extends Node2D
## Brilho pulsante no chão de uma saída, com faíscas subindo.
## Bloqueada: brilho avermelhado, poucas faíscas e um cadeado.

var tamanho := Vector2(80, 80)
var cor := Color(1.0, 0.88, 0.45)
var bloqueada := false
var _tempo := 0.0
var _faiscas: CPUParticles2D
var _textura: GradientTexture2D
var _cadeado: Cadeado


func _ready() -> void:
	z_as_relative = false
	z_index = 0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	# luz somada à cor do chão (fica brilhante, não lavada)
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = mat
	tamanho = Vector2(maxf(tamanho.x, 70.0), maxf(tamanho.y, 50.0))
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.55, Color(1, 1, 1, 0.45))
	_textura = GradientTexture2D.new()
	_textura.gradient = g
	_textura.fill = GradientTexture2D.FILL_RADIAL
	_textura.fill_from = Vector2(0.5, 0.5)
	_textura.fill_to = Vector2(0.5, 0.0)
	_textura.width = 64
	_textura.height = 64

	_faiscas = CPUParticles2D.new()
	_faiscas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_faiscas.emission_rect_extents = tamanho * 0.4
	_faiscas.direction = Vector2(0, -1)
	_faiscas.spread = 12.0
	_faiscas.gravity = Vector2(0, -20)
	_faiscas.initial_velocity_min = 20.0
	_faiscas.initial_velocity_max = 45.0
	_faiscas.lifetime = 1.6
	_faiscas.scale_amount_min = 4.0
	_faiscas.scale_amount_max = 6.0
	_faiscas.use_parent_material = true
	_faiscas.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var rampa := Gradient.new()
	rampa.set_color(0, Color(1, 1, 1, 0))
	rampa.set_color(1, Color(1, 1, 1, 0))
	rampa.add_point(0.2, Color(1, 1, 1, 0.9))
	_faiscas.color_ramp = rampa
	add_child(_faiscas)
	_cadeado = Cadeado.new()
	_cadeado.use_parent_material = false
	_cadeado.material = CanvasItemMaterial.new()
	_cadeado.position = Vector2(0, -minf(tamanho.y * 0.3, 34.0))
	add_child(_cadeado)
	definir(cor, bloqueada)


func definir(p_cor: Color, p_bloqueada: bool) -> void:
	cor = p_cor
	bloqueada = p_bloqueada
	if _faiscas == null:
		return
	_faiscas.color = cor.lightened(0.3)
	_faiscas.amount = 3 if bloqueada else maxi(6, int(tamanho.x * tamanho.y / 2500.0))
	_faiscas.amount = mini(_faiscas.amount, 24)
	_faiscas.restart()
	queue_redraw()


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


func _draw() -> void:
	var pulso := 0.5 + 0.5 * sin(_tempo * 2.6)
	var forca := (0.35 + 0.3 * pulso) if not bloqueada else (0.25 + 0.15 * pulso)
	var c := cor
	c.a = forca
	# mancha de luz ovalada, um pouco maior que a área da saída
	var t := tamanho * 1.4
	draw_texture_rect(_textura, Rect2(-t / 2.0, t), false, c)
	# miolo mais forte
	var m := tamanho * 0.7
	c.a = forca * 0.8
	draw_texture_rect(_textura, Rect2(-m / 2.0, m), false, c)
	if _cadeado:
		_cadeado.visible = bloqueada
		_cadeado.modulate.a = 0.65 + 0.35 * pulso
		_cadeado.queue_redraw()


class Cadeado extends Node2D:
	func _draw() -> void:
		_desenhar(Vector2.ZERO, 1.0)

	func _desenhar(centro: Vector2, alfa: float) -> void:
		## cadeado de pixels (4 px por ponto)
		var p := 5.0
		var corpo := Color(0.95, 0.75, 0.3, alfa)
		var escuro := Color(0.35, 0.2, 0.1, alfa)
		var o := centro + Vector2(-3.5 * p, -4 * p)
		# arco
		for x in [1, 2, 3, 4, 5]:
			draw_rect(Rect2(o + Vector2(x, 0) * p, Vector2(p, p)), escuro)
		for y in [1, 2, 3]:
			draw_rect(Rect2(o + Vector2(1, y) * p, Vector2(p, p)), escuro)
			draw_rect(Rect2(o + Vector2(5, y) * p, Vector2(p, p)), escuro)
		# corpo
		draw_rect(Rect2(o + Vector2(0, 3.5) * p, Vector2(7, 4.5) * p), escuro)
		draw_rect(Rect2(o + Vector2(0.5, 4) * p, Vector2(6, 3.5) * p), corpo)
		draw_rect(Rect2(o + Vector2(3, 5) * p, Vector2(1, 1.5) * p), escuro)
