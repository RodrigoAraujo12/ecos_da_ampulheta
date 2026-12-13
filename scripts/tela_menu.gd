class_name TelaMenu
extends CanvasLayer
## Menu da equipe (tecla I, Tab ou botão Y), no estilo do menu de Chrono Cross.
## - à esquerda: os 3 da equipe (nível, PV, PM);
## - no meio: a arte de corpo inteiro de quem está escolhido (← → troca);
## - à direita: Itens, Equipamento, Status, Itens-chave, Configurações, Fechar;
## - embaixo: a descrição do que está marcado, o ouro, o tempo de jogo e o lugar.
## Criada por Jogo.abrir_menu(), que pausa o jogo; avisa pelo sinal `fechou`.
## Não tem tela de alocar poderes: as técnicas vêm sozinhas ao subir de nível (Status mostra).

signal fechou

## Interface em "vidro escuro" (escolha do usuário, 08/12): janela preta transparente e borda dourada fina.
const COR_JANELA := Color(0.02, 0.03, 0.06, 0.70)
const COR_BORDA := Color(1.0, 0.85, 0.45, 0.55)
const COR_DESTAQUE := Color("ffd85c")
const COR_SECAO := Color("9ad0ff")
const COR_FRACO := Color("a8b0d0")
const COR_BOM := Color("9fffb0")
const COR_RUIM := Color("ff9a9a")
const COR_PV := Color("6fe08a")
const COR_PM := Color("6fb6ff")

const ARTE := "res://assets/menu/%s.png"   # corpo inteiro (recortes das fichas)
const MAX_LINHAS := 10                     # linhas de itens que cabem na janela da direita

const COMANDOS := [
	{"id": "itens", "texto": "Itens", "dica": "Usar consumíveis fora da luta e ver a bolsa."},
	{"id": "equip", "texto": "Equipamento", "dica": "Trocar arma, armadura, capacete e acessório."},
	{"id": "cristais", "texto": "Cristais", "dica": "Equipar cristais de técnica. O nível define quantos cabem."},
	{"id": "status", "texto": "Status", "dica": "Atributos, experiência e técnicas."},
	{"id": "grupo", "texto": "Grupo", "dica": "Escolher quem luta ao lado do Ren (no máximo 3 no grupo). Quem fica na reserva ganha metade da experiência."},
	{"id": "chave", "texto": "Itens-chave", "dica": "Objetos importantes da história."},
	{"id": "config", "texto": "Configurações", "dica": "Volume, brilho, tela cheia e teclas (F1)."},
	{"id": "fechar", "texto": "Fechar", "dica": "Voltar ao jogo (I ou X também fecham)."},
]
## Atributos mostrados em Status e na comparação do equipamento (chave da ficha, nome).
const ATRIBUTOS := [
	["ataque", "Ataque"], ["forca", "Força"], ["magia", "Magia"], ["defesa", "Defesa"],
	["resistencia", "Resistência"], ["velocidade", "Velocidade"], ["sorte", "Sorte"],
	["precisao", "Precisão"], ["evasao", "Evasão"],
]

var _equipe: Array = []          # ids dos heróis ("ren", "lara", "tobias")
var _heroi := 0                  # índice do herói escolhido
var _modo := "comandos"          # comandos, itens, alvo, chave, equip, equip_lista, cristais, cristal_lista, status
var _cursor := 0                 # posição na lista do modo atual
var _cursor_comando := 0
var _cursor_parte := 0
var _cursor_vaga := 0
var _lista: Array = []           # linhas da lista do modo atual
var _item_escolhido := ""
var _quadro := 0

var _cartoes: Array = []         # {painel, nome, nivel, pv, pv_txt, pm, pm_txt}
var _arte: TextureRect
var _esquerda: VBoxContainer
var _arte_nome: Label
var _arte_info: Label
var _direita: VBoxContainer
var _direita_titulo: Label
var _dica: Label
var _ouro: Label
var _tempo_txt: Label
var _lugar: Label
var _aviso: Label


func _ready() -> void:
	layer = 105
	process_mode = Node.PROCESS_MODE_ALWAYS
	_equipe = _quem_mostrar()
	_quadro = Engine.get_process_frames()
	Som.efeito("cursor", -4.0, 0.0)
	_montar()
	_desenhar_tudo()


# ======================================================================= entrada

