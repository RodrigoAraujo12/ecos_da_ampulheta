extends Node2D
## Ato I, fim da Parte 1: o grupo volta ao Presente pela Fenda, de noite, na frente
## da Catedral em ruínas. Primeira cena de acampamento: o jogador escolhe com quem
## conversar (cada conversa uma vez) e depois dorme. De manhã, os guardas prendem o Ren.
## Acontece quando `ato1_abade_vencido` é true e `ato1_fogueira` ainda não.
## O nó fica no lugar da fogueira. Os textos estão aqui embaixo: edite à vontade.

const TEX_IARA := preload("res://assets/personagens/lara_voss_andar.png")
const TEX_TOBIAS := preload("res://assets/personagens/tobias_andar.png")
const TEX_GUARDA := preload("res://assets/personagens/soldado_coroas_andar.png")

const CHEGADA := """
* Os três caem na grama. Estrelas. Na frente deles, a Catedral do Ponteiro... velha, com o relógio parado.
Tobias: Essa é... a minha Catedral? Está tão velha. O que aconteceu com ela?
Ren: Trezentos anos, Tobias. Bem-vindo ao meu tempo.
Tobias: Trezentos anos. Então a Ana...
Iara: Vamos acender um fogo. Ninguém vai a lugar nenhum essa noite.
"""

const CONVERSAS := {
	"tobias": ["Conversar com o Tobias", """
Ren: Você está bem?
Tobias: Eu não durmo, não como, não sinto frio. Mas hoje lembrei de um nome. Isso é mais do que eu tinha ontem.
Tobias: Se a Ordem ainda existe no seu tempo, eu vou com vocês. Até achar o resto de mim.
Ren: Então está combinado. Equipe de três.
"""],
	"iara": ["Conversar com a Iara", """
Ren: Na torre, quando você me viu pela primeira vez... você disse "não pode ser". Por quê?
Iara: ...
Iara: Porque de onde eu venho, Ren, você não existe. Não mais.
Ren: Como assim?
Iara: Hoje não. Eu prometo que conto. Só que hoje não.
* Iara olha para o fogo e não diz mais nada.
"""],
	"fragmento": ["Olhar o fragmento", """
* O fragmento pulsa na mão do Ren no mesmo ritmo do coração dele.
* Por um instante, o fogo da fogueira para no ar. E volta a se mexer.
Ren: ...Isso fui eu?
"""],
}

const MANHA := """
* Manhã. Passos de botas na grama.
Guarda: Ren Altair! Em nome do rei, você está preso.
Ren: Preso? Por quê?
Guarda: Pelo sequestro de uma moça que ninguém na vila conhece. E por invadir a Torre do Relógio.
Iara: Sequestro? Ele não sequestrou ninguém!
Guarda: E você, mocinha, não existe em nenhum registro do reino. E esse... cavaleiro?
Tobias: Sou um cavaleiro do seu rei, soldado. Só que de três séculos atrás. Abaixe a lança.
"""

var _noite: CanvasModulate
var _luz: PointLight2D
var _fogo: Node2D
var _figurantes: Array[Node2D] = []
var _tempo := 0.0


func _ready() -> void:
	if Jogo.flags.get("ato1_parte1_fim", false) and not Jogo.flags.get("ato1_julgamento", false):
		# save antigo, do fim da Parte 1: segue direto para o julgamento (Parte 2)
		Jogo.trocar_cenario.call_deferred("res://cenas/cenarios/castelo_trono.tscn", "julgamento")
		queue_free()
		return
	if not Jogo.flags.get("ato1_abade_vencido", false) or Jogo.flags.get("ato1_fogueira", false):
		queue_free()
		return
	_montar_noite()
	_rodar.call_deferred()


func _process(delta: float) -> void:
	_tempo += delta
	if _luz:
		_luz.energy = 1.05 + sin(_tempo * 9.0) * 0.08 + sin(_tempo * 23.0) * 0.05


func _montar_noite() -> void:
	Jogo.hora = 21.0
	_noite = CanvasModulate.new()
	_noite.color = Color(0.2, 0.22, 0.42)
	get_parent().add_child.call_deferred(_noite)
	_luz = PointLight2D.new()
	var g := GradientTexture2D.new()
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(0.5, 0.0)
	g.width = 256
	g.height = 256
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.75, 0.4, 1.0))
	grad.set_color(1, Color(1.0, 0.5, 0.2, 0.0))
	g.gradient = grad
	_luz.texture = g
	_luz.texture_scale = 1.7
	_luz.position = Vector2(0, -20)
	add_child(_luz)
	_fogo = FogueiraAnimada.new()
	_fogo.scale = Vector2.ONE * 0.85
	add_child(_fogo)


