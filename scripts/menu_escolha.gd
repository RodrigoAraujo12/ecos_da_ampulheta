class_name MenuEscolha
extends CanvasLayer
## Caixa de escolha (setas + Z) no estilo "vidro escuro" das caixas de diálogo.
## Uso:  var i: int = await MenuEscolha.escolher(self, "Responder:", ["Opção A", "Opção B"])
## Retorna o índice escolhido.

signal escolhido(indice: int)

var _opcoes: Array = []
var _linhas: Array[Label] = []
var _i := 0
var _pronto := false


static func escolher(pai: Node, titulo: String, opcoes: Array) -> int:
	var m := MenuEscolha.new()
	m._opcoes = opcoes
	m.layer = 86
	m.process_mode = Node.PROCESS_MODE_ALWAYS
	pai.add_child(m)
	m._montar(titulo)
	var i: int = await m.escolhido
	m.queue_free()
	return i


func _montar(titulo: String) -> void:
	var caixa := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.02, 0.03, 0.06, 0.82)
	s.border_color = Color(1.0, 0.85, 0.45, 0.55)
	s.set_border_width_all(1)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(18)
	caixa.add_theme_stylebox_override("panel", s)
	caixa.position = Vector2(300, 150)
	caixa.custom_minimum_size = Vector2(680, 0)
	add_child(caixa)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	caixa.add_child(col)
	var t := Label.new()
	t.text = titulo
	t.add_theme_color_override("font_color", Color("ffd85c"))
	t.add_theme_font_size_override("font_size", 24)
	col.add_child(t)
	for o in _opcoes:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 22)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(640, 0)
		col.add_child(l)
		_linhas.append(l)
	_desenhar()
	# espera soltar o Z da última fala, para não escolher sem querer
	await get_tree().create_timer(0.25).timeout
	_pronto = true


func _desenhar() -> void:
	for k in _linhas.size():
		_linhas[k].text = ("▶ " if k == _i else "   ") + String(_opcoes[k])
		_linhas[k].add_theme_color_override("font_color", Color("ffd85c") if k == _i else Color.WHITE)


func _process(_delta: float) -> void:
	if not _pronto:
		return
	if Input.is_action_just_pressed("mover_cima"):
		_i = wrapi(_i - 1, 0, _opcoes.size())
		Som.efeito("cursor")
		_desenhar()
	elif Input.is_action_just_pressed("mover_baixo"):
		_i = wrapi(_i + 1, 0, _opcoes.size())
		Som.efeito("cursor")
		_desenhar()
	elif Input.is_action_just_pressed("interagir"):
		_pronto = false
		Som.efeito("confirmar")
		escolhido.emit(_i)
