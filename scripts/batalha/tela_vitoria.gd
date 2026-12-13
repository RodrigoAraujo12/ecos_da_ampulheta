class_name TelaVitoria
extends Control
## Tela de fim de batalha, no estilo da de Chrono Cross:
## - em cima: ouro e experiência ganhos;
## - no meio: um cartão por herói, com PV, PM, a barra de experiência, o que subiu
##   (quando sobe de nível) e as técnicas novas;
## - embaixo: os itens obtidos e a pergunta "Curar o grupo?", com três escolhas:
##   curar sem consumíveis, usar consumíveis (Tônico e Éter) ou não curar.
## Criada pela batalha (batalha.gd, _vitoria). Uso: await tela.mostrar(dados)
## Os números da cura ficam em dados_batalha.gd (CURA_SEM_CONSUMIVEIS e os mínimos).

signal _apertou

## Interface em "vidro escuro" (escolha do usuário, 08/12): janela preta transparente e borda dourada fina.
const COR_JANELA := Color(0.02, 0.03, 0.06, 0.78)
const COR_BORDA := Color(1.0, 0.85, 0.45, 0.55)
const COR_DESTAQUE := Color("ffd85c")
const COR_BOM := Color("9fffb0")
const COR_FRACO := Color("a8b0d0")
const COR_PV := Color("6fe08a")
const COR_PM := Color("6fb6ff")
const COR_XP := Color("ffd85c")

var _dados: Dictionary
var _cartoes: Array = []          # {heroi, pv, pv_txt, pm, pm_txt, caido}
var _opcoes: Array = []           # {id, texto, ok, dica}
var _rotulos: Array[Label] = []
var _indice := 0
var _modo := ""                   # "escolher" ou "continuar"
var _quadro := 0
var _caixa_cura: VBoxContainer
var _dica: Label
var _rodape: Label


## dados = {"ouro": int, "ouro_total": int, "xp": int, "itens": {id: qtd},
##          "herois": [{"heroi": Combatente, "nivel_antes", "nivel_depois",
##                      "xp", "xp_prox", "ganhos": {atributo: +n}, "tecnicas": [nomes]}]}
func mostrar(dados: Dictionary) -> void:
	_dados = dados
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_montar()
	modulate.a = 0.0
	var t := create_tween()
	t.tween_property(self, "modulate:a", 1.0, 0.35)
	await t.finished

	_preparar_opcoes()
	if _ninguem_precisa():
		_mostrar_resultado("Todo o grupo está com PV e PM cheios.")
	else:
		_modo = "escolher"
		_quadro = Engine.get_process_frames()
		_desenhar_opcoes()
		var escolha: String = await _apertou
		await _curar(escolha)
	_modo = "continuar"
	_quadro = Engine.get_process_frames()
	await _apertou


# ======================================================================= entrada

func _process(_delta: float) -> void:
	if _modo == "" or Jogo.config_aberta or Engine.get_process_frames() - _quadro < 2:
		return
	var ok := Input.is_action_just_pressed("interagir")
	if _modo == "continuar":
		if ok:
			_modo = ""
			Som.efeito("confirmar", -6.0, 0.0)
			_apertou.emit("")
		return
	var cima := Input.is_action_just_pressed("mover_cima")
	var baixo := Input.is_action_just_pressed("mover_baixo")
	if cima or baixo:
		Som.efeito("cursor", -6.0, 0.0)
		for i in _opcoes.size():
			_indice = wrapi(_indice + (-1 if cima else 1), 0, _opcoes.size())
			if _opcoes[_indice]["ok"]:
				break
		_desenhar_opcoes()
	elif ok and _opcoes[_indice]["ok"]:
		_modo = ""
		Som.efeito("confirmar", -6.0, 0.0)
		_apertou.emit(_opcoes[_indice]["id"])


# ======================================================================= cura

func _herois() -> Array:
	return _cartoes.map(func(c): return c["heroi"])


func _ninguem_precisa() -> bool:
	for h in _herois():
		if h.pv < h.pv_max or h.pm < h.pm_max:
			return false
	return true


