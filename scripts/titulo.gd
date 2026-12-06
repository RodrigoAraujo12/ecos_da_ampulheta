extends Control
## Tela de título: Novo jogo / Continuar.
## Setas (ou W/S) escolhem, Z/Enter/Espaço confirma.

const FUNDO := "res://assets/cenarios/passagem_farol_nova.png"

var _opcoes: Array[Label] = []
var _acoes: Array[String] = []
var _escolha := 0
var _travado := false


func _ready() -> void:
	Som.musica("titulo")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := TextureRect.new()
	fundo.texture = load(FUNDO)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fundo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fundo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(fundo)
	var sombra := ColorRect.new()
	sombra.color = Color(0.02, 0.03, 0.08, 0.55)
	sombra.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(sombra)

	var coluna := VBoxContainer.new()
	coluna.set_anchors_preset(Control.PRESET_CENTER)
	coluna.grow_horizontal = Control.GROW_DIRECTION_BOTH
	coluna.grow_vertical = Control.GROW_DIRECTION_BOTH
	coluna.alignment = BoxContainer.ALIGNMENT_CENTER
	coluna.add_theme_constant_override("separation", 14)
	add_child(coluna)

	coluna.add_child(_texto("Ecos da Ampulheta", 72, Color("ffd85c")))
	coluna.add_child(_texto("um RPG de turno", 24, Color("c9d6ff")))
	var espaco := Control.new()
	espaco.custom_minimum_size = Vector2(0, 40)
	coluna.add_child(espaco)

	var save := Jogo.ler_save()
	if not save.is_empty():
		var lugar := str(save.get("lugar", ""))
		_adicionar(coluna, "Continuar" + ("  (%s)" % lugar if lugar != "" else ""), "continuar")
	_adicionar(coluna, "Novo jogo", "novo")
	_atualizar()
	Jogo.clarear()


func _texto(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l


func _adicionar(coluna: VBoxContainer, texto: String, acao: String) -> void:
	var l := _texto(texto, 34, Color.WHITE)
	coluna.add_child(l)
	_opcoes.append(l)
	_acoes.append(acao)


func _atualizar() -> void:
	for i in _opcoes.size():
		var texto := _opcoes[i].text.trim_prefix("▶ ").trim_suffix(" ◀")
		if i == _escolha:
			_opcoes[i].text = "▶ " + texto + " ◀"
			_opcoes[i].add_theme_color_override("font_color", Color("ffd85c"))
		else:
			_opcoes[i].text = texto
			_opcoes[i].add_theme_color_override("font_color", Color.WHITE)


func _process(_delta: float) -> void:
	if _travado or Jogo.em_transicao:
		return
	if Input.is_action_just_pressed("mover_cima"):
		_escolha = wrapi(_escolha - 1, 0, _opcoes.size())
		_atualizar()
	elif Input.is_action_just_pressed("mover_baixo"):
		_escolha = wrapi(_escolha + 1, 0, _opcoes.size())
		_atualizar()
	elif Input.is_action_just_pressed("interagir"):
		_travado = true
		if _acoes[_escolha] == "continuar":
			if not Jogo.carregar():
				Jogo.mostrar_aviso("O save não pôde ser lido.")
				_travado = false
		else:
			Jogo.novo_jogo()