func _process(_delta: float) -> void:
	_tempo_txt.text = "Tempo   %s" % _formatar_tempo(Jogo.tempo_jogo)
	if Jogo.config_aberta or Engine.get_process_frames() - _quadro < 2:
		return
	var cima := Input.is_action_just_pressed("mover_cima")
	var baixo := Input.is_action_just_pressed("mover_baixo")
	var esq := Input.is_action_just_pressed("mover_esquerda")
	var dir := Input.is_action_just_pressed("mover_direita")
	var ok := Input.is_action_just_pressed("interagir")
	var volta := Input.is_action_just_pressed("cancelar")
	var menu := Input.is_action_just_pressed("menu")

	if menu:
		_fechar()
		return
	if (esq or dir) and _modo in ["comandos", "equip", "cristais", "status", "itens", "chave"]:
		_trocar_heroi(-1 if esq else 1)
		return
	if cima or baixo:
		_mover(-1 if cima else 1)
	elif ok:
		_confirmar()
	elif volta:
		Som.efeito("cancelar", -6.0, 0.0)
		_voltar()


func _trocar_heroi(passo: int) -> void:
	if _equipe.size() < 2:
		return
	Som.efeito("cursor", -6.0, 0.0)
	_heroi = wrapi(_heroi + passo, 0, _equipe.size())
	_desenhar_tudo()


func _mover(passo: int) -> void:
	var total := 0
	match _modo:
		"comandos":
			total = COMANDOS.size()
		"alvo":
			total = _equipe.size()
		"equip":
			total = DadosBatalha.PARTES_EQUIP.size()
		"cristais":
			total = Jogo.cristais_de(_equipe[_heroi]).size()
		_:
			total = _lista.size()
	if total == 0:
		return
	Som.efeito("cursor", -6.0, 0.0)
	_cursor = wrapi(_cursor + passo, 0, total)
	if _modo == "alvo":
		_heroi = _cursor
	_desenhar_tudo()


func _confirmar() -> void:
	match _modo:
		"comandos":
			_cursor_comando = _cursor
			var id: String = COMANDOS[_cursor]["id"]
			Som.efeito("confirmar", -6.0, 0.0)
			match id:
				"fechar":
					_fechar()
				"config":
					await Jogo.abrir_configuracoes()
				"equip":
					_ir("equip", 0)
				"cristais":
					_ir("cristais", 0)
				"grupo":
					await _abrir_grupo()
				_:
					_ir(id, 0)
		"itens":
			if _lista.is_empty():
				return
			var linha: Dictionary = _lista[_cursor]
			if linha.get("usavel", false):
				Som.efeito("confirmar", -6.0, 0.0)
				_item_escolhido = linha["id"]
				_ir("alvo", _heroi)
			else:
				_avisar(linha.get("porque", "Esse não se usa assim."))
		"alvo":
			_usar_item(_equipe[_cursor])
		"equip":
			Som.efeito("confirmar", -6.0, 0.0)
			_cursor_parte = _cursor
			_ir("equip_lista", 0)
		"equip_lista":
			var linha: Dictionary = _lista[_cursor]
			var parte: String = DadosBatalha.PARTES_EQUIP[_cursor_parte]
			Jogo.equipar(_equipe[_heroi], parte, linha["id"])
			Som.efeito("confirmar", -4.0, 0.0)
			_avisar("%s: %s" % [DadosBatalha.NOME_PARTE[parte], linha["texto"]] if linha["id"] != "" \
				else "%s: nada" % DadosBatalha.NOME_PARTE[parte])
			_ir("equip", _cursor_parte)
		"cristais":
			Som.efeito("confirmar", -6.0, 0.0)
			_cursor_vaga = _cursor
			_ir("cristal_lista", 0)
		"cristal_lista":
			var linha: Dictionary = _lista[_cursor]
			Jogo.equipar_cristal(_equipe[_heroi], _cursor_vaga, linha["id"])
			Som.efeito("confirmar", -4.0, 0.0)
			_avisar("Vaga %d: %s" % [_cursor_vaga + 1, DadosBatalha.nome_item(linha["id"]) if linha["id"] != "" else "vazia"])
			_ir("cristais", _cursor_vaga)


func _voltar() -> void:
	Som.efeito("cursor", -6.0, 0.0)
	match _modo:
		"comandos":
			_fechar()
		"alvo":
			_ir("itens", _indice_do_item(_item_escolhido))
		"equip_lista":
			_ir("equip", _cursor_parte)
		"cristal_lista":
			_ir("cristais", _cursor_vaga)
		_:
			_ir("comandos", _cursor_comando)


func _ir(modo: String, cursor: int) -> void:
	_modo = modo
	_cursor = cursor
	_desenhar_tudo()


