class_name TelaGrupo
extends CanvasLayer
## Formação do grupo (menu da tecla I > Grupo), no estilo da troca de equipe de Chrono Cross.
## Pedido do usuário (13/12): só 3 lutam (o Ren e mais 2); quem já entrou para a equipe fica
## na reserva e pode voltar ao grupo quando o jogador quiser.
## - em cima: as 3 vagas do grupo (a primeira é sempre do Ren, o líder);
## - embaixo: a reserva. Quem a história tirou do grupo aparece como "Ausente".
## ← → escolhe, Z troca, X volta. Avisa pelo sinal `fechou`. Usa Jogo.equipe_ativa e Jogo.trocar_membro.

signal fechou

const COR_JANELA := Color(0.02, 0.03, 0.06, 0.74)
const COR_BORDA := Color(1.0, 0.85, 0.45, 0.55)
const COR_DESTAQUE := Color("ffd85c")
const COR_TROCA := Color("ff9a5a")
const COR_SECAO := Color("9ad0ff")
const COR_FRACO := Color("a8b0d0")
const COR_BOM := Color("9fffb0")
const ARTE := "res://assets/menu/%s.png"

var _modo := "vaga"      # "vaga" ou "reserva"
var _vaga := 1           # vaga marcada (0 = Ren)
var _cursor_reserva := 0
var _quadro := 0
var _raiz: Control
var _aviso: Label
var _tween_aviso: Tween


func _ready() -> void:
	layer = 106
	process_mode = Node.PROCESS_MODE_ALWAYS
	_quadro = Engine.get_process_frames()
	var fundo := ColorRect.new()
	fundo.color = Color(0.0, 0.0, 0.03, 0.82)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)
	_raiz = Control.new()
	_raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_raiz)
	_aviso = _texto("", 22, COR_BOM)
	_aviso.position = Vector2(40, 650)
	_aviso.size = Vector2(1200, 30)
	add_child(_aviso)
	Som.efeito("confirmar", -6.0, 0.0)
	_desenhar()


func _process(_delta: float) -> void:
	if Engine.get_process_frames() - _quadro < 2:
		return
	var esq := Input.is_action_just_pressed("mover_esquerda") or Input.is_action_just_pressed("mover_cima")
	var dir := Input.is_action_just_pressed("mover_direita") or Input.is_action_just_pressed("mover_baixo")
	var ok := Input.is_action_just_pressed("interagir")
	var volta := Input.is_action_just_pressed("cancelar") or Input.is_action_just_pressed("menu")
	if esq or dir:
		Som.efeito("cursor", -6.0, 0.0)
		var passo := -1 if esq else 1
		if _modo == "vaga":
			_vaga = wrapi(_vaga + passo, 0, DadosBatalha.MAX_GRUPO)
		else:
			_cursor_reserva = wrapi(_cursor_reserva + passo, 0, maxi(1, _reserva().size()))
		_desenhar()
	elif ok:
		_confirmar()
	elif volta:
		Som.efeito("cancelar", -6.0, 0.0)
		if _modo == "reserva":
			_modo = "vaga"
			_desenhar()
		else:
			set_process(false)
			fechou.emit()


func _confirmar() -> void:
	if _modo == "vaga":
		if _vaga == 0:
			_avisar("O Ren lidera o grupo: ele não sai.", Color("ff9a9a"))
			return
		if _reserva().is_empty():
			_avisar("Ninguém na reserva. Quem entrar para a equipe aparece aqui.", Color("ff9a9a"))
			return
		Som.efeito("confirmar", -6.0, 0.0)
		_modo = "reserva"
		_cursor_reserva = 0
		_desenhar()
		return
	var lista := _reserva()
	var id: String = lista[_cursor_reserva]
	if not Jogo.membros_disponiveis().has(id):
		_avisar("%s não está com o grupo agora." % _nome(id), Color("ff9a9a"))
		return
	var ativa := Jogo.equipe_ativa()
	var saiu: String = ativa[_vaga] if _vaga < ativa.size() else ""
	Jogo.trocar_membro(_vaga, id)
	Som.efeito("confirmar", -2.0, 0.0)
	_modo = "vaga"
	_desenhar()
	if saiu != "":
		_avisar("%s entrou no grupo. %s foi para a reserva." % [_nome(id), _nome(saiu)])
	else:
		_avisar("%s entrou no grupo." % _nome(id))


## Reserva: primeiro quem pode entrar, depois quem a história tirou (ausente).
func _reserva() -> Array:
	var ativa := Jogo.equipe_ativa()
	var disp := Jogo.membros_disponiveis()
	var lista := disp.filter(func(id): return not ativa.has(id))
	for id in Jogo.membros_conhecidos():
		if not disp.has(id):
			lista.append(id)
	return lista


# ======================================================================= desenho

