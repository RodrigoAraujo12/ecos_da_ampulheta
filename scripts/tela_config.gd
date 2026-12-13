class_name TelaConfig
extends CanvasLayer
## Tela de configurações: volume da música e dos efeitos, brilho, tela cheia,
## os atalhos de trapaça (F2, F3, F4) e a tabela de teclas.
## Abre com F1 em qualquer lugar, ou pela opção "Configurações" do título.
## Criada por Jogo.abrir_configuracoes(); avisa pelo sinal `fechou`.
## As mudanças valem na hora e ficam gravadas em user://config.cfg.

signal fechou

const COR_JANELA := Color("1b2a6b")
const COR_BORDA := Color("e8e8f0")
const COR_DESTAQUE := Color("ffd85c")
const COR_SECAO := Color("9ad0ff")

## Cada linha da lista. tipo: "volume" (0 a 100), "brilho" (50 a 150),
## "sim_nao", "trapaca", "botao" ou "secao" (só um título, o cursor pula).
const LINHAS := [
	{"tipo": "secao", "rotulo": "Som e imagem"},
	{"tipo": "volume", "id": "musica", "rotulo": "Música"},
	{"tipo": "volume", "id": "efeitos", "rotulo": "Efeitos sonoros"},
	{"tipo": "brilho", "id": "brilho", "rotulo": "Brilho"},
	{"tipo": "sim_nao", "id": "tela_cheia", "rotulo": "Tela cheia"},
	{"tipo": "secao", "rotulo": "Atalhos (trapaças)"},
	{"tipo": "trapaca", "id": "rapido", "rotulo": "F2   Velocidade 2x"},
	{"tipo": "trapaca", "id": "furtivo", "rotulo": "F3   Monstros não veem o Ren"},
	{"tipo": "trapaca", "id": "invencivel", "rotulo": "F4   Sem dano, recursos infinitos"},
	{"tipo": "secao", "rotulo": ""},
	{"tipo": "botao", "id": "padrao", "rotulo": "Restaurar o padrão"},
	{"tipo": "botao", "id": "voltar", "rotulo": "Voltar"},
]

const TECLAS := [
	["Andar", "Setas ou WASD", "Direcional"],
	["Confirmar / falar", "Z, Enter, Espaço", "A"],
	["Cancelar / voltar", "X ou Esc", "B"],
	["Menu da equipe", "I ou Tab", "Y"],
	["Configurações", "F1", "-"],
	["Velocidade 2x", "F2", "-"],
	["Monstros não veem", "F3", "-"],
	["Sem dano, infinito", "F4", "-"],
	["Teste: ir para um ponto", "F5", "-"],
]

var _indice := 1
var _rotulos: Array[Label] = []
var _valores: Array = []       # Label ou HBoxContainer (barra + número) de cada linha
var _dica: Label
var _quadro_abriu := 0
var _trapacas_vistas := ""


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_quadro_abriu = Engine.get_process_frames()
	_montar()
	_atualizar()


# ======================================================================= entrada

func _process(_delta: float) -> void:
	# F2, F3 ou F4 apertados com a tela aberta: atualiza as linhas das trapaças
	if str(Jogo.trapacas) != _trapacas_vistas:
		_atualizar()
	if Engine.get_process_frames() - _quadro_abriu < 2:
		return
	if Input.is_action_just_pressed("mover_cima"):
		_mover(-1)
	elif Input.is_action_just_pressed("mover_baixo"):
		_mover(1)
	elif Input.is_action_just_pressed("mover_esquerda"):
		_mudar(-1)
	elif Input.is_action_just_pressed("mover_direita"):
		_mudar(1)
	elif Input.is_action_just_pressed("interagir"):
		_confirmar()
	elif Input.is_action_just_pressed("cancelar"):
		Som.efeito("cancelar", -6.0, 0.0)
		_fechar()


func _mover(passo: int) -> void:
	Som.efeito("cursor", -6.0, 0.0)
	_indice = wrapi(_indice + passo, 0, LINHAS.size())
	while LINHAS[_indice]["tipo"] == "secao":
		_indice = wrapi(_indice + passo, 0, LINHAS.size())
	_atualizar()


func _mudar(passo: int) -> void:
	var linha: Dictionary = LINHAS[_indice]
	match linha["tipo"]:
		"volume":
			Jogo.config[linha["id"]] = clampi(int(Jogo.config[linha["id"]]) + passo * 10, 0, 100)
		"brilho":
			Jogo.config["brilho"] = clampi(int(Jogo.config["brilho"]) + passo * 10, 50, 150)
		"sim_nao":
			Jogo.config[linha["id"]] = not Jogo.config[linha["id"]]
		"trapaca":
			Jogo.alternar_trapaca(linha["id"])
			_atualizar()
			return
		_:
			return
	Jogo.aplicar_config()
	Som.efeito("cursor", -6.0, 0.0)
	_atualizar()


func _confirmar() -> void:
	var linha: Dictionary = LINHAS[_indice]
	match linha["tipo"]:
		"sim_nao", "trapaca":
			_mudar(1)
		"botao":
			if linha["id"] == "voltar":
				_fechar()
			elif linha["id"] == "padrao":
				Jogo.config = Jogo.CONFIG_PADRAO.duplicate()
				Jogo.aplicar_config()
				Som.efeito("confirmar", -6.0, 0.0)
				_atualizar()