func _fechar() -> void:
	if not is_processing():
		return
	Som.efeito("confirmar", -6.0, 0.0)
	set_process(false)
	fechou.emit()


# ======================================================================= regras

## O grupo ativo primeiro (até 3) e depois a reserva: todos podem trocar equipamento e cristais.
func _quem_mostrar() -> Array:
	return Jogo.equipe_ativa() + Jogo.reserva()


func _na_reserva(id: String) -> bool:
	return not Jogo.equipe_ativa().has(id)


## Abre a tela de formação do grupo (estilo Chrono Cross) e refaz os cartões na volta.
func _abrir_grupo() -> void:
	set_process(false)
	visible = false
	var tela := TelaGrupo.new()
	get_parent().add_child(tela)
	await tela.fechou
	tela.queue_free()
	visible = true
	_equipe = _quem_mostrar()
	_heroi = clampi(_heroi, 0, _equipe.size() - 1)
	for c in _cartoes:
		(c["painel"] as Control).queue_free()
	_cartoes.clear()
	for id in _equipe:
		_esquerda.add_child(_cartao(id))
	_quadro = Engine.get_process_frames()
	set_process(true)
	_desenhar_tudo()


func _dados(id: String) -> Dictionary:
	return Jogo.dados_heroi(id)


func _ficha(id: String, equip = null) -> Dictionary:
	return DadosBatalha.ficha_heroi(id, int(_dados(id).get("nivel", 1)), equip)


## PV e PM de agora (no save, -1 quer dizer cheio).
func _pv(id: String) -> Array:
	var f := _ficha(id)
	var d := _dados(id)
	var pv := int(d.get("pv", -1))
	var pm := int(d.get("pm", -1))
	return [int(f["pv"]) if pv < 0 else mini(pv, int(f["pv"])), int(f["pv"]),
		int(f["pm"]) if pm < 0 else mini(pm, int(f["pm"])), int(f["pm"])]


func _usar_item(id_heroi: String) -> void:
	var item: Dictionary = DadosBatalha.ITENS[_item_escolhido]
	var v := _pv(id_heroi)
	var d := _dados(id_heroi)
	var nome: String = DadosBatalha.HEROIS[id_heroi]["nome"]
	var cura_pv := int(item.get("cura_pv", 0))
	var cura_pm := int(item.get("cura_pm", 0))
	if (cura_pv == 0 or v[0] >= v[1]) and (cura_pm == 0 or v[2] >= v[3]):
		_avisar("%s já está cheio." % nome)
		return
	if cura_pv > 0:
		var novo := mini(v[1], v[0] + cura_pv)
		d["pv"] = -1 if novo >= v[1] else novo
	if cura_pm > 0:
		var novo := mini(v[3], v[2] + cura_pm)
		d["pm"] = -1 if novo >= v[3] else novo
	if not Jogo.trapacas["invencivel"]:
		Jogo.itens[_item_escolhido] = int(Jogo.itens.get(_item_escolhido, 0)) - 1
		if int(Jogo.itens[_item_escolhido]) <= 0:
			Jogo.itens.erase(_item_escolhido)
	Som.efeito("cura")
	_avisar("%s usou %s." % [nome, item["nome"]])
	if int(Jogo.itens.get(_item_escolhido, 0)) <= 0:
		_ir("itens", 0)
	else:
		_desenhar_tudo()


func _indice_do_item(id: String) -> int:
	for i in _lista.size():
		if _lista[i].get("id", "") == id:
			return i
	return 0


## Peças da bolsa que servem nesta parte para este herói (+ "tirar").
func _opcoes_equip(id_heroi: String, parte: String) -> Array:
	var linhas := [{"id": "", "texto": "— Nada —", "dica": "Deixa essa parte vazia."}]
	for iid in DadosBatalha.EQUIPAMENTOS:
		var peca: Dictionary = DadosBatalha.EQUIPAMENTOS[iid]
		if peca["parte"] != parte or int(Jogo.itens.get(iid, 0)) <= 0:
			continue
		var quem: Array = peca["quem"]
		if not quem.is_empty() and not quem.has(id_heroi):
			continue
		linhas.append({"id": iid, "texto": "%s  x%d" % [peca["nome"], int(Jogo.itens[iid])],
			"dica": peca["descricao"]})
	return linhas


func _opcoes_cristal() -> Array:
	var linhas := [{"id": "", "texto": "— Vazia —", "dica": "Deixa essa vaga sem cristal."}]
	for cid in DadosBatalha.CRISTAIS:
		if int(Jogo.itens.get(cid, 0)) <= 0:
			continue
		linhas.append({"id": cid, "texto": "%s  x%d" % [DadosBatalha.nome_cristal(cid), int(Jogo.itens[cid])],
			"dica": DadosBatalha.descricao_cristal(cid), "cor": DadosBatalha.cor_raridade(cid)})
	return linhas


