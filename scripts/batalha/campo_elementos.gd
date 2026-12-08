class_name CampoElementos
extends Control
## Campo de elementos da batalha, desenhado como um pequeno relógio de vidro:
## três gemas em volta do mostrador (a de cima, onde o ponteiro aponta, é a mais nova).
## Quando um elemento novo entra, as gemas giram um terço de volta, como o tique de um relógio.
## Ao lado, o nome do elemento que domina o campo.

const RAIO := 52.0
const RAIO_GEMA := 18.0
const VAZIO := Color(0.16, 0.18, 0.26, 0.9)
const BRONZE := Color(1.0, 0.85, 0.45, 0.85)

var campo: Array = []
var _giro := 0.0        # graus; anima de -120 até 0 a cada elemento novo
var _brilho := 0.0      # pulso da gema nova
var _rotulo: Label
var _tempo := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(RAIO * 2 + 150, RAIO * 2 + 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo = Label.new()
	_rotulo.position = Vector2(RAIO * 2 + 16, RAIO - 26)
	_rotulo.add_theme_font_size_override("font_size", 22)
	_rotulo.add_theme_color_override("font_outline_color", Color("0a0f2a"))
	_rotulo.add_theme_constant_override("outline_size", 5)
	add_child(_rotulo)


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


## Recebe o campo atual (mais novo primeiro). Anima só quando muda.
func atualizar(novo: Array) -> void:
	if novo == campo:
		return
	var mudou_primeiro := novo.size() > 0 and (campo.is_empty() or novo != campo)
	campo = novo.duplicate()
	if mudou_primeiro:
		var t := create_tween().set_parallel()
		t.tween_property(self, "_giro", 0.0, 0.45).from(-120.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(self, "_brilho", 0.0, 0.8).from(1.0)
	_atualizar_rotulo()


func _atualizar_rotulo() -> void:
	var conta := {}
	for el in campo:
		if el != "":
			conta[el] = conta.get(el, 0) + 1
	var melhor := ""
	for el in conta:
		if melhor == "" or conta[el] > conta[melhor]:
			melhor = el
	if melhor == "":
		_rotulo.text = "Campo\nneutro"
		_rotulo.add_theme_color_override("font_color", Color("c0c0d0"))
	else:
		_rotulo.text = "Campo\n%s ×%d" % [melhor, conta[melhor]]
		_rotulo.add_theme_color_override("font_color", DadosBatalha.COR_ELEMENTO[melhor].lightened(0.25))


func _draw() -> void:
	var c := Vector2(RAIO + 4, RAIO + 4)
	# mostrador de vidro com aro dourado e as 12 marcas das horas
	draw_circle(c, RAIO, Color(0.02, 0.03, 0.06, 0.70))
	draw_arc(c, RAIO, 0, TAU, 64, BRONZE, 2.0, true)
	draw_arc(c, RAIO - 5, 0, TAU, 64, Color(1, 0.85, 0.45, 0.25), 1.0, true)
	for h in 12:
		var a := TAU * h / 12.0
		var d := Vector2(sin(a), -cos(a))
		draw_line(c + d * (RAIO - 4), c + d * (RAIO - (8 if h % 4 == 0 else 6)), Color(1, 0.85, 0.45, 0.6), 1.5, true)
	# ponteiro apontando para a gema mais nova (em cima)
	draw_line(c, c + Vector2(0, -RAIO * 0.42), Color(1, 0.9, 0.6, 0.9), 2.5, true)
	draw_circle(c, 3.5, BRONZE)
	# três gemas: 0 em cima (mais nova), 1 e 2 seguindo no sentido do relógio
	for i in 3:
		var el: String = campo[i] if i < campo.size() else ""
		var a := deg_to_rad(_giro + 120.0 * i)
		var p := c + Vector2(sin(a), -cos(a)) * (RAIO - RAIO_GEMA - 4)
		var r := RAIO_GEMA * (1.0 + (0.25 * _brilho if i == 0 else 0.0))
		if el == "":
			draw_circle(p, r, VAZIO)
			draw_arc(p, r, 0, TAU, 32, Color(1, 1, 1, 0.18), 1.0, true)
			continue
		var cor: Color = DadosBatalha.COR_ELEMENTO[el]
		var pulso := 0.5 + 0.5 * sin(_tempo * 3.0 + i)
		draw_circle(p, r + 4, Color(cor.r, cor.g, cor.b, 0.18 + 0.12 * pulso))   # brilho
		draw_circle(p, r, cor.darkened(0.25))
		draw_circle(p + Vector2(0, 1.5), r * 0.72, cor)
		draw_circle(p + Vector2(-r * 0.32, -r * 0.35), r * 0.28, Color(1, 1, 1, 0.75))   # reflexo
		draw_arc(p, r, 0, TAU, 32, Color(1, 1, 1, 0.55), 1.2, true)
