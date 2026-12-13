class_name TelaTeste
extends CanvasLayer
## Menu de TESTE (tecla F5): pula para qualquer ponto da história já com as missões
## anteriores marcadas como feitas. Serve só para testar mapas e cenas sem jogar tudo
## do zero. Cada ponto zera o jogo e marca as flags de tudo que vem antes dele.
## Criada por Jogo.abrir_teste(); avisa pelo sinal `fechou` (com o índice escolhido ou -1).

signal fechou(escolha: int)

const COR_JANELA := Color("1b2a6b")
const COR_BORDA := Color("e8e8f0")
const COR_DESTAQUE := Color("ffd85c")
const COR_SECAO := Color("9ad0ff")

## Pontos da história, em ordem. "flags" são só as NOVAS de cada ponto (as anteriores
## entram junto). "fora" = quem está fora da equipe; "nivel" = nível mínimo dos heróis.
const PONTOS := [
	{"secao": "Prólogo"},
	{"nome": "Farol (começo do jogo)", "cena": "farol_interior", "spawn": "inicio", "nivel": 1,
		"flags": []},
	{"nome": "Praça Maré-Alta (luta da Iara)", "cena": "praca_mare_alta", "spawn": "de_farol", "nivel": 1,
		"flags": ["prologo_inicio", "farol_sacada_aberta", "farol_topo_visto", "estrada_moinhos_livre"]},
	{"nome": "Torre do relógio", "cena": "torre_interior", "spawn": "da_praca", "nivel": 2,
		"flags": ["prologo_luta_praca", "lara_na_equipe"]},
	{"secao": "Ato I, Parte 1"},
	{"nome": "Chegada às Coroas", "cena": "coroas_mare_alta", "spawn": "chegada", "nivel": 3,
		"flags": ["prologo_torre_entrada", "encapuzado_torre_1", "encapuzado_torre_2",
			"caranguejo_torre_1", "caranguejo_torre_2", "prologo_completo"]},
	{"nome": "Ponte de Brann (Tobias)", "cena": "coroas_ponte", "spawn": "de_mare", "nivel": 3,
		"flags": ["ato1_chegada"]},
	{"nome": "Catedral, nave", "cena": "coroas_nave", "spawn": "da_porta", "nivel": 5,
		"flags": ["ato1_ponte", "tobias_na_equipe", "ato1_vaerin_patrulha", "ato1_morcego_ponte",
			"ato1_planalto", "ato1_porta_livre"]},
	{"nome": "Cripta (Abade e Pêndulo)", "cena": "coroas_cripta", "spawn": "da_escada", "nivel": 6,
		"flags": ["ato1_nave", "ato1_altar", "ato1_oco_nave_e", "ato1_oco_nave_d", "ato1_morcegos_nave",
			"ato1_sinos", "ato1_sinos_resolvido"]},
	{"nome": "Fogueira no Planalto Real", "cena": "planalto_real", "spawn": "fenda", "nivel": 7,
		"flags": ["ato1_cripta", "ato1_abade_vencido"]},
	{"secao": "Ato I, Parte 2"},
	{"nome": "Julgamento em Vellmor", "cena": "castelo_trono", "spawn": "julgamento", "nivel": 7,
		"flags": ["ato1_fogueira", "ato1_parte1_fim"]},
	{"nome": "Prisão (cela)", "cena": "vellmor_prisao", "spawn": "cela", "nivel": 7,
		"flags": ["ato1_julgamento"], "votos": 4},
	{"nome": "Maré-Alta congelada (Futuro)", "cena": "futuro_mare_alta", "spawn": "fenda", "nivel": 8,
		"flags": ["ato1_cela", "ato1_guarita", "ato1_gabinete", "ato1_fenda_instavel",
			"prisao_guarda_e", "prisao_guarda_d", "prisao_guarda_b"]},
	{"nome": "Domo Abrigo (Kiro)", "cena": "futuro_domo", "spawn": "entrada", "nivel": 8,
		"flags": ["ato1_futuro", "futuro_torre_livre"], "tirar": ["ato1_fenda_instavel"], "fora": ["tobias"]},
	{"nome": "Volta às Coroas (acampamento)", "cena": "coroas_ponte", "spawn": "fenda_volta", "nivel": 9,
		"flags": ["ato1_domo", "kiro_na_equipe", "ato1_gravacao"], "fora": ["tobias"]},
	{"nome": "Floresta dos Ninhos", "cena": "coroas_floresta", "spawn": "da_ponte", "nivel": 9,
		"flags": ["ato1_volta_coroas", "ato1_acampamento", "ato1_oeste_livre"], "fora": ["tobias"]},
	{"nome": "Ninho-Mãe (Rainha Hoela)", "cena": "coroas_ninho_mae", "spawn": "entrada", "nivel": 10,
		"flags": ["ato1_floresta", "floresta_alavanca_1", "floresta_alavanca_2", "ato1_floresta_presos"],
		"fora": ["tobias"]},
	{"nome": "Cais Entre Horas (fim do Ato I)", "cena": "cais_entre_horas", "spawn": "chegada", "nivel": 11,
		"flags": ["ato1_ninho", "ato1_hoela_prova", "ato1_abade_2", "ato1_tregua"], "fora": []},
]