# ======================================================================= desenho

func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.0, 0.0, 0.0, 0.55)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	# --- esquerda: os 3 da equipe
	var esquerda := VBoxContainer.new()
	esquerda.position = Vector2(20, 20)
	esquerda.custom_minimum_size = Vector2(350, 560)
	esquerda.add_theme_constant_override("separation", 10 if _equipe.size() <= 3 else 6)
	add_child(esquerda)
	_esquerda = esquerda
	for id in _equipe:
		esquerda.add_child(_cartao(id))

	# --- meio: arte de corpo inteiro
	var meio := _janela(Vector2(382, 20), Vector2(372, 560))
	var caixa := Control.new()
	caixa.custom_minimum_size = Vector2(336, 524)
	meio.add_child(caixa)
	# brilho redondo e suave atrás do personagem
	var grad := Gradient.new()
	grad.set_color(0, Color(0.55, 0.7, 1.0, 0.30))
	grad.set_color(1, Color(0.55, 0.7, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 256
	tex.height = 256
	var brilho := TextureRect.new()
	brilho.texture = tex
	brilho.position = Vector2(-10, 20)
	brilho.size = Vector2(356, 440)
	brilho.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	brilho.stretch_mode = TextureRect.STRETCH_SCALE
	caixa.add_child(brilho)
	_arte = TextureRect.new()
	_arte.position = Vector2(0, 0)
	_arte.size = Vector2(336, 456)
	_arte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_arte.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	caixa.add_child(_arte)
	_arte_nome = _texto("", 34, COR_DESTAQUE)
	_arte_nome.position = Vector2(0, 458)
	_arte_nome.size = Vector2(336, 40)
	_arte_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(_arte_nome)
	_arte_info = _texto("", 18, COR_FRACO)
	_arte_info.position = Vector2(0, 498)
	_arte_info.size = Vector2(336, 26)
	_arte_info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caixa.add_child(_arte_info)
	if _equipe.size() > 1:
		var setas := _texto("◀                                        ▶", 22, COR_FRACO)
		setas.position = Vector2(0, 462)
		setas.size = Vector2(336, 30)
		setas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caixa.add_child(setas)

	# --- direita: comandos ou o conteúdo escolhido
	var dir := _janela(Vector2(766, 20), Vector2(494, 560))
	_direita = VBoxContainer.new()
	_direita.add_theme_constant_override("separation", 6)
	dir.add_child(_direita)

	# --- embaixo: dica + ouro, tempo, lugar
	var baixo := _janela(Vector2(20, 594), Vector2(1240, 106))
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", 20)
	baixo.add_child(fila)
	var col_dica := VBoxContainer.new()
	col_dica.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fila.add_child(col_dica)
	_dica = _texto("", 19, Color.WHITE)
	_dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dica.custom_minimum_size = Vector2(760, 0)
	col_dica.add_child(_dica)
	_aviso = _texto("", 19, COR_BOM)
	col_dica.add_child(_aviso)
	var col_info := VBoxContainer.new()
	col_info.custom_minimum_size = Vector2(360, 0)
	col_info.add_theme_constant_override("separation", 0)
	fila.add_child(col_info)
	_ouro = _texto("", 20, COR_DESTAQUE)
	_tempo_txt = _texto("", 19, Color.WHITE)
	_lugar = _texto("", 19, COR_FRACO)
	for l in [_ouro, _tempo_txt, _lugar]:
		col_info.add_child(l)


func _cartao(id: String) -> PanelContainer:
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo(false))
	painel.custom_minimum_size = Vector2(350, 0)
	painel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	painel.add_child(col)
	var cab := HBoxContainer.new()
	col.add_child(cab)
	var nome := _texto(DadosBatalha.HEROIS[id]["nome"], 26, Color.WHITE)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(nome)
	var nivel := _texto("", 20, COR_FRACO)
	cab.add_child(nivel)
	var c := {"painel": painel, "nome": nome, "nivel": nivel}
	c["pv"] = _barra(col, "PV", COR_PV)
	c["pm"] = _barra(col, "PM", COR_PM)
	var el := _texto("Elemento: %s" % DadosBatalha.HEROIS[id]["elemento"], 16, COR_FRACO)
	el.visible = _equipe.size() <= 3   # com a reserva aparecem 4 cartões: sem espaço para o elemento
	col.add_child(el)
	_cartoes.append(c)
	return painel


func _desenhar_tudo() -> void:
	var id: String = _equipe[_heroi]
	# cartões da esquerda
	for i in _equipe.size():
		var c: Dictionary = _cartoes[i]
		var v := _pv(_equipe[i])
		var marcado := i == _heroi
		var mirando: bool = _modo == "alvo" and marcado
		(c["painel"] as PanelContainer).add_theme_stylebox_override("panel", _estilo(marcado))
		(c["nome"] as Label).text = ("▶ " if mirando else "") + String(DadosBatalha.HEROIS[_equipe[i]]["nome"])
		(c["nome"] as Label).add_theme_color_override("font_color", COR_DESTAQUE if marcado else Color.WHITE)
		(c["nivel"] as Label).text = ("Reserva · " if _na_reserva(_equipe[i]) else "") + "Nv %d" % int(_dados(_equipe[i]).get("nivel", 1))
		_por_barra(c["pv"], v[0], v[1])
		_por_barra(c["pm"], v[2], v[3])
	# arte do meio
	_arte.texture = load(ARTE % id) if ResourceLoader.exists(ARTE % id) else null
	_arte_nome.text = DadosBatalha.HEROIS[id]["nome"]
	var d := _dados(id)
	_arte_info.text = "Nível %d   ·   %s" % [int(d.get("nivel", 1)), DadosBatalha.HEROIS[id]["elemento"]]
	# embaixo
	_ouro.text = "Ouro   %d" % Jogo.ouro
	var cena := get_tree().current_scene
	_lugar.text = str(cena.get("nome_cenario")) if cena and cena.get("nome_cenario") else ""
	# direita
	for filho in _direita.get_children():
		filho.queue_free()
	match _modo:
		"comandos":
			_desenhar_comandos()
		"itens", "alvo":
			_desenhar_itens()
		"chave":
			_desenhar_chave()
		"equip", "equip_lista":
			_desenhar_equip()
		"cristais", "cristal_lista":
			_desenhar_cristais()
		"status":
			_desenhar_status()


func _titulo(t: String) -> void:
	_direita.add_child(_texto(t, 28, COR_DESTAQUE))


func _desenhar_comandos() -> void:
	_titulo("Menu")
	for i in COMANDOS.size():
		var marcado := i == _cursor
		_direita.add_child(_texto(("▶ " if marcado else "   ") + String(COMANDOS[i]["texto"]), 26,
			COR_DESTAQUE if marcado else Color.WHITE))
	_direita.add_child(Control.new())
	_direita.add_child(_texto("Na bolsa", 20, COR_SECAO))
	var partes := []
	for iid in DadosBatalha.ITENS:
		if int(Jogo.itens.get(iid, 0)) > 0:
			partes.append("%s x%d" % [DadosBatalha.ITENS[iid]["nome"], int(Jogo.itens[iid])])
	var resumo := _texto(", ".join(partes) if not partes.is_empty() else "Nenhum consumível.", 18, Color.WHITE)
	resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_direita.add_child(resumo)
	_dica.text = String(COMANDOS[_cursor]["dica"]) + "\n↑ ↓ escolher   ← → trocar personagem   Z confirmar   I ou X fechar"


func _desenhar_itens() -> void:
	_titulo("Itens")
	_lista = []
	for iid in DadosBatalha.ITENS:
		if int(Jogo.itens.get(iid, 0)) > 0:
			var it: Dictionary = DadosBatalha.ITENS[iid]
			_lista.append({"id": iid, "texto": it["nome"], "qtd": int(Jogo.itens[iid]),
				"dica": it["descricao"], "usavel": it.has("cura_pv") or it.has("cura_pm"),
				"porque": "Só funciona no meio da luta."})
	for iid in DadosBatalha.MATERIAIS:
		if int(Jogo.itens.get(iid, 0)) > 0:
			var mt: Dictionary = DadosBatalha.MATERIAIS[iid]
			_lista.append({"id": iid, "texto": mt["nome"], "qtd": int(Jogo.itens[iid]),
				"dica": "Material. %s Ainda sem uso: fica guardado." % mt["descricao"],
				"usavel": false, "porque": "Material: ainda não tem uso.", "material": true})
	for iid in DadosBatalha.EQUIPAMENTOS:
		if int(Jogo.itens.get(iid, 0)) > 0:
			var eq: Dictionary = DadosBatalha.EQUIPAMENTOS[iid]
			_lista.append({"id": iid, "texto": eq["nome"], "qtd": int(Jogo.itens[iid]),
				"dica": "%s. %s" % [DadosBatalha.NOME_PARTE[eq["parte"]], eq["descricao"]],
				"usavel": false, "porque": "Equipamento: use em Equipamento.", "equip": true})
	for iid in DadosBatalha.CRISTAIS:
		if int(Jogo.itens.get(iid, 0)) > 0:
			_lista.append({"id": iid, "texto": DadosBatalha.nome_cristal(iid), "qtd": int(Jogo.itens[iid]),
				"dica": "Cristal. " + DadosBatalha.descricao_cristal(iid),
				"usavel": false, "porque": "Cristal: equipe em Cristais.", "cristal": true})
	if _lista.is_empty():
		_direita.add_child(_texto("A bolsa está vazia.", 22, COR_FRACO))
		_dica.text = "X voltar"
		return
	# a lista rola: mostra até 11 linhas em volta do cursor
	var foco := _cursor if _modo == "itens" else _indice_do_item(_item_escolhido)
	var ini := clampi(foco - 5, 0, maxi(0, _lista.size() - MAX_LINHAS))
	var fim := mini(_lista.size(), ini + MAX_LINHAS)
	if ini > 0:
		_direita.add_child(_texto("   ▲ mais", 16, COR_FRACO))
	var grupo_antes := ""
	for i in range(ini, fim):
		var linha: Dictionary = _lista[i]
		var grupo := "Materiais" if linha.get("material", false) else ("Equipamentos na bolsa" if linha.get("equip", false) else ("Cristais na bolsa" if linha.get("cristal", false) else "Consumíveis"))
		if grupo != grupo_antes:
			grupo_antes = grupo
			_direita.add_child(_texto(grupo, 19, COR_SECAO))
		var marcado: bool = i == _cursor and _modo == "itens" or (_modo == "alvo" and linha["id"] == _item_escolhido)
		var cor := COR_DESTAQUE if marcado else (Color.WHITE if linha["usavel"] else Color("c8cce0"))
		_direita.add_child(_linha_qtd(("▶ " if marcado else "   ") + String(linha["texto"]), "x%d" % linha["qtd"], cor))
	if fim < _lista.size():
		_direita.add_child(_texto("   ▼ mais", 16, COR_FRACO))
	if _modo == "alvo":
		var nome: String = DadosBatalha.ITENS[_item_escolhido]["nome"]
		_dica.text = "Usar %s em quem?\n↑ ↓ escolher personagem   Z usar   X voltar" % nome
	else:
		_dica.text = String(_lista[_cursor]["dica"]) + "\n↑ ↓ escolher   Z usar   ← → trocar personagem   X voltar"


func _desenhar_chave() -> void:
	_titulo("Itens-chave")
	_lista = []
	for iid in DadosBatalha.ITENS_CHAVE:
		if int(Jogo.itens.get(iid, 0)) > 0:
			_lista.append({"id": iid, "texto": DadosBatalha.ITENS_CHAVE[iid]["nome"],
				"dica": DadosBatalha.ITENS_CHAVE[iid]["descricao"]})
	if _lista.is_empty():
		_direita.add_child(_texto("Nenhum item-chave ainda.", 22, COR_FRACO))
		_dica.text = "X voltar"
		return
	for i in _lista.size():
		var marcado := i == _cursor
		_direita.add_child(_texto(("▶ " if marcado else "   ") + String(_lista[i]["texto"]), 22,
			COR_DESTAQUE if marcado else Color.WHITE))
	_dica.text = String(_lista[_cursor]["dica"]) + "\n↑ ↓ escolher   X voltar"


func _desenhar_equip() -> void:
	var id: String = _equipe[_heroi]
	var pecas := Jogo.equipamento_de(id)
	_titulo("Equipamento")
	var parte_marcada: String = DadosBatalha.PARTES_EQUIP[_cursor_parte if _modo == "equip_lista" else _cursor]
	for i in DadosBatalha.PARTES_EQUIP.size():
		var parte: String = DadosBatalha.PARTES_EQUIP[i]
		var marcado := (_modo == "equip" and i == _cursor) or (_modo == "equip_lista" and i == _cursor_parte)
		var atual: String = pecas.get(parte, "")
		var nome_peca := DadosBatalha.nome_item(atual) if atual != "" else "—"
		var linha := _linha_qtd(("▶ " if marcado else "   ") + String(DadosBatalha.NOME_PARTE[parte]), nome_peca,
			COR_DESTAQUE if marcado else Color.WHITE)
		_direita.add_child(linha)

	# comparação: atributos agora → com a peça marcada na lista
	var proposta: Dictionary = pecas.duplicate()
	if _modo == "equip_lista":
		_lista = _opcoes_equip(id, parte_marcada)
		_direita.add_child(_texto("Trocar por:", 19, COR_SECAO))
		for i in _lista.size():
			var marcado := i == _cursor
			_direita.add_child(_texto(("▶ " if marcado else "   ") + String(_lista[i]["texto"]), 20,
				COR_DESTAQUE if marcado else Color.WHITE))
		proposta[parte_marcada] = _lista[_cursor]["id"]
	_direita.add_child(_texto("Atributos", 19, COR_SECAO))
	var antes := _ficha(id)
	var depois := _ficha(id, proposta)
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 18)
	grade.add_theme_constant_override("v_separation", 0)
	_direita.add_child(grade)
	for par in [["ataque", "Ataque"], ["defesa", "Defesa"], ["resistencia", "Resist."], ["forca", "Força"],
			["velocidade", "Veloc."], ["sorte", "Sorte"], ["precisao", "Precisão"], ["magia", "Magia"]]:
		var a := _valor(antes, par[0])
		var b := _valor(depois, par[0])
		grade.add_child(_texto(par[1], 17, COR_FRACO))
		var cor := COR_BOM if b > a else (COR_RUIM if b < a else Color.WHITE)
		grade.add_child(_texto(("%d → %d" % [a, b]) if a != b else str(a), 17, cor))
	if _modo == "equip_lista":
		_dica.text = String(_lista[_cursor]["dica"]) + "\n↑ ↓ escolher   Z equipar   X voltar"
	else:
		var atual: String = pecas.get(parte_marcada, "")
		var desc := String(DadosBatalha.EQUIPAMENTOS[atual]["descricao"]) if DadosBatalha.EQUIPAMENTOS.has(atual) else "Nada nessa parte."
		_dica.text = desc + "\n↑ ↓ parte   Z trocar   ← → trocar personagem   X voltar"