func _figurante(tex: Texture2D, pos: Vector2, olhar: Vector2, offset_y := -62.0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = 5
	s.vframes = 3
	s.offset = Vector2(0, offset_y)
	var d := olhar - pos
	if absf(d.x) > absf(d.y):
		s.frame = 1 * 5 + 4
		s.flip_h = d.x > 0.0
	else:
		s.frame = (2 if d.y < 0.0 else 0) * 5 + 4
	s.position = pos
	# mesmo tamanho dos personagens deste cenário (o Cais usa 0,7)
	var cena := get_tree().current_scene
	if "escala_personagens" in cena:
		s.scale = Vector2.ONE * float(cena.escala_personagens)
		s.set_meta("escala_cenario", cena.escala_personagens)
	cena.get_node("Mundo").add_child(s)
	_figurantes.append(s)
	return s


func _rodar() -> void:
	Som.musica("ninar")
	await get_tree().process_frame
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	# os seguidores viram figurantes sentados em volta do fogo
	for s in get_tree().get_nodes_in_group("equipe"):
		s.visible = false
	var fogo_pos := global_position
	if jogador:
		jogador.global_position = fogo_pos + Vector2(-80, 30)
		if jogador.has_method("reiniciar_rastro"):
			jogador.reiniciar_rastro()
	_figurante(TEX_IARA, fogo_pos + Vector2(80, 30), fogo_pos, -50.0)
	_figurante(TEX_TOBIAS, fogo_pos + Vector2(0, -60), fogo_pos)
	while Jogo.em_transicao:
		await get_tree().process_frame
	Jogo.em_transicao = true
	await Dialogo.falar(Roteiro.ler(CHEGADA))
	if Jogo.salvar():
		Jogo.mostrar_aviso("Jogo salvo.")

	var feitas := {}
	while true:
		var opcoes := []
		for id in CONVERSAS:
			if not feitas.has(id):
				opcoes.append([id, CONVERSAS[id][0]])
		opcoes.append(["dormir", "Dormir"])
		var escolha: String = await _menu(opcoes)
		if escolha == "dormir":
			break
		feitas[escolha] = true
		await Dialogo.falar(Roteiro.ler(CONVERSAS[escolha][1]))

	# manhã
	await Jogo.escurecer()
	_noite.queue_free()
	_noite = null
	_luz.queue_free()
	_luz = null
	_fogo.queue_free()
	_fogo = null
	var guarda := _figurante(TEX_GUARDA, fogo_pos + Vector2(-360, 70), fogo_pos)
	await get_tree().create_timer(0.6).timeout
	await Jogo.clarear()
	# o guarda chega andando de verdade (quadros da caminhada), não deslizando
	await _andar_ate(guarda, fogo_pos + Vector2(-160, 40), 110.0)
	await Dialogo.falar(Roteiro.ler(MANHA))
	Jogo.flags["ato1_fogueira"] = true
	Jogo.flags["ato1_parte1_fim"] = true
	await Jogo.mostrar_titulo("Fim do Ato I, Parte 1\nContinua em: O Julgamento", 3.5)
	for s in _figurantes:
		s.queue_free()
	for s in get_tree().get_nodes_in_group("equipe"):
		s.visible = true
	Jogo.em_transicao = false
	if Jogo.salvar():
		Jogo.mostrar_aviso("Jogo salvo.")
	Jogo.trocar_cenario("res://cenas/cenarios/castelo_trono.tscn", "julgamento")
	queue_free()


## Leva um figurante até `destino` a `velocidade` px/s, tocando a animação de
## caminhada da folha 5 x 3 (veja animacao_andar.gd). No fim ele fica parado
## olhando para a direção em que andou.
func _andar_ate(s: Sprite2D, destino: Vector2, velocidade := 110.0) -> void:
	var anim := AnimacaoAndar.new()
	anim.quadros_por_segundo = 7.0
	while is_instance_valid(s) and s.position.distance_to(destino) > 1.0:
		var delta := get_process_delta_time()
		var dir := (destino - s.position).normalized()
		anim.atualizar(s, dir, delta)
		s.position = s.position.move_toward(destino, velocidade * delta)
		await get_tree().process_frame
	if is_instance_valid(s):
		s.position = destino
		anim.atualizar(s, Vector2.ZERO, 0.0)


## Menu simples de escolha (setas + Z). Retorna o id escolhido.
func _menu(opcoes: Array) -> String:
	var camada := CanvasLayer.new()
	camada.layer = 85
	add_child(camada)
	var caixa := PanelContainer.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("1b2a6b")
	estilo.border_color = Color("e8e8f0")
	estilo.set_border_width_all(3)
	estilo.set_corner_radius_all(8)
	estilo.set_content_margin_all(14)
	caixa.add_theme_stylebox_override("panel", estilo)
	caixa.position = Vector2(440, 200)
	caixa.custom_minimum_size = Vector2(400, 0)
	camada.add_child(caixa)
	var col := VBoxContainer.new()
	caixa.add_child(col)
	var titulo := Label.new()
	titulo.text = "Na fogueira..."
	titulo.add_theme_color_override("font_color", Color("ffd85c"))
	titulo.add_theme_font_size_override("font_size", 24)
	col.add_child(titulo)
	var linhas: Array[Label] = []
	for o in opcoes:
		var l := Label.new()
		l.add_theme_font_size_override("font_size", 24)
		col.add_child(l)
		linhas.append(l)
	var i := 0
	await get_tree().process_frame
	while true:
		for k in linhas.size():
			linhas[k].text = ("▶ " if k == i else "   ") + String(opcoes[k][1])
			linhas[k].add_theme_color_override("font_color", Color("ffd85c") if k == i else Color.WHITE)
		await get_tree().process_frame
		if Input.is_action_just_pressed("mover_cima"):
			i = wrapi(i - 1, 0, opcoes.size())
		elif Input.is_action_just_pressed("mover_baixo"):
			i = wrapi(i + 1, 0, opcoes.size())
		elif Input.is_action_just_pressed("interagir") and not Dialogo.ocupado():
			break
	camada.queue_free()
	return opcoes[i][0]