var _indice := 1
var _rotulos: Array[Label] = []
var _quadro_abriu := 0


func _ready() -> void:
	layer = 110
	process_mode = Node.PROCESS_MODE_ALWAYS
	_quadro_abriu = Engine.get_process_frames()
	_montar()
	_atualizar()


## Zera o jogo e deixa tudo como se o jogador tivesse acabado de chegar ao ponto `i`.
static func aplicar(i: int) -> void:
	var flags := {}
	var fora: Array = []
	var votos := 0
	for k in i + 1:
		var p: Dictionary = PONTOS[k]
		if p.has("secao"):
			continue
		for f in p["flags"]:
			flags[f] = true
		for f in p.get("tirar", []):
			flags.erase(f)
		if p.has("fora"):
			fora = (p["fora"] as Array).duplicate()
		votos = int(p.get("votos", votos))
	if not fora.is_empty():
		flags["fora_da_equipe"] = fora
	if votos > 0:
		flags["julgamento_votos"] = votos
	Jogo.flags = flags
	Jogo.grupo = Jogo.GRUPO_INICIAL.duplicate(true)
	var nivel := int(PONTOS[i]["nivel"])
	for id in Jogo.grupo.keys():
		Jogo.grupo[id]["nivel"] = maxi(int(Jogo.grupo[id]["nivel"]), nivel)
	Jogo.itens = Jogo.ITENS_INICIAIS.duplicate(true)
	Jogo.itens["tonico"] = 8
	Jogo.itens["eter"] = 4
	Jogo.ouro = 300
	Jogo.equipamento = Jogo.EQUIP_INICIAL.duplicate(true)
	Jogo.cristais_equipados = {}
	Jogo.ativos = []
	Jogo.posicao_ao_carregar = Vector2.INF
	Jogo.em_transicao = false
	Jogo.trocar_cenario("res://cenas/cenarios/%s.tscn" % PONTOS[i]["cena"], PONTOS[i]["spawn"])


func _process(_delta: float) -> void:
	if Engine.get_process_frames() - _quadro_abriu < 2:
		return
	if Input.is_action_just_pressed("mover_cima"):
		_mover(-1)
	elif Input.is_action_just_pressed("mover_baixo"):
		_mover(1)
	elif Input.is_action_just_pressed("interagir"):
		_fechar(_indice)
	elif Input.is_action_just_pressed("cancelar"):
		_fechar(-1)


func _mover(passo: int) -> void:
	Som.efeito("cursor", -6.0, 0.0)
	_indice = wrapi(_indice + passo, 0, PONTOS.size())
	while PONTOS[_indice].has("secao"):
		_indice = wrapi(_indice + passo, 0, PONTOS.size())
	_atualizar()


func _fechar(escolha: int) -> void:
	if not is_processing():
		return
	Som.efeito("confirmar", -6.0, 0.0)
	set_process(false)
	fechou.emit(escolha)


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	var centro := CenterContainer.new()
	centro.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centro)
	var painel := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = COR_JANELA
	s.border_color = COR_BORDA
	s.set_border_width_all(3)
	s.set_corner_radius_all(8)
	s.set_content_margin_all(18)
	painel.add_theme_stylebox_override("panel", s)
	centro.add_child(painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 1)
	painel.add_child(col)
	col.add_child(_texto("TESTE: ir para um ponto da história", 22, COR_DESTAQUE))
	col.add_child(_texto("O progresso atual é trocado. Não salve por cima do seu jogo de verdade.", 14, COR_SECAO))
	for p in PONTOS:
		var l: Label
		if p.has("secao"):
			l = _texto(p["secao"], 15, COR_SECAO)
		else:
			l = _texto(p["nome"], 17)
		col.add_child(l)
		_rotulos.append(l)
	col.add_child(_texto("Z/Enter: ir     X/Esc: voltar", 14, COR_SECAO))


func _atualizar() -> void:
	for k in _rotulos.size():
		if PONTOS[k].has("secao"):
			continue
		var ativo := k == _indice
		_rotulos[k].text = ("▶ " if ativo else "   ") + str(PONTOS[k]["nome"])
		_rotulos[k].add_theme_color_override("font_color", COR_DESTAQUE if ativo else Color.WHITE)


func _texto(t: String, tam := 22, cor := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("0a0f2a"))
	l.add_theme_constant_override("outline_size", 5)
	return l