func _desenhar_cristais() -> void:
	var id: String = _equipe[_heroi]
	var vagas := Jogo.cristais_de(id)
	_titulo("Cristais")
	var nivel := int(_dados(id).get("nivel", 1))
	var prox := ""
	for n in [3, 6, 9]:
		if nivel < n:
			prox = "  (mais uma no nível %d)" % n
			break
	_direita.add_child(_texto("%d vaga%s%s" % [vagas.size(), "s" if vagas.size() > 1 else "", prox], 18, COR_FRACO))
	for i in vagas.size():
		var marcado := (_modo == "cristais" and i == _cursor) or (_modo == "cristal_lista" and i == _cursor_vaga)
		var cid: String = vagas[i]
		var cor := COR_DESTAQUE if marcado else Color.WHITE
		if cid != "":
			var el: String = DadosBatalha.TECNICAS[DadosBatalha.CRISTAIS[cid]["tecnica"]].get("elemento", "")
			cor = COR_DESTAQUE if marcado else DadosBatalha.COR_ELEMENTO.get(el, Color.WHITE).lightened(0.3)
		_direita.add_child(_linha_qtd(("▶ " if marcado else "   ") + "◆ Vaga %d" % (i + 1),
			DadosBatalha.nome_item(cid) if cid != "" else "—", cor))
	if _modo == "cristal_lista":
		_lista = _opcoes_cristal()
		_direita.add_child(_texto("Colocar:", 19, COR_SECAO))
		for i in _lista.size():
			var marcado := i == _cursor
			_direita.add_child(_texto(("▶ " if marcado else "   ") + String(_lista[i]["texto"]), 20,
				COR_DESTAQUE if marcado else _lista[i].get("cor", Color.WHITE)))
		_dica.text = String(_lista[_cursor]["dica"]) + "\n↑ ↓ escolher   Z colocar   X voltar"
	else:
		var cid: String = vagas[_cursor] if _cursor < vagas.size() else ""
		var desc := DadosBatalha.descricao_cristal(cid) if cid != "" else "Vaga vazia. Cristais caem de monstros e de baús."
		_dica.text = desc + "\n↑ ↓ vaga   Z trocar   ← → trocar personagem   X voltar"