func _preparar_opcoes() -> void:
	var falta_pv := false
	var falta_pm := false
	for h in _herois():
		falta_pv = falta_pv or h.pv < h.pv_max
		falta_pm = falta_pm or h.pm_max - h.pm >= DadosBatalha.MINIMO_PARA_ETER
	var tonicos := int(Jogo.itens.get("tonico", 0))
	var eteres := int(Jogo.itens.get("eter", 0))
	var parte := int(round(DadosBatalha.CURA_SEM_CONSUMIVEIS * 100.0))
	var dica_gratis := "Recupera todo o PV do grupo, sem gastar nada. O PM não volta." if parte >= 100 \
		else "Recupera %d%% do PV que falta, sem gastar nada. O PM não volta." % parte
	var estoque := []
	if tonicos > 0:
		estoque.append("Tônico x%d" % tonicos)
	if eteres > 0:
		estoque.append("Éter x%d" % eteres)
	var texto_itens := "Usar consumíveis" + ("   (%s)" % ", ".join(estoque) if not estoque.is_empty() else "   (nenhum)")
	var pode_itens := (falta_pv and tonicos > 0) or (falta_pm and eteres > 0)
	_opcoes = [
		{"id": "gratis", "texto": "Curar sem consumíveis", "ok": falta_pv, "dica": dica_gratis},
		{"id": "itens", "texto": texto_itens, "ok": pode_itens,
			"dica": "Usa Tônicos em quem perdeu PV e Éter em quem gastou PM, só o necessário."},
		{"id": "nada", "texto": "Não curar", "ok": true, "dica": "Segue como está."},
	]
	_indice = 0
	while not _opcoes[_indice]["ok"]:
		_indice += 1


func _curar(escolha: String) -> void:
	var antes := {}
	for h in _herois():
		antes[h] = [h.pv, h.pm]
	var frase := "O grupo segue sem curar."
	match escolha:
		"gratis":
			for h in _herois():
				h.pv = mini(h.pv_max, h.pv + int(ceil((h.pv_max - h.pv) * DadosBatalha.CURA_SEM_CONSUMIVEIS)))
			frase = "O grupo descansou e recuperou o PV."
			Som.efeito("cura")
		"itens":
			var usados := _usar_consumiveis()
			var partes := []
			for iid in usados:
				partes.append("%s x%d" % [DadosBatalha.ITENS[iid]["nome"], usados[iid]])
			frase = ("Usou: " + ", ".join(partes) + ".") if not partes.is_empty() else "Nenhum item foi preciso."
			Som.efeito("cura")
	var t := create_tween().set_parallel()
	for c in _cartoes:
		var h: Combatente = c["heroi"]
		if antes[h][0] != h.pv:
			t.tween_property(c["pv"], "value", float(h.pv), 0.6)
		if antes[h][1] != h.pm:
			t.tween_property(c["pm"], "value", float(h.pm), 0.6)
	t.tween_interval(0.01)
	await t.finished
	_atualizar_cartoes()
	_mostrar_resultado(frase)


## Usa Tônicos (em quem mais perdeu PV) e Éteres (em quem mais gastou PM) até
## todos estarem perto do cheio ou os itens acabarem. Retorna {id: quantos usou}.
func _usar_consumiveis() -> Dictionary:
	var usados := {}
	var infinito: bool = Jogo.trapacas["invencivel"]
	for regra in [["tonico", "pv", DadosBatalha.MINIMO_PARA_TONICO], ["eter", "pm", DadosBatalha.MINIMO_PARA_ETER]]:
		var iid: String = regra[0]
		var campo: String = regra[1]
		var minimo: int = regra[2]
		var item: Dictionary = DadosBatalha.ITENS[iid]
		var cura := int(item.get("cura_" + campo, 0))
		if cura <= 0:
			continue
		while infinito or int(Jogo.itens.get(iid, 0)) > 0:
			var pior: Combatente = null
			var maior := 0
			for h in _herois():
				var falta: int = (h.pv_max - h.pv) if campo == "pv" else (h.pm_max - h.pm)
				if falta > maior:
					maior = falta
					pior = h
			if pior == null or maior < minimo:
				break
			if campo == "pv":
				pior.pv = mini(pior.pv_max, pior.pv + cura)
			else:
				pior.pm = mini(pior.pm_max, pior.pm + cura)
			if not infinito:
				Jogo.itens[iid] = int(Jogo.itens[iid]) - 1
			usados[iid] = int(usados.get(iid, 0)) + 1
	return usados


