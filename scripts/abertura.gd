extends Control
## Abertura: a primeira tela quando o jogo liga.
## 1) (o "Um jogo de ..." foi tirado em 07/12);  2) a ampulheta com a areia caindo e o nome do jogo;
## 3) escurece e passa o vídeo em CG (abertura_cg.tscn), que depois vai para o título.
## Z, Enter, Espaço, X ou Esc pulam direto para o título (sem o vídeo).

const AUTOR := "Rodrigo Araújo"
const CENA_TITULO := "res://cenas/titulo.tscn"
const CENA_VIDEO := "res://cenas/abertura_cg.tscn"

const OURO := Color("ffd85c")
const VIDRO := Color(0.75, 0.88, 1.0, 0.85)
const AREIA := Color("f2c46a")

var _tempo := 0.0
var _areia_caindo := 0.0       # 0 = toda em cima, 1 = toda embaixo
var _mostra_ampulheta := 0.0   # transparência da ampulheta
var _saindo := false
var _autor: Label
var _nome: Label
var _sub: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_autor = _texto("Um jogo de " + AUTOR, 34, Color("d8dcf0"), 330)
	_nome = _texto("Ecos da Ampulheta", 64, OURO, 500)
	_sub = _texto("um RPG de turno", 24, Color("c9d6ff"), 590)
	for l in [_autor, _nome, _sub]:
		l.modulate.a = 0.0
		add_child(l)
	Jogo.clarear()
	_sequencia()


func _sequencia() -> void:
	# "Um jogo de ..." tirado a pedido do usuário (07/12); _autor fica invisível.
	await _esperar(0.4)
	if _saindo:
		return
	# sem música aqui: o tema começa junto com o vídeo em CG
	var t := create_tween().set_parallel()
	t.tween_property(self, "_mostra_ampulheta", 1.0, 1.0)
	t.tween_property(self, "_areia_caindo", 1.0, 3.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(_nome, "modulate:a", 1.0, 1.0).set_delay(0.9)
	t.tween_property(_sub, "modulate:a", 1.0, 1.0).set_delay(1.4)
	await _esperar(3.8)
	_ir_para_video()


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()
	if not _saindo and (Input.is_action_just_pressed("interagir") or Input.is_action_just_pressed("cancelar")):
		_ir_para_titulo()


func _ir_para_titulo() -> void:
	if _saindo:
		return
	_saindo = true
	Som.musica("titulo")
	await Jogo.escurecer()
	get_tree().change_scene_to_file(CENA_TITULO)


func _ir_para_video() -> void:
	if _saindo:
		return
	_saindo = true
	await Jogo.escurecer()
	get_tree().change_scene_to_file(CENA_VIDEO)


func _esperar(segundos: float) -> void:
	if not _saindo:
		await get_tree().create_timer(segundos).timeout


func _sumir(l: Label, alvo: float, segundos: float) -> void:
	if _saindo:
		return
	var t := create_tween()
	t.tween_property(l, "modulate:a", alvo, segundos)
	await t.finished


## A ampulheta: duas tampas douradas, o vidro em forma de dois triângulos,
## a areia descendo de cima para baixo e o fio de areia no meio.
func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("05060d"))
	if _mostra_ampulheta <= 0.0:
		return
	var a := _mostra_ampulheta
	var c := Vector2(size.x / 2.0, 310.0)
	var larg := 78.0
	var alt := 120.0
	var cinza := func(cor: Color) -> Color: return Color(cor, cor.a * a)
	# areia de cima (triângulo que vai baixando)
	var resto := 1.0 - _areia_caindo
	if resto > 0.01:
		var h := (alt - 10.0) * resto
		var w := larg * 0.9 * resto
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-w, -h), c + Vector2(w, -h), c + Vector2(0, -2)]), cinza.call(AREIA))
	# areia de baixo (monte que vai subindo)
	if _areia_caindo > 0.01:
		var h2 := (alt - 14.0) * _areia_caindo
		draw_colored_polygon(PackedVector2Array([
			c + Vector2(-larg * 0.9, alt - 6), c + Vector2(larg * 0.9, alt - 6),
			c + Vector2(larg * 0.9 * (1.0 - _areia_caindo * 0.6), alt - 6 - h2 * 0.55),
			c + Vector2(0, alt - 6 - h2),
			c + Vector2(-larg * 0.9 * (1.0 - _areia_caindo * 0.6), alt - 6 - h2 * 0.55)]), cinza.call(AREIA))
	# fio de areia caindo (com grãos andando)
	if resto > 0.01:
		draw_line(c, c + Vector2(0, alt - 8), cinza.call(Color(AREIA, 0.8)), 2.0)
		for i in 6:
			var y := fmod(_tempo * 160.0 + i * 20.0, alt - 8.0)
			draw_circle(c + Vector2(sin(_tempo * 9.0 + i) * 1.5, y), 1.8, cinza.call(AREIA))
	# vidro
	var vidro := PackedVector2Array([
		c + Vector2(-larg, -alt), c + Vector2(larg, -alt), c + Vector2(8, -4), c + Vector2(8, 4),
		c + Vector2(larg, alt), c + Vector2(-larg, alt), c + Vector2(-8, 4), c + Vector2(-8, -4),
		c + Vector2(-larg, -alt)])
	draw_polyline(vidro, cinza.call(VIDRO), 3.0, true)
	# brilho no vidro
	draw_line(c + Vector2(-larg + 16, -alt + 14), c + Vector2(-22, -20), cinza.call(Color(1, 1, 1, 0.35)), 3.0)
	# tampas e colunas douradas
	for s in [-1.0, 1.0]:
		draw_rect(Rect2(c + Vector2(-larg - 22, s * alt - 9 + (0 if s < 0 else 0)), Vector2((larg + 22) * 2, 18)), cinza.call(OURO))
		draw_rect(Rect2(c + Vector2(s * (larg + 12) - 4, -alt), Vector2(8, alt * 2)), cinza.call(Color(OURO, 0.9)))


func _texto(t: String, tam: int, cor: Color, y: float) -> Label:
	var l := Label.new()
	l.text = t
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.set_anchors_preset(Control.PRESET_TOP_WIDE)
	l.offset_top = y
	l.offset_bottom = y + tam * 1.6
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l