func _desenhar_status() -> void:
	var id: String = _equipe[_heroi]
	var f := _ficha(id)
	var d := _dados(id)
	var nv := int(d.get("nivel", 1))
	_titulo("Status")
	var v := _pv(id)
	_direita.add_child(_linha_qtd("Nível %d" % nv, "faltam %d XP" % (DadosBatalha.xp_para_subir(nv) - int(d.get("xp", 0))), Color.WHITE))
	_direita.add_child(_linha_qtd("PV", "%d / %d" % [v[0], v[1]], Color.WHITE))
	_direita.add_child(_linha_qtd("PM", "%d / %d" % [v[2], v[3]], Color.WHITE))
	var grade := GridContainer.new()
	grade.columns = 4
	grade.add_theme_constant_override("h_separation", 22)
	grade.add_theme_constant_override("v_separation", 0)
	_direita.add_child(grade)
	for par in ATRIBUTOS:
		grade.add_child(_texto(par[1], 18, COR_FRACO))
		grade.add_child(_texto(str(_valor(f, par[0])), 18, Color.WHITE))
	_direita.add_child(_texto("Técnicas", 19, COR_SECAO))
	var tecnicas: Array = f.get("tecnicas", []).duplicate()
	var eco: String = DadosBatalha.ECO_DO_HEROI.get(id, "")
	for tid in tecnicas:
		var t: Dictionary = DadosBatalha.TECNICAS[tid]
		var precisa := int(t.get("nivel", 1))
		if precisa <= nv:
			var rec := int(t.get("recarga", 0))
			_direita.add_child(_linha_qtd("   " + String(t["nome"]), "%d PM%s" % [int(t.get("pm", 0)),
				("  ⌛%d" % rec) if rec > 0 else ""], DadosBatalha.cor_raridade(_cristal_de(tid)) if t.get("cristal", false) else Color.WHITE))
		else:
			_direita.add_child(_linha_qtd("   " + String(t["nome"]), "no nível %d" % precisa, Color("7a80a0")))
	if eco != "" and DadosBatalha.TECNICAS.has(eco):
		_direita.add_child(_linha_qtd("   " + String(DadosBatalha.TECNICAS[eco]["nome"]).replace("ECO: ", "Eco: "),
			"campo cheio", COR_SECAO))
	_dica.text = "As técnicas chegam sozinhas ao subir de nível. ⌛ = recarga: turnos de espera depois de usar.\n← → trocar personagem   X voltar"