func _mostrar_resultado(frase: String) -> void:
	for l in _rotulos:
		l.queue_free()
	_rotulos.clear()
	_dica.text = ""
	var l := _texto(frase, 22, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caixa_cura.add_child(l)
	_caixa_cura.move_child(l, 1)
	_rodape.text = "Z para continuar"


# ======================================================================= desenho

func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.0, 0.0, 0.06, 0.72)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	# --- topo: vitória, ouro, experiência
	var topo := _janela(Vector2(40, 22), Vector2(1200, 104))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 40)
	topo.add_child(linha)
	var titulo := _texto("Vitória!", 48, COR_DESTAQUE)
	titulo.custom_minimum_size = Vector2(330, 0)
	linha.add_child(titulo)
	var numeros := GridContainer.new()
	numeros.columns = 3
	numeros.add_theme_constant_override("h_separation", 24)
	linha.add_child(numeros)
	numeros.add_child(_texto("Ouro", 24, COR_FRACO))
	numeros.add_child(_texto("+%d" % int(_dados["ouro"]), 26, COR_DESTAQUE))
	numeros.add_child(_texto("total %d" % int(_dados["ouro_total"]), 20, COR_FRACO))
	numeros.add_child(_texto("Experiência", 24, COR_FRACO))
	numeros.add_child(_texto("+%d" % int(_dados["xp"]), 26, COR_DESTAQUE))
	numeros.add_child(_texto("para cada herói", 20, COR_FRACO))

	# --- meio: um cartão por herói
	var fila := HBoxContainer.new()
	fila.position = Vector2(40, 140)
	fila.custom_minimum_size = Vector2(1200, 0)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", 18)
	add_child(fila)
	for r: Dictionary in _dados["herois"]:
		fila.add_child(_cartao(r))

	# --- embaixo à esquerda: itens obtidos
	var caixa_itens := _janela(Vector2(40, 502), Vector2(420, 196))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	caixa_itens.add_child(col)
	col.add_child(_texto("Itens obtidos", 24, COR_DESTAQUE))
	var itens: Dictionary = _dados["itens"]
	if itens.is_empty():
		col.add_child(_texto("Nenhum item desta vez.", 21, COR_FRACO))
	if itens.size() <= 4:
		for iid in itens:
			col.add_child(_texto("%s   x%d" % [DadosBatalha.nome_item(iid), int(itens[iid])], 22, Color.WHITE))
	else:
		# muita coisa: vira um texto corrido, que quebra a linha sozinho
		var partes := []
		for iid in itens:
			partes.append("%s x%d" % [DadosBatalha.nome_item(iid), int(itens[iid])])
		var tudo := _texto(", ".join(partes), 19, Color.WHITE)
		tudo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tudo.custom_minimum_size = Vector2(384, 0)
		col.add_child(tudo)

	# --- embaixo à direita: curar o grupo?
	var caixa := _janela(Vector2(478, 502), Vector2(762, 196))
	_caixa_cura = VBoxContainer.new()
	_caixa_cura.add_theme_constant_override("separation", 4)
	caixa.add_child(_caixa_cura)
	_caixa_cura.add_child(_texto("Curar o grupo?", 24, COR_DESTAQUE))
	_dica = _texto("", 17, COR_FRACO)
	_caixa_cura.add_child(_dica)
	_rodape = _texto("", 17, Color("c0c0d0"))
	_rodape.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_caixa_cura.add_child(_rodape)


