class_name TelaLoja
extends CanvasLayer
## Loja e ferreiro (pedido do usuário, 13/12: gastar o ouro do jogo).
## Abas: Comprar, Vender e, no ferreiro, Forjar (equipamento com materiais dos monstros +
## ouro, ou 3 cristais iguais que viram 1 mais raro). ← → troca a aba, ↑ ↓ escolhe,
## Z compra / vende / forja uma unidade, X sai.
## Criada por Jogo.abrir_loja(id); os dados (o que cada loja vende, preços e receitas)
## ficam em dados_batalha.gd (LOJAS, PRECOS, RECEITAS, FUSAO).

signal fechou

const COR_JANELA := Color(0.02, 0.03, 0.06, 0.74)
const COR_BORDA := Color(1.0, 0.85, 0.45, 0.55)
const COR_DESTAQUE := Color("ffd85c")
const COR_SECAO := Color("9ad0ff")
const COR_FRACO := Color("a8b0d0")
const COR_BOM := Color("9fffb0")
const COR_RUIM := Color("ff9a9a")
const MAX_LINHAS := 11

var loja := "mercado_praca"
var _abas: Array = []
var _aba := 0
var _cursor := 0
var _lista: Array = []
var _quadro := 0
var _raiz: Control
var _aviso: Label
var _tween_aviso: Tween


func _ready() -> void:
	layer = 105
	process_mode = Node.PROCESS_MODE_ALWAYS
	_quadro = Engine.get_process_frames()
	_abas = ["comprar", "vender"]
	if DadosBatalha.LOJAS[loja].get("forja", false):
		_abas.append("forjar")
	var fundo := ColorRect.new()
	fundo.color = Color(0.0, 0.0, 0.03, 0.6)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)
	_aviso = _texto("", 22, COR_BOM)
	_aviso.position = Vector2(40, 640)
	_aviso.size = Vector2(1200, 30)
	add_child(_aviso)
	Som.efeito("confirmar", -6.0, 0.0)
	_desenhar()


func _process(_delta: float) -> void:
	if Engine.get_process_frames() - _quadro < 2:
		return
	var cima := Input.is_action_just_pressed("mover_cima")
	var baixo := Input.is_action_just_pressed("mover_baixo")
	var esq := Input.is_action_just_pressed("mover_esquerda")
	var dir := Input.is_action_just_pressed("mover_direita")
	if esq or dir:
		Som.efeito("cursor", -6.0, 0.0)
		_aba = wrapi(_aba + (-1 if esq else 1), 0, _abas.size())
		_cursor = 0
		_desenhar()
	elif (cima or baixo) and not _lista.is_empty():
		Som.efeito("cursor", -6.0, 0.0)
		_cursor = wrapi(_cursor + (-1 if cima else 1), 0, _lista.size())
		_desenhar()
	elif Input.is_action_just_pressed("interagir"):
		_confirmar()
	elif Input.is_action_just_pressed("cancelar") or Input.is_action_just_pressed("menu"):
		Som.efeito("cancelar", -6.0, 0.0)
		set_process(false)
		fechou.emit()


# ======================================================================= regras

func _qtd(id: String) -> int:
	return int(Jogo.itens.get(id, 0))


func _tirar(id: String, n := 1) -> void:
	Jogo.itens[id] = _qtd(id) - n
	if _qtd(id) <= 0:
		Jogo.itens.erase(id)


func _dar(id: String, n := 1) -> void:
	Jogo.itens[id] = _qtd(id) + n


## Receita de uma linha da forja: {"id", "materiais": {id: qtd}, "ouro"}.
func _pode_forjar(r: Dictionary) -> bool:
	if Jogo.ouro < int(r["ouro"]):
		return false
	for m in r["materiais"]:
		if _qtd(m) < int(r["materiais"][m]):
			return false
	return true