func _fechar() -> void:
	if not is_processing():
		return
	Som.efeito("confirmar", -6.0, 0.0)
	set_process(false)
	fechou.emit()


# ======================================================================= desenho

func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.0, 0.0, 0.05, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var janela := PanelContainer.new()
	janela.add_theme_stylebox_override("panel", _estilo())
	janela.position = Vector2(70, 50)
	janela.custom_minimum_size = Vector2(1140, 620)
	janela.size = Vector2(1140, 620)
	add_child(janela)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 10)
	janela.add_child(coluna)
	coluna.add_child(_texto("Configurações", 34, COR_DESTAQUE))

	var lados := HBoxContainer.new()
	lados.add_theme_constant_override("separation", 30)
	lados.size_flags_vertical = Control.SIZE_EXPAND_FILL
	coluna.add_child(lados)

	# esquerda: opções
	var lista := VBoxContainer.new()
	lista.custom_minimum_size = Vector2(540, 0)
	lista.add_theme_constant_override("separation", 6)
	lados.add_child(lista)
	for linha: Dictionary in LINHAS:
		var fila := HBoxContainer.new()
		fila.custom_minimum_size = Vector2(0, 34)
		lista.add_child(fila)
		var secao: bool = linha["tipo"] == "secao"
		var r := _texto(linha["rotulo"], 20 if secao else 22, COR_SECAO if secao else Color.WHITE)
		r.custom_minimum_size = Vector2(362 if not secao else 540, 0)
		fila.add_child(r)
		_rotulos.append(r)
		var v: Control = null
		match linha["tipo"]:
			"volume", "brilho":
				var caixa := HBoxContainer.new()
				caixa.add_theme_constant_override("separation", 10)
				caixa.add_child(_barra())
				caixa.add_child(_texto("", 20))
				v = caixa
			"sim_nao", "trapaca":
				v = _texto("", 22)
		if v:
			fila.add_child(v)
		_valores.append(v)

	# direita: teclas
	var direita := VBoxContainer.new()
	direita.add_theme_constant_override("separation", 8)
	lados.add_child(direita)
	direita.add_child(_texto("Teclas e atalhos", 20, COR_SECAO))
	var tabela := GridContainer.new()
	tabela.columns = 3
	tabela.add_theme_constant_override("h_separation", 18)
	tabela.add_theme_constant_override("v_separation", 8)
	direita.add_child(tabela)
	for cab in ["Ação", "Teclado", "Controle"]:
		tabela.add_child(_texto(cab, 18, COR_DESTAQUE))
	for t: Array in TECLAS:
		for i in 3:
			tabela.add_child(_texto(t[i], 17, Color.WHITE if i > 0 else Color("d8dcf0")))
	var nota := _texto("As trapaças valem até fechar o jogo.\nO indicador no canto de cima mostra as ligadas.", 16, Color("a8b0d0"))
	direita.add_child(Control.new())
	direita.add_child(nota)

	_dica = _texto("", 17, Color("c0c8e8"))
	coluna.add_child(_dica)


func _atualizar() -> void:
	_trapacas_vistas = str(Jogo.trapacas)
	for i in LINHAS.size():
		var linha: Dictionary = LINHAS[i]
		if linha["tipo"] == "secao":
			continue
		var marcado := i == _indice
		_rotulos[i].text = ("▶ " if marcado else "   ") + String(linha["rotulo"])
		_rotulos[i].add_theme_color_override("font_color", COR_DESTAQUE if marcado else Color.WHITE)
		var v = _valores[i]
		match linha["tipo"]:
			"volume", "brilho":
				var valor := int(Jogo.config[linha["id"]])
				var barra: ProgressBar = v.get_child(0)
				barra.min_value = 0 if linha["tipo"] == "volume" else 50
				barra.max_value = 100 if linha["tipo"] == "volume" else 150
				barra.value = valor
				(v.get_child(1) as Label).text = "%d%%" % valor
			"sim_nao":
				(v as Label).text = "◀ Sim ▶" if Jogo.config[linha["id"]] else "◀ Não ▶"
			"trapaca":
				var ligado: bool = Jogo.trapacas[linha["id"]]
				(v as Label).text = "◀ Ligado ▶" if ligado else "◀ Desligado ▶"
				(v as Label).add_theme_color_override("font_color", Color("9fffb0") if ligado else Color("c0c0d0"))
	var tipo: String = LINHAS[_indice]["tipo"]
	if tipo in ["volume", "brilho", "sim_nao", "trapaca"]:
		_dica.text = "↑ ↓ escolher     ← → mudar     X ou F1 fechar"
	else:
		_dica.text = "↑ ↓ escolher     Z confirmar     X ou F1 fechar"


func _estilo() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = COR_JANELA
	s.border_color = COR_BORDA
	s.set_border_width_all(3)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(22)
	return s


func _texto(t: String, tam := 22, cor := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("0a0f2a"))
	l.add_theme_constant_override("outline_size", 5)
	return l


func _barra() -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(150, 14)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("0a0f2a")
	fundo.set_corner_radius_all(3)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = COR_DESTAQUE
	cheio.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", fundo)
	b.add_theme_stylebox_override("fill", cheio)
	return b