func _cartao(r: Dictionary) -> PanelContainer:
	var h: Combatente = r["heroi"]
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", _estilo())
	painel.custom_minimum_size = Vector2(388, 344)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	painel.add_child(col)

	var cab := HBoxContainer.new()
	col.add_child(cab)
	var nome := _texto(h.nome, 28, COR_DESTAQUE)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(nome)
	var subiu: bool = int(r["nivel_depois"]) > int(r["nivel_antes"])
	var nv := "Nv %d → %d" % [r["nivel_antes"], r["nivel_depois"]] if subiu else "Nv %d" % int(r["nivel_depois"])
	cab.add_child(_texto(nv, 24, COR_BOM if subiu else Color.WHITE))

	var c := {"heroi": h}
	c["pv"] = _linha_barra(col, "PV", COR_PV, h.pv, h.pv_max)
	c["pv_txt"] = c["pv"].get_meta("texto")
	c["pm"] = _linha_barra(col, "PM", COR_PM, h.pm, h.pm_max)
	c["pm_txt"] = c["pm"].get_meta("texto")
	var xp := _linha_barra(col, "XP", COR_XP, int(r["xp"]), int(r["xp_prox"]))
	(xp.get_meta("texto") as Label).text = "faltam %d" % (int(r["xp_prox"]) - int(r["xp"]))
	c["caido"] = _texto("", 18, Color("ff8a8a"))
	col.add_child(c["caido"])
	_cartoes.append(c)

	var ganhos: Dictionary = r["ganhos"]
	if subiu:
		col.add_child(_texto("SUBIU DE NÍVEL!", 20, COR_BOM))
		_brilho_nivel(painel)
		var grade := GridContainer.new()
		grade.columns = 4
		grade.add_theme_constant_override("h_separation", 14)
		grade.add_theme_constant_override("v_separation", 0)
		col.add_child(grade)
		for chave in DadosBatalha.NOME_ATRIBUTO:
			if ganhos.has(chave):
				grade.add_child(_texto(DadosBatalha.NOME_ATRIBUTO[chave], 19, Color.WHITE))
				grade.add_child(_texto("+%d" % int(ganhos[chave]), 19, COR_BOM))
		for tec in r["tecnicas"]:
			col.add_child(_texto("Nova técnica: %s" % tec, 19, COR_DESTAQUE))
	else:
		col.add_child(_texto("+%d de experiência" % int(_dados["xp"]), 19, Color.WHITE))
		col.add_child(_texto("Nada subiu desta vez.", 18, COR_FRACO))
	_atualizar_cartao(c)
	return painel


func _linha_barra(col: VBoxContainer, rotulo: String, cor: Color, valor: int, maximo: int) -> ProgressBar:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	col.add_child(linha)
	var r := _texto(rotulo, 19, COR_FRACO)
	r.custom_minimum_size = Vector2(36, 0)
	linha.add_child(r)
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(190, 12)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("0a0f2a")
	fundo.set_corner_radius_all(3)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = cor
	cheio.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", fundo)
	b.add_theme_stylebox_override("fill", cheio)
	b.max_value = maxi(1, maximo)
	b.value = valor
	linha.add_child(b)
	var t := _texto("%d / %d" % [valor, maximo], 18, Color.WHITE)
	linha.add_child(t)
	b.set_meta("texto", t)
	return b


func _atualizar_cartoes() -> void:
	for c in _cartoes:
		_atualizar_cartao(c)


func _atualizar_cartao(c: Dictionary) -> void:
	var h: Combatente = c["heroi"]
	c["pv"].value = h.pv
	c["pm"].value = h.pm
	(c["pv_txt"] as Label).text = "%d / %d" % [h.pv, h.pv_max]
	(c["pm_txt"] as Label).text = "%d / %d" % [h.pm, h.pm_max]
	(c["caido"] as Label).text = "Caído: volta com 1 PV" if h.pv <= 0 else ""


func _desenhar_opcoes() -> void:
	for l in _rotulos:
		l.queue_free()
	_rotulos.clear()
	for i in _opcoes.size():
		var o: Dictionary = _opcoes[i]
		var marcado := i == _indice
		var cor := COR_DESTAQUE if marcado else (Color.WHITE if o["ok"] else Color("6a7090"))
		var l := _texto(("▶ " if marcado else "   ") + String(o["texto"]), 22, cor)
		_caixa_cura.add_child(l)
		_caixa_cura.move_child(l, 1 + i)
		_rotulos.append(l)
	_dica.text = _opcoes[_indice]["dica"]
	_rodape.text = "↑ ↓ escolher     Z confirmar"


func _janela(pos: Vector2, tamanho: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", _estilo())
	p.position = pos
	p.custom_minimum_size = tamanho
	add_child(p)
	return p


func _estilo() -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = COR_JANELA
	s.border_color = COR_BORDA
	s.set_border_width_all(1)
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


## Brilho de "level-up" (pack PVFX) subindo no canto do cartão de quem subiu de nível.
func _brilho_nivel(painel: Control) -> void:
	for atraso in [0.45, 1.9]:
		get_tree().create_timer(atraso).timeout.connect(func() -> void:
			if not is_instance_valid(painel):
				return
			var e := Pvfx.new()
			e.efeito = "level-up"
			e.fase_aleatoria = false
			e.luz = true
			e.scale = Vector2.ONE * 2.2
			e.position = Vector2(painel.size.x - 70.0, 200.0)
			painel.add_child(e))