func _confirmar() -> void:
	if _lista.is_empty():
		return
	var linha: Dictionary = _lista[_cursor]
	var id: String = linha["id"]
	match _abas[_aba]:
		"comprar":
			var p := DadosBatalha.preco(id)
			if Jogo.ouro < p:
				_avisar("Ouro insuficiente: faltam %d." % (p - Jogo.ouro), COR_RUIM)
				return
			Jogo.ouro -= p
			_dar(id)
			Som.efeito("moedas", -4.0)
			_avisar("Comprou %s por %d de ouro." % [DadosBatalha.nome_item(id), p])
		"vender":
			var p := DadosBatalha.preco_venda(id)
			_tirar(id)
			Jogo.ouro += p
			Som.efeito("moedas", -4.0)
			_avisar("Vendeu %s por %d de ouro." % [DadosBatalha.nome_item(id), p])
		"forjar":
			if not _pode_forjar(linha):
				_avisar("Faltam materiais ou ouro para forjar isso.", COR_RUIM)
				return
			Jogo.ouro -= int(linha["ouro"])
			for m in linha["materiais"]:
				_tirar(m, int(linha["materiais"][m]))
			_dar(id)
			Som.efeito("bloqueio", -2.0)
			Som.efeito("moedas", -6.0)
			_avisar("O ferreiro forjou: %s!" % DadosBatalha.nome_item(id))
	_desenhar()
	_cursor = clampi(_cursor, 0, maxi(0, _lista.size() - 1))
	_desenhar()


func _montar_lista() -> void:
	_lista = []
	match _abas[_aba]:
		"comprar":
			for id in DadosBatalha.LOJAS[loja]["vende"]:
				var p := DadosBatalha.preco(id)
				_lista.append({"id": id, "texto": DadosBatalha.nome_item(id), "valor": "%d" % p,
					"ok": Jogo.ouro >= p})
		"vender":
			var tabelas := [DadosBatalha.ITENS, DadosBatalha.EQUIPAMENTOS, DadosBatalha.CRISTAIS, DadosBatalha.MATERIAIS]
			for t in tabelas:
				for id in t:
					if _qtd(id) > 0 and DadosBatalha.preco_venda(id) > 0:
						_lista.append({"id": id, "texto": "%s  x%d" % [DadosBatalha.nome_item(id), _qtd(id)],
							"valor": "+%d" % DadosBatalha.preco_venda(id), "ok": true})
		"forjar":
			for id in DadosBatalha.RECEITAS:
				var r: Dictionary = DadosBatalha.RECEITAS[id]
				var linha := {"id": id, "texto": DadosBatalha.nome_item(id), "materiais": r["materiais"],
					"ouro": int(r["ouro"]), "valor": "%d" % int(r["ouro"])}
				linha["ok"] = _pode_forjar(linha)
				_lista.append(linha)
			# fusão de cristais: só aparecem os que o grupo tem na bolsa
			for de in DadosBatalha.FUSAO:
				if _qtd(de) <= 0:
					continue
				var para: String = DadosBatalha.FUSAO[de]
				var rar: String = DadosBatalha.CRISTAIS[para]["raridade"]
				var linha := {"id": para, "texto": "Fundir: " + DadosBatalha.nome_item(para), "materiais": {de: 3},
					"ouro": int(DadosBatalha.OURO_FUSAO[rar]), "valor": "%d" % int(DadosBatalha.OURO_FUSAO[rar]), "fusao": true}
				linha["ok"] = _pode_forjar(linha)
				_lista.append(linha)


# ======================================================================= desenho

func _desenhar() -> void:
	_montar_lista()
	_cursor = clampi(_cursor, 0, maxi(0, _lista.size() - 1))
	for f in _raiz.get_children():
		f.queue_free()
	var dados: Dictionary = DadosBatalha.LOJAS[loja]
	var titulo := _texto(String(dados["nome"]), 38, COR_DESTAQUE)
	titulo.position = Vector2(40, 18)
	_raiz.add_child(titulo)
	var ouro := _texto("Ouro   %d" % Jogo.ouro, 28, COR_DESTAQUE)
	ouro.position = Vector2(960, 26)
	ouro.size = Vector2(280, 36)
	ouro.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_raiz.add_child(ouro)

	# abas
	var abas := HBoxContainer.new()
	abas.position = Vector2(40, 74)
	abas.add_theme_constant_override("separation", 30)
	_raiz.add_child(abas)
	var nomes := {"comprar": "Comprar", "vender": "Vender", "forjar": "Forjar"}
	for i in _abas.size():
		var marcada := i == _aba
		abas.add_child(_texto(("◆ " if marcada else "   ") + String(nomes[_abas[i]]), 26,
			COR_DESTAQUE if marcada else COR_FRACO))

	# lista
	var esq := _painel(Vector2(40, 118), Vector2(620, 510))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	esq.add_child(col)
	if _lista.is_empty():
		col.add_child(_texto("Nada para vender." if _abas[_aba] == "vender" else "Nada aqui.", 22, COR_FRACO))
	var ini := clampi(_cursor - 5, 0, maxi(0, _lista.size() - MAX_LINHAS))
	var fim := mini(_lista.size(), ini + MAX_LINHAS)
	if ini > 0:
		col.add_child(_texto("   ▲ mais", 16, COR_FRACO))
	for i in range(ini, fim):
		var l: Dictionary = _lista[i]
		var marcado := i == _cursor
		var cor := Color.WHITE
		if DadosBatalha.CRISTAIS.has(l["id"]):
			cor = DadosBatalha.cor_raridade(l["id"])
		if not l.get("ok", true):
			cor = Color("707080")
		if marcado:
			cor = COR_DESTAQUE if l.get("ok", true) else Color("8a8060")
		var h := HBoxContainer.new()
		var a := _texto(("▶ " if marcado else "   ") + String(l["texto"]), 22, cor)
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(_texto(String(l["valor"]), 22, cor))
		col.add_child(h)
	if fim < _lista.size():
		col.add_child(_texto("   ▼ mais", 16, COR_FRACO))

	# detalhes
	var dir := _painel(Vector2(676, 118), Vector2(564, 510))
	var det := VBoxContainer.new()
	det.add_theme_constant_override("separation", 8)
	dir.add_child(det)
	if not _lista.is_empty():
		_detalhes(det, _lista[_cursor])

	var dica := _texto("", 19, Color.WHITE)
	dica.position = Vector2(40, 676)
	var verbo := {"comprar": "comprar", "vender": "vender", "forjar": "forjar"}
	dica.text = "← → trocar aba   ↑ ↓ escolher   Z %s   X sair" % verbo[_abas[_aba]]
	_raiz.add_child(dica)