# ======================================================================= peças de interface

func _cristal_de(tid: String) -> String:
	for cid in DadosBatalha.CRISTAIS:
		if DadosBatalha.CRISTAIS[cid]["tecnica"] == tid:
			return cid
	return ""


func _valor(f: Dictionary, chave: String) -> int:
	if chave == "ataque":
		return int(f.get("forca", 0)) + int(f.get("arma", 0))
	return int(f.get(chave, 0))


func _avisar(t: String) -> void:
	_aviso.text = t
	_aviso.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(_aviso, "modulate:a", 0.0, 0.6)


func _linha_qtd(esq: String, dir: String, cor: Color) -> HBoxContainer:
	var h := HBoxContainer.new()
	var a := _texto(esq, 21, cor)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(_texto(dir, 20, cor if cor != Color.WHITE else Color("d8dcf0")))
	return h


func _barra(col: VBoxContainer, rotulo: String, cor: Color) -> Array:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	col.add_child(linha)
	var r := _texto(rotulo, 18, COR_FRACO)
	r.custom_minimum_size = Vector2(34, 0)
	linha.add_child(r)
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(170, 12)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("0a0f2a")
	fundo.set_corner_radius_all(3)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = cor
	cheio.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", fundo)
	b.add_theme_stylebox_override("fill", cheio)
	linha.add_child(b)
	var t := _texto("", 18, Color.WHITE)
	linha.add_child(t)
	return [b, t]


func _por_barra(par: Array, valor: int, maximo: int) -> void:
	(par[0] as ProgressBar).max_value = maxi(1, maximo)
	(par[0] as ProgressBar).value = valor
	(par[1] as Label).text = "%d / %d" % [valor, maximo]


func _formatar_tempo(seg: float) -> String:
	var s := int(seg)
	return "%d:%02d:%02d" % [s / 3600, (s / 60) % 60, s % 60]


func _janela(pos: Vector2, tamanho: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _estilo(false))
	p.position = pos
	p.custom_minimum_size = tamanho
	p.size = tamanho
	add_child(p)
	return p


func _estilo(destaque: bool) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = COR_JANELA if not destaque else Color(0.16, 0.14, 0.08, 0.80)
	s.border_color = COR_DESTAQUE if destaque else COR_BORDA
	s.set_border_width_all(1 if not destaque else 2)
	s.set_corner_radius_all(14)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 12
	s.content_margin_bottom = 12
	return s


func _texto(t: String, tam := 22, cor := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("0a0f2a"))
	l.add_theme_constant_override("outline_size", 5)
	return l
