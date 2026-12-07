extends Control
## Tela de título (vem depois da abertura, abertura.gd).
## Primeiro mostra "Aperte Z para começar"; depois o menu: Continuar / Novo jogo / Configurações.
## Setas (ou WASD) escolhem, Z/Enter/Espaço confirma.

## Arte de capa (montada a partir das fichas dos personagens, no estilo da capa de Chrono Cross).
## Já tem o logo desenhado; aqui só entra o menu, numa linha embaixo dele.
const FUNDO := "res://assets/titulo/arte_titulo.png"
const COR_TEXTO := Color("18225a")
const COR_ESCOLHA := Color("c0851a")

var _opcoes: Array[Label] = []
var _acoes: Array[String] = []
var _escolha := 0
var _travado := false
var _esperando_z := true
var _aperte: Label
var _tempo := 0.0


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

	# menu: uma linha centralizada na faixa branca, embaixo do logo
	var linha := HBoxContainer.new()
	linha.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	linha.grow_horizontal = Control.GROW_DIRECTION_BOTH
	linha.grow_vertical = Control.GROW_DIRECTION_BEGIN
	linha.offset_bottom = -26
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 56)
	add_child(linha)

	var save := Jogo.ler_save()
	if not save.is_empty():
		var lugar := str(save.get("lugar", ""))
		_adicionar(linha, "Continuar" + ("  (%s)" % lugar if lugar != "" else ""), "continuar")
	_adicionar(linha, "Novo jogo", "novo")
	_adicionar(linha, "Configurações", "config")
	_atualizar()
	_aperte = _texto("Aperte Z para começar", 28, COR_TEXTO)
	linha.add_child(_aperte)
	for l in _opcoes:
		l.visible = false
	var dica := _texto("F1: configurações e teclas", 15, Color("6a7090"))
	dica.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	dica.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dica.offset_right = -16
	dica.offset_bottom = -6
	add_child(dica)
	Jogo.clarear()


func _texto(texto: String, tamanho: int, cor: Color) -> Label:
	var l := Label.new()
	l.text = texto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.WHITE)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _adicionar(linha: HBoxContainer, texto: String, acao: String) -> void:
	var l := _texto(texto, 28, COR_TEXTO)
	linha.add_child(l)
	_opcoes.append(l)
	_acoes.append(acao)


func _atualizar() -> void:
	for i in _opcoes.size():
		var texto := _opcoes[i].text.trim_prefix("▶ ").trim_suffix(" ◀")
		if i == _escolha:
			_opcoes[i].text = "▶ " + texto + " ◀"
			_opcoes[i].add_theme_color_override("font_color", COR_ESCOLHA)
		else:
			_opcoes[i].text = texto
			_opcoes[i].add_theme_color_override("font_color", COR_TEXTO)


func _process(delta: float) -> void:
	_tempo += delta
	if _aperte:
		_aperte.modulate.a = 0.45 + 0.55 * absf(sin(_tempo * 2.2))
	if _travado or Jogo.em_transicao or Jogo.config_aberta:
		return
	if _esperando_z:
		if Input.is_action_just_pressed("interagir"):
			Som.efeito("confirmar", -4.0, 0.0)
			_esperando_z = false
			_aperte.queue_free()
			_aperte = null
			for l in _opcoes:
				l.visible = true
		return
	if Input.is_action_just_pressed("mover_cima") or Input.is_action_just_pressed("mover_esquerda"):
		_escolha = wrapi(_escolha - 1, 0, _opcoes.size())
		_atualizar()
	elif Input.is_action_just_pressed("mover_baixo") or Input.is_action_just_pressed("mover_direita"):
		_escolha = wrapi(_escolha + 1, 0, _opcoes.size())
		_atualizar()
	elif Input.is_action_just_pressed("interagir"):
		_travado = true
		if _acoes[_escolha] == "config":
			await Jogo.abrir_configuracoes()
			_travado = false
		elif _acoes[_escolha] == "continuar":
			if not Jogo.carregar():
				Jogo.mostrar_aviso("O save não pôde ser lido.")
				_travado = false
		else:
			Jogo.novo_jogo()