func _detalhes(det: VBoxContainer, l: Dictionary) -> void:
	var id: String = l["id"]
	var nome := _texto(DadosBatalha.nome_item(id), 28, DadosBatalha.cor_raridade(id) if DadosBatalha.CRISTAIS.has(id) else COR_DESTAQUE)
	det.add_child(nome)
	var tipo := ""
	if DadosBatalha.EQUIPAMENTOS.has(id):
		var eq: Dictionary = DadosBatalha.EQUIPAMENTOS[id]
		var quem: Array = eq["quem"]
		var nomes := []
		for q in quem:
			nomes.append(DadosBatalha.HEROIS[q]["nome"])
		tipo = "%s  ·  %s" % [DadosBatalha.NOME_PARTE[eq["parte"]], "Todos usam" if quem.is_empty() else ", ".join(nomes)]
	elif DadosBatalha.CRISTAIS.has(id):
		tipo = "Cristal de técnica  ·  %s" % DadosBatalha.RARIDADE[DadosBatalha.CRISTAIS[id]["raridade"]]["nome"]
	elif DadosBatalha.ITENS.has(id):
		tipo = "Consumível"
	elif DadosBatalha.MATERIAIS.has(id):
		tipo = "Material"
	det.add_child(_texto(tipo, 19, COR_SECAO))
	var desc := _texto(DadosBatalha.descricao_item(id), 20, Color.WHITE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(530, 0)
	det.add_child(desc)
	det.add_child(_texto("Na bolsa: %d" % _qtd(id), 20, COR_FRACO))
	if l.has("materiais"):
		det.add_child(_texto("Precisa de:", 21, COR_SECAO))
		for m in l["materiais"]:
			var tem := _qtd(m)
			var precisa := int(l["materiais"][m])
			det.add_child(_texto("   %s   %d / %d" % [DadosBatalha.nome_item(m), tem, precisa], 20,
				COR_BOM if tem >= precisa else COR_RUIM))
		det.add_child(_texto("   Ouro   %d / %d" % [mini(Jogo.ouro, int(l["ouro"])), int(l["ouro"])], 20,
			COR_BOM if Jogo.ouro >= int(l["ouro"]) else COR_RUIM))
		if l.get("fusao", false):
			det.add_child(_texto("Três cristais iguais viram um mais raro.", 18, COR_FRACO))


func _painel(pos: Vector2, tamanho: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = COR_JANELA
	s.border_color = COR_BORDA
	s.set_border_width_all(1)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", s)
	p.position = pos
	p.custom_minimum_size = tamanho
	p.size = tamanho
	_raiz.add_child(p)
	return p


func _avisar(t: String, cor := COR_BOM) -> void:
	if cor != COR_BOM:
		Som.efeito("cancelar", -6.0, 0.0)
	_aviso.text = t
	_aviso.add_theme_color_override("font_color", cor)
	_aviso.modulate.a = 1.0
	if _tween_aviso:
		_tween_aviso.kill()
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(2.0)
	_tween_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.6)


func _texto(t: String, tam := 22, cor := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("0a0f2a"))
	l.add_theme_constant_override("outline_size", 5)
	return l