func _desenhar() -> void:
	for f in _raiz.get_children():
		f.queue_free()
	var titulo := _texto("Formação do Grupo", 40, COR_DESTAQUE)
	titulo.position = Vector2(40, 16)
	_raiz.add_child(titulo)
	var sub := _texto("Só 3 entram na luta: o Ren e mais dois. Quem fica na reserva ganha metade da experiência.", 19, COR_FRACO)
	sub.position = Vector2(42, 68)
	_raiz.add_child(sub)

	# --- as 3 vagas do grupo
	var ativa := Jogo.equipe_ativa()
	for i in DadosBatalha.MAX_GRUPO:
		var id: String = ativa[i] if i < ativa.size() else ""
		var marcada := i == _vaga
		var borda := COR_TROCA if (marcada and _modo == "reserva") else (COR_DESTAQUE if marcada else COR_BORDA)
		var p := _painel(Vector2(40 + i * 408, 106), Vector2(384, 400), borda, marcada)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 2)
		p.add_child(col)
		var cab := HBoxContainer.new()
		col.add_child(cab)
		var rot := _texto("Vaga %d" % (i + 1), 18, COR_SECAO)
		rot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cab.add_child(rot)
		cab.add_child(_texto("Líder" if i == 0 else ("Trocar ▼" if marcada and _modo == "reserva" else ""), 18,
			COR_DESTAQUE if i == 0 else COR_TROCA))
		if id == "":
			var vazio := _texto("— vaga livre —", 24, COR_FRACO)
			vazio.custom_minimum_size = Vector2(340, 300)
			vazio.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			vazio.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			col.add_child(vazio)
			continue
		col.add_child(_arte(id, Vector2(340, 236)))
		col.add_child(_centro(_texto(_nome(id), 30, COR_DESTAQUE if marcada else Color.WHITE)))
		col.add_child(_centro(_texto(_info(id), 18, COR_FRACO)))
		col.add_child(_centro(_texto(_vida(id), 18, Color.WHITE)))

	# --- reserva
	var rot_res := _texto("Reserva", 26, COR_SECAO)
	rot_res.position = Vector2(42, 516)
	_raiz.add_child(rot_res)
	var lista := _reserva()
	if lista.is_empty():
		var nada := _texto("Ninguém na reserva ainda. Quem entrar para a equipe e não couber no grupo fica aqui.", 20, COR_FRACO)
		nada.position = Vector2(42, 560)
		_raiz.add_child(nada)
	for i in lista.size():
		var id: String = lista[i]
		var disp := Jogo.membros_disponiveis().has(id)
		var marcada := _modo == "reserva" and i == _cursor_reserva
		var p := _painel(Vector2(160 + i * 300, 512), Vector2(284, 130), COR_DESTAQUE if marcada else COR_BORDA, marcada)
		var linha := HBoxContainer.new()
		linha.add_theme_constant_override("separation", 10)
		p.add_child(linha)
		var arte := _arte(id, Vector2(70, 106))
		if not disp:
			arte.modulate = Color(0.45, 0.45, 0.5)
		linha.add_child(arte)
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 0)
		linha.add_child(col)
		col.add_child(_texto(_nome(id), 24, COR_DESTAQUE if marcada else (Color.WHITE if disp else COR_FRACO)))
		col.add_child(_texto(_info(id), 16, COR_FRACO))
		col.add_child(_texto(_vida(id) if disp else "Ausente (história)", 16, Color.WHITE if disp else Color("ff9a9a")))

	var dica := _texto("", 19, Color.WHITE)
	dica.position = Vector2(40, 684)
	if _modo == "vaga":
		dica.text = "← → escolher a vaga   Z trocar quem está nela   X voltar ao menu"
	else:
		dica.text = "← → escolher quem entra na Vaga %d   Z confirmar   X voltar" % (_vaga + 1)
	_raiz.add_child(dica)


func _nome(id: String) -> String:
	return String(DadosBatalha.HEROIS[id]["nome"])


func _info(id: String) -> String:
	return "Nível %d   ·   %s" % [int(Jogo.dados_heroi(id).get("nivel", 1)), DadosBatalha.HEROIS[id]["elemento"]]


func _vida(id: String) -> String:
	var d := Jogo.dados_heroi(id)
	var f := DadosBatalha.ficha_heroi(id, int(d.get("nivel", 1)))
	var pv := int(d.get("pv", -1))
	var pm := int(d.get("pm", -1))
	return "PV %d/%d   PM %d/%d" % [int(f["pv"]) if pv < 0 else pv, int(f["pv"]), int(f["pm"]) if pm < 0 else pm, int(f["pm"])]


func _arte(id: String, tamanho: Vector2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(ARTE % id) if ResourceLoader.exists(ARTE % id) else null
	t.custom_minimum_size = tamanho
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return t


func _centro(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.custom_minimum_size.x = 340
	return l


func _painel(pos: Vector2, tamanho: Vector2, borda: Color, destaque: bool) -> PanelContainer:
	var p := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = COR_JANELA if not destaque else Color(0.16, 0.14, 0.08, 0.82)
	s.border_color = borda
	s.set_border_width_all(2 if destaque else 1)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(12)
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
