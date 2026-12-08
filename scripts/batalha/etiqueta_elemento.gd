class_name EtiquetaElemento
extends Node2D
## Gema colorida com o nome do elemento, embaixo de cada lutador da batalha
## (e, sem texto, ao lado do nome do herói no painel de baixo).

var elemento := ""
var com_texto := true
var _tempo := 0.0


static func criar(p_elemento: String, p_com_texto := true) -> EtiquetaElemento:
	var e := EtiquetaElemento.new()
	e.elemento = p_elemento
	e.com_texto = p_com_texto
	e.z_index = 20
	return e


func _ready() -> void:
	if com_texto and elemento != "":
		var l := Label.new()
		l.text = elemento
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_color_override("font_color", _cor().lightened(0.3))
		l.add_theme_color_override("font_outline_color", Color.BLACK)
		l.add_theme_constant_override("outline_size", 5)
		l.position = Vector2(12, -13)
		add_child(l)


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


func _cor() -> Color:
	return DadosBatalha.COR_ELEMENTO.get(elemento, DadosBatalha.COR_ELEMENTO[""])


func _draw() -> void:
	if elemento == "":
		return
	var cor := _cor()
	var r := 8.0
	draw_circle(Vector2.ZERO, r + 3.0, Color(cor.r, cor.g, cor.b, 0.2 + 0.1 * sin(_tempo * 3.0)))
	draw_circle(Vector2.ZERO, r, cor.darkened(0.3))
	draw_circle(Vector2(0, 1), r * 0.72, cor)
	draw_circle(Vector2(-2.5, -2.8), r * 0.28, Color(1, 1, 1, 0.8))
	draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(1, 1, 1, 0.6), 1.0, true)
