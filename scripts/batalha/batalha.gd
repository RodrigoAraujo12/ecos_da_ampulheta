class_name Batalha
extends CanvasLayer
## Tela de batalha separada (estilo Chrono Cross), por turnos com barra de tempo (ATB).
## Criada por Jogo.batalha(...): não precisa colocar em nenhum cenário.
##
## Regras (do documento de mecânicas):
## - cada lutador tem uma barra de 0 a 100 que enche com (Velocidade + 10) x 2 por segundo;
##   cheia = é a vez dele. Modo Espera: o tempo para enquanto o menu está aberto.
## - Barra de Areia (só com o Ren): enche quando o grupo acerta ou apanha; gasta em
##   Adiantar (aliado +50 na barra), ação livre, uma vez por turno.
## - Campo de elementos: as 3 últimas TÉCNICAS com elemento (ataque básico não pinta, 08/12). Cada casa do mesmo elemento
##   dá +10%; cada casa do elemento que vence o seu, -10%. Campo todo da cor do herói
##   libera o Eco dele.
## Os números ficam em dados_batalha.gd.

signal terminou(resultado: String)   # "vitoria", "derrota" ou "fuga"
signal _escolheu(valor)

## Interface em "vidro escuro" (escolha do usuário, 08/12): janela preta transparente e borda dourada fina.
const COR_JANELA := Color(0.02, 0.03, 0.06, 0.62)
const COR_BORDA := Color(1.0, 0.85, 0.45, 0.55)
const COR_DESTAQUE := Color("ffd85c")

const POS_HEROIS := [Vector2(1010, 470), Vector2(1125, 355), Vector2(1170, 520), Vector2(1225, 440)]
const POS_INIMIGOS := {
	1: [Vector2(330, 450)],
	2: [Vector2(380, 360), Vector2(250, 480)],
	3: [Vector2(410, 330), Vector2(240, 410), Vector2(410, 500)],
	4: [Vector2(420, 320), Vector2(250, 360), Vector2(420, 490), Vector2(250, 500)],
}

var opcoes: Dictionary = {}
var herois: Array = []
var inimigos: Array = []
var areia := 0
var campo: Array = []            # elementos, o mais novo primeiro (máx. 3)
var prontos: Array = []
var acao_em_andamento := false
var menu_aberto := false
var acabou := false
var areia_usada := false
var _modo_entrada := ""          # "", "lista", "alvo", "confirmar"
var _lista_itens: Array = []
var _lista_indice := 0
var _alvos: Array = []
var _alvo_indice := 0
var _quadro_abriu := 0
var _ganhos := {"xp": 0, "ouro": 0, "pt": 0, "itens": {}}
var _tempo_fila := 0.0
var _turnos_do_grupo := 0
var _reforco_feito := false
var _espectador: Sprite2D = null
## onde fica quem assiste à fase 1 (atrás, à esquerda do chefe)
const POS_ESPECTADOR := Vector2(120, 330)

# interface
var _mundo: Node2D
var _fundo: TextureRect
var _arena: ArenaBatalha
var _menu_caixa: PanelContainer
var _menu_titulo: Label
var _menu_linhas: VBoxContainer
var _status: VBoxContainer
var _linhas_status: Dictionary = {}
var _fila: HBoxContainer
var _areia_barras: Array = []
var _campo_relogio: CampoElementos
var _ultima_tecnica := {"heroi": null, "elemento": ""}   # para o bônus de combo
var _mult_combo := 1.0
var _etiquetas := {}   # Combatente -> EtiquetaElemento embaixo dos pés
var _mensagem: Label
var _cursor: Label
var _painel_fim: PanelContainer


# ======================================================================= início

func iniciar(lista_inimigos: Array, p_opcoes: Dictionary, fundo: Texture2D) -> void:
	opcoes = p_opcoes
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar_fundo(fundo, lista_inimigos)
	_mundo = Node2D.new()
	add_child(_mundo)

	# heróis
	_mundo.y_sort_enabled = true
	var ids: Array = Jogo.grupo_em_batalha(opcoes.get("convidados", []))
	for i in ids.size():
		_novo_heroi(ids[i], i)

	# inimigos
	var posicoes: Array = POS_INIMIGOS.get(lista_inimigos.size(), POS_INIMIGOS[4])
	for i in lista_inimigos.size():
		var id: String = lista_inimigos[i]
		var c := Combatente.new()
		c.preparar(id, DadosBatalha.INIMIGOS[id].duplicate(true), true)
		if c.ficha.get("pendurado", false):
			c.position = Vector2(310, -40)   # pivô acima da tela; o corpo desce "queda" (ver DadosBatalha)
		else:
			c.position = posicoes[i % posicoes.size()]
		if lista_inimigos.count(id) > 1:
			var letra: String = "ABCD"[lista_inimigos.slice(0, i + 1).count(id) - 1]
			c.nome += " " + letra
			c.curto += " " + letra
		_mundo.add_child(c)
		inimigos.append(c)
		_reforcar_chefe(c)
		_preparar_truque(c)

	# barras de tempo iniciais
	var historia: bool = opcoes.get("historia", false)
	for c in herois + inimigos:
		c.barra = 0.0 if historia else randf_range(0.0, 30.0)

	# fase 1 de um chefe em duas fases: o próximo chefe assiste de longe (sem lutar)
	if opcoes.has("fase2"):
		_espectador = _novo_espectador(String(opcoes["fase2"]["id"]))

	var tem_chefe := inimigos.any(func(e): return e.ficha.get("chefe", false))
	Som.musica(_musica_da_batalha(tem_chefe), true)

	_montar_interface()
	_atualizar_interface()
	_animar_entrada()


func _novo_heroi(id: String, i: int) -> Combatente:
	var dados: Dictionary = Jogo.dados_heroi(id)
	var c := Combatente.new()
	c.preparar(id, DadosBatalha.ficha_heroi(id, int(dados.get("nivel", 1))), false)
	if int(dados.get("pv", -1)) >= 0:
		c.pv = clampi(int(dados["pv"]), 1, c.pv_max)
	if int(dados.get("pm", -1)) >= 0:
		c.pm = clampi(int(dados["pm"]), 0, c.pm_max)
	c.position = POS_HEROIS[i % POS_HEROIS.size()]
	_mundo.add_child(c)
	herois.append(c)
	return c


## Figura parada de quem entra na fase 2 (mesma folha e escala da luta, quadro parado).
func _novo_espectador(id: String) -> Sprite2D:
	var f: Dictionary = DadosBatalha.INIMIGOS[id]
	var tex: Texture2D = load(f["folha"])
	var s := Sprite2D.new()
	s.texture = tex
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.hframes = int(f.get("quadros", 1))
	s.frame = int(f.get("q_parado", 0))
	s.scale = Vector2.ONE * float(f.get("escala", 1.6))
	s.offset = Vector2(0, -tex.get_height() / 2.0)
	s.position = POS_ESPECTADOR
	_mundo.add_child(s)
	return s


func _novo_inimigo(id: String, pos: Vector2) -> Combatente:
	var c := Combatente.new()
	c.preparar(id, DadosBatalha.INIMIGOS[id].duplicate(true), true)
	c.position = pos
	_mundo.add_child(c)
	inimigos.append(c)
	_reforcar_chefe(c)
	_preparar_truque(c)
	return c


## Chefes que são criaturas/máquinas grandes aparecem CHEFE_ESCALA vezes maiores que a ficha,
## até CHEFE_ALTURA_MAX pixels de altura. Chefes humanos (o Abade) ficam do tamanho normal.
const CHEFES_GIGANTES := ["guardiao_domo", "rainha_hoela", "pendulo"]
const CHEFE_ESCALA := 1.5
const CHEFE_ALTURA_MAX := 420.0

## Chefes mais difíceis (pedido do usuário, 13/12): mais PV que a ficha (ver DadosBatalha.CHEFE_*).
func _reforcar_chefe(c: Combatente) -> void:
	if not c.ficha.get("chefe", false):
		return
	c.pv_max = int(round(c.pv_max * DadosBatalha.CHEFE_MULT_PV))
	c.pv = c.pv_max
	# chefe bem maior que os heróis (pedido do Rodrigo, 18/12), sem passar do topo da tela
	if c.id in CHEFES_GIGANTES and not c.ficha.get("pendurado", false) and c.sprite and c.sprite.texture:
		var alt := float(c.sprite.texture.get_height()) / float(c.sprite.vframes) * c.sprite.scale.y
		var mult := minf(CHEFE_ESCALA, float(c.ficha.get("altura_max", CHEFE_ALTURA_MAX)) / maxf(alt, 1.0))
		if mult > 1.0:
			c.sprite.scale *= mult


## Multiplicador de dano de quem ataca: chefe bate mais forte, e mais ainda em Fúria.
func _mult_chefe(at: Combatente) -> float:
	if not at.e_inimigo or not at.ficha.get("chefe", false):
		return 1.0
	return DadosBatalha.CHEFE_MULT_DANO * (DadosBatalha.CHEFE_FURIA_DANO if at.extra.get("furia", false) else 1.0)


## Abaixo de metade do PV o chefe entra em Fúria (uma vez por luta): fica mais rápido e mais forte.
func _talvez_furia(alvo: Combatente) -> void:
	if not alvo.e_inimigo or not alvo.vivo or not alvo.ficha.get("chefe", false) or alvo.extra.get("furia", false):
		return
	if float(alvo.pv) > float(alvo.pv_max) * DadosBatalha.CHEFE_FURIA_PV:
		return
	alvo.extra["furia"] = true
	alvo.sprite.self_modulate = alvo.sprite.self_modulate * Color(1.0, 0.72, 0.72)
	alvo.fx("boss-roar-wave", alvo.ponto_mira(), 3.0, Color(1, 0.5, 0.4))
	alvo.numero("FÚRIA!", Color("ff6a5a"), true)
	await Jogo.piscar(Color(0.8, 0.1, 0.1), 0.3)
	await _avisar("%s entra em FÚRIA! Agora é mais rápido e bate mais forte." % alvo.nome, 1.6)


func _preparar_truque(c: Combatente) -> void:
	match c.ficha.get("truque", ""):
		"badalada":
			c.extra["contagem"] = 3
			c.extra["travas"] = 0
		"varredura", "guardiao":
			c.extra["contagem"] = 3
		"balanco":
			c.extra["balanco"] = 0


## Mostra as dicas de cada truque só na primeira luta.
func _ja_avisou(truque: String) -> bool:
	var chave := "dica_" + truque
	if Jogo.flags.get(chave, false):
		return true
	Jogo.flags[chave] = true
	return false


func _animar_entrada() -> void:
	acao_em_andamento = true
	for c in herois + inimigos:
		c.modulate.a = 0.0
	var t := create_tween().set_parallel()
	for c in herois:
		var destino: Vector2 = c.position
		c.position += Vector2(260, 0)
		t.tween_property(c, "position", destino, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		t.tween_property(c, "modulate:a", 1.0, 0.3)
	for c in inimigos:
		t.tween_property(c, "modulate:a", 1.0, 0.5)
	await t.finished
	for c in herois + inimigos:
		c._base = c.position
	var nomes := []
	for c in inimigos:
		nomes.append(c.nome)
	await _avisar(", ".join(nomes) + "!", 1.0)
	for c in inimigos:
		match c.ficha.get("truque", ""):
			"badalada":
				await _avisar("O ponteiro no peito da Sentinela anda a cada turno dela.\nQuando chegar ao 12, vem a BADALADA, que acerta todo o grupo!", 3.2)
			"varredura":
				await _avisar("O Abade comanda o pêndulo de longe, fora de alcance.\nA cada 3 turnos do pêndulo vem a VARREDURA, que acerta todo o grupo. Olhe a fila!", 3.4)
			"armadura":
				if not _ja_avisou("armadura"):
					await _avisar("A armadura do Cavaleiro Oco é grossa demais.\nDizem que o Fogo derrete as juntas dela...", 2.6)
			"vidro":
				if not _ja_avisou("vidro"):
					await _avisar("Vidro grosso: golpes fracos quase não ferem a Gárgula... mas cada golpe físico a racha.", 2.6)
			"guardiao":
				await _avisar("O olho roxo do Guardião conta os turnos: a cada 3, vem a VARREDURA DE SEGURANÇA em todos.\nUm golpe de Luz no olho deixa ele atordoado!", 3.4)
			"contra":
				if not _ja_avisou("contra"):
					await _avisar("A Gota Suspensa é de vidro afiado: só age quando alguém bate nela.\nGolpes de Luz e magia não levam o contra-ataque.", 3.0)
			"imitacao":
				if not _ja_avisou("imitacao"):
					await _avisar("O Eco Cinzento copia: devolve ao grupo a última técnica que levou.", 2.6)
			"balanco":
				if not _ja_avisou("balanco"):
					await _avisar("O Morcego-Pêndulo balança num ritmo: ataca a cada 2 turnos dele.\nQuando a fila mostrar MERGULHO, Defenda!", 3.0)
	acao_em_andamento = false


# ======================================================================= laço

func _process(delta: float) -> void:
	if Jogo.config_aberta:
		return   # a tela de configurações (F1) está aberta: o tempo da luta para
	_trapaca_invencivel()
	_tratar_entrada()
	if acabou:
		return
	_tempo_fila -= delta
	if _tempo_fila <= 0.0:
		_tempo_fila = 0.15
		_atualizar_interface()
	if acao_em_andamento or menu_aberto:
		return

	for c in herois + inimigos:
		if not c.vivo or prontos.has(c):
			continue
		c.barra += (float(c.atributo("velocidade")) + 10.0) * 2.0 * c.mult_velocidade() * delta
		if c.barra >= 100.0:
			c.barra = 100.0
			prontos.append(c)

	while not prontos.is_empty() and not prontos[0].vivo:
		prontos.pop_front()
	if prontos.is_empty():
		return
	var vez: Combatente = prontos.pop_front()
	if vez.e_inimigo:
		_vez_do_inimigo(vez)
	else:
		_vez_do_heroi(vez)


## Trapaça F4: PM e Areia sempre cheios (o dano é zerado em _causar_dano).
func _trapaca_invencivel() -> void:
	if not Jogo.trapacas["invencivel"] or acabou:
		return
	for h in herois:
		h.pm = h.pm_max
	if _tem_ren():
		areia = DadosBatalha.AREIA_MAX


func _fim_do_turno(c: Combatente) -> void:
	c.barra = 30.0 if c.defendendo else 0.0
	# recarga das técnicas: conta os turnos de quem usou
	var rec: Dictionary = c.extra.get("recarga", {})
	for tid in rec.keys():
		rec[tid] = int(rec[tid]) - 1
		if int(rec[tid]) <= 0:
			rec.erase(tid)
	# estados com duração (contam os turnos de quem os tem)
	for estado in ["juramento", "muralha", "lento", "rapido", "analisado"]:
		if c.estados.has(estado):
			c.estados[estado] -= 1
			if c.estados[estado] <= 0:
				c.estados.erase(estado)
	# estados que tiram vida no fim do turno
	if c.vivo and c.estados.has("queimadura"):
		var v := maxi(1, int(c.pv_max * 0.08))
		await _causar_dano(c, v, false, Color("ff9a5a"))
		c.estados["queimadura"] -= 1
		if c.estados["queimadura"] <= 0:
			c.estados.erase("queimadura")
	_verificar_fim()


# ======================================================================= heróis

func _vez_do_heroi(c: Combatente) -> void:
	menu_aberto = true
	areia_usada = false
	c.defendendo = false
	_destacar_heroi(c)
	while true:
		var itens := []
		itens.append({"texto": "Atacar", "id": "atacar"})
		itens.append({"texto": "Técnica", "id": "tecnica"})
		if _tem_ren():
			var ok := areia >= 100 and not areia_usada
			itens.append({"texto": "Areia", "id": "areia", "ok": ok})
		itens.append({"texto": "Item", "id": "item", "ok": _tem_algum_item()})
		itens.append({"texto": "Defender", "id": "defender"})
		if not opcoes.get("sem_fuga", false):
			itens.append({"texto": "Fugir", "id": "fugir"})
		var escolha = await _escolher_na_lista(c.nome, itens, false)
		if escolha == null:
			continue
		var feito := false
		match String(escolha):
			"atacar":
				var alvo = await _escolher_alvo(_inimigos_vivos(), "unico")
				if alvo != null:
					_fechar_menu()
					await _ataque_fisico(c, alvo[0])
					feito = true
			"tecnica":
				feito = await _menu_tecnicas(c)
			"areia":
				await _menu_areia(c)
			"item":
				feito = await _menu_itens(c)
			"defender":
				_fechar_menu()
				c.defendendo = true
				if c.ficha.has("fx_defesa"):
					var esc := c.fx(String(c.ficha["fx_defesa"]), c.global_position, 2.2, Color(1, 1, 1, 0.85), true)
					get_tree().create_timer(1.4).timeout.connect(esc.queue_free)
				await _avisar("%s se defende." % c.nome, 0.7)
				feito = true
			"fugir":
				_fechar_menu()
				if await _tentar_fugir():
					return
				feito = true
		if feito or acabou:
			break
	_destacar_heroi(null)
	if not acabou:
		await _fim_do_turno(c)
		_turnos_do_grupo += 1
		await _talvez_reforco()
	menu_aberto = false


## Reforço no meio da luta (ex.: o Tobias na Ponte de Brann).
## opcoes["reforco"] = {"turno": 3, "id": "tobias", "falas": "roteiro..."}
func _talvez_reforco() -> void:
	var r: Dictionary = opcoes.get("reforco", {})
	if r.is_empty() or _reforco_feito or acabou or _turnos_do_grupo < int(r.get("turno", 3)):
		return
	_reforco_feito = true
	if r.has("falas"):
		await Dialogo.falar(Roteiro.ler(r["falas"]))
	var c := _novo_heroi(r["id"], herois.size())
	_adicionar_linha_status(c)
	var destino := c.position
	c.position += Vector2(300, 0)
	c._base = destino
	c.barra = 100.0
	var t := create_tween()
	t.tween_property(c, "position", destino, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await t.finished
	await _avisar("%s entrou na luta!" % c.nome, 1.0)


func _menu_tecnicas(c: Combatente) -> bool:
	var itens := []
	var lista: Array = c.ficha.get("tecnicas", []).duplicate()
	var eco: String = DadosBatalha.ECO_DO_HEROI.get(c.id, "")
	if eco != "" and _campo_cheio_de(c.ficha["elemento"]):
		lista.push_front(eco)
	for tid in lista:
		var t: Dictionary = DadosBatalha.TECNICAS[tid]
		if int(c.ficha.get("nivel", 1)) < int(t.get("nivel", 1)):
			continue
		# ◆ = técnica de cristal equipado; ⌛ = em recarga (turnos que faltam)
		var espera := _recarga(c, tid)
		var custo := ("⌛%d" % espera) if espera > 0 else ("%d PM" % int(t["pm"]))
		var dica: String = t.get("descricao", "")
		if espera > 0:
			dica = "Em recarga: volta em %d turno%s de %s." % [espera, "s" if espera > 1 else "", c.nome]
		elif int(t.get("recarga", 0)) > 0:
			dica += "  (Recarga: %d turno%s.)" % [int(t["recarga"]), "s" if int(t["recarga"]) > 1 else ""]
		itens.append({"texto": "%s%s  (%s)" % ["◆ " if t.get("cristal", false) else "", t["nome"], custo], "id": tid,
			"ok": c.pm >= int(t["pm"]) and espera == 0, "dica": dica,
			"cor": _cor_cristal(tid)})
	var escolha = await _escolher_na_lista("Técnicas", itens, true)
	if escolha == null:
		return false
	var tec: Dictionary = DadosBatalha.TECNICAS[escolha]
	if tec["tipo"] == "suporte":
		var alvo_sup: Combatente = null
		if tec.get("alvo", "") != "":
			var cands: Array = _inimigos_vivos() if tec["alvo"] == "inimigo" else herois.filter(func(h): return h.vivo)
			var escolhidos = await _escolher_alvo(cands, "unico")
			if escolhidos == null:
				return false
			alvo_sup = escolhidos[0]
		_fechar_menu()
		await _usar_suporte(c, escolha, alvo_sup)
		return true
	var alvos = await _escolher_alvo(_inimigos_vivos(), tec["area"])
	if alvos == null:
		return false
	_fechar_menu()
	await _usar_tecnica(c, escolha, alvos[0])
	return true


## Cor da raridade do cristal que ensina a técnica (branco se não for de cristal).
func _cor_cristal(tid: String) -> Color:
	for cid in DadosBatalha.CRISTAIS:
		if DadosBatalha.CRISTAIS[cid]["tecnica"] == tid:
			return DadosBatalha.cor_raridade(cid)
	return Color.WHITE


## Turnos que faltam para a técnica voltar (0 = pronta).
func _recarga(c: Combatente, tid: String) -> int:
	return int((c.extra.get("recarga", {}) as Dictionary).get(tid, 0))


## Põe a técnica em recarga (só heróis). +1 porque o fim deste turno já conta um.
func _por_em_recarga(at: Combatente, tid: String) -> void:
	var n := int(DadosBatalha.TECNICAS[tid].get("recarga", 0))
	if at.e_inimigo or n <= 0:
		return
	if not at.extra.has("recarga"):
		at.extra["recarga"] = {}
	at.extra["recarga"][tid] = n + 1


func _usar_suporte(at: Combatente, tid: String, alvo: Combatente = null) -> void:
	var t: Dictionary = DadosBatalha.TECNICAS[tid]
	at.pm -= int(t["pm"])
	_por_em_recarga(at, tid)
	await _avisar("%s usa %s!" % [at.nome, t["nome"]], 0.6)
	at.conjurar(at.ficha.get("elemento", ""))
	await at.animar_tecnica(DadosBatalha.COR_ELEMENTO.get(at.ficha.get("elemento", ""), Color.WHITE))
	match t.get("efeito", ""):
		"analise":
			if alvo:
				Som.efeito("magia_raio", -10.0)
				alvo.fx("lock-on-reticle", alvo.ponto_mira(), 3.0)
				alvo.estados["analisado"] = int(t.get("turnos", 3)) + 1
				alvo.numero("Analisado", Color("ffe14d"))
				var dica: String = DadosBatalha.DICA_TRUQUE.get(alvo.ficha.get("truque", ""), "Nenhum truque especial.")
				await _avisar("%s: PV %d/%d, elemento %s.\n%s" % [alvo.nome, alvo.pv, alvo.pv_max,
						alvo.ficha.get("elemento", "nenhum"), dica], 3.0)
		"corda":
			if alvo:
				Som.efeito("confirmar")
				alvo.fx("buff-arrow", alvo.ponto_mira(), 3.0)
				alvo.fx("haste", alvo.global_position, 2.4)
				alvo.barra = minf(100.0, alvo.barra + 40.0)
				alvo.numero("Corda!", Color("ffe14d"))
				await _avisar("%s ganhou corda extra!" % alvo.nome, 0.9)
		"juramento":
			Som.efeito("bloqueio")
			at.fx("barrier-block", at.ponto_mira(), 3.4)
			at.estados["juramento"] = int(t.get("turnos", 2)) + 1
			at.numero("Juramento", COR_DESTAQUE)
			await _avisar("%s vai receber os golpes no lugar dos aliados." % at.nome, 1.0)
		"pena":
			Som.efeito("cura")
			for h in herois.filter(func(x): return x.vivo):
				h.fx("angel-feathers", h.ponto_mira() + Vector2(0, -40), 2.6)
				h.fx("holy-heal", h.global_position, 2.2)
				var v := mini(int(h.pv_max * 0.3), h.pv_max - h.pv)
				h.pv += v
				h.numero("+%d" % v, Color("9fffb0"))
			await _avisar("Penas brancas caem sobre o grupo.", 0.9)
		"muralha":
			Som.efeito("magia_terra")
			for h in herois.filter(func(x): return x.vivo):
				h.fx("buff-arrow", h.ponto_mira(), 2.6)
				h.estados["muralha"] = int(t.get("turnos", 3)) + (1 if h == at else 0)
				h.numero("+Defesa", Color("9fffb0"))
			await _avisar("O musgo cobre o grupo: +30% de Defesa.", 1.0)


func _menu_areia(c: Combatente) -> void:
	var itens := [{"texto": "Adiantar  (1 carga)", "id": "adiantar", "ok": areia >= 100,
		"dica": "A barra de tempo de um aliado sobe 50. Não gasta o turno."}]
	if Jogo.flags.get("areia_atrasar", false):
		itens.append({"texto": "Atrasar  (1 carga)", "id": "atrasar", "ok": areia >= 100,
			"dica": "A barra de tempo de um inimigo desce 50. Não gasta o turno."})
	var escolha = await _escolher_na_lista("Areia", itens, true)
	if escolha == null:
		return
	if escolha == "adiantar":
		var outros := []
		for h in herois:
			if h.vivo and h != c:
				outros.append(h)
		if outros.is_empty():
			await _avisar("Não há outro aliado para adiantar.", 1.0)
			return
		var alvo = await _escolher_alvo(outros, "unico")
		if alvo == null:
			return
		areia -= 100
		areia_usada = true
		var h: Combatente = alvo[0]
		h.barra = minf(100.0, h.barra + 50.0)
		Som.efeito("areia")
		EfeitoVisual.tocar_ou(_mundo, "fx_areia", "explosion-gold-48", h.ponto_mira(), 144.0)
		h.numero("+50 tempo", COR_DESTAQUE)
		await _avisar("Areia: %s foi adiantado!" % h.nome, 0.8)
		if h.estados.has("marcado"):
			h.estados.erase("marcado")
			for e in inimigos:
				if e.extra.get("marcado") == h:
					e.extra.erase("marcado")
			h.numero("Marca desfeita!", Color("c8a0ff"), true)
			await _avisar("A areia apagou a Hora Marcada de %s!" % h.nome, 1.2)
	elif escolha == "atrasar":
		var alvo = await _escolher_alvo(_inimigos_vivos(), "unico")
		if alvo == null:
			return
		areia -= 100
		areia_usada = true
		var e: Combatente = alvo[0]
		var tira := 25.0 if e.ficha.get("chefe", false) else 50.0
		e.barra = maxf(0.0, e.barra - tira)
		Som.efeito("areia")
		EfeitoVisual.tocar_ou(_mundo, "fx_areia", "explosion-gold-48", e.ponto_mira(), 144.0, Color("9ad0ff"))
		e.numero("-%d tempo" % int(tira), Color("9ad0ff"))
		await _avisar("Areia: %s foi atrasado!" % e.nome, 0.8)


func _menu_itens(c: Combatente) -> bool:
	var itens := []
	for iid in DadosBatalha.ITENS.keys():
		var qtd := int(Jogo.itens.get(iid, 0))
		if qtd > 0:
			var d: Dictionary = DadosBatalha.ITENS[iid]
			itens.append({"texto": "%s  x%d" % [d["nome"], qtd], "id": iid, "dica": d["descricao"]})
	var escolha = await _escolher_na_lista("Itens", itens, true)
	if escolha == null:
		return false
	var d: Dictionary = DadosBatalha.ITENS[escolha]
	# Areia Viva só serve em quem caiu; os outros itens, em quem está de pé
	var reviver := d.has("reviver")
	var cands := herois.filter(func(x): return x.vivo != reviver and not x.fugiu)
	if cands.is_empty():
		await _avisar("Ninguém caído para levantar." if reviver else "Ninguém pode usar isso agora.", 1.0)
		return false
	var alvo = await _escolher_alvo(cands, "unico")
	if alvo == null:
		return false
	_fechar_menu()
	var h: Combatente = alvo[0]
	if not Jogo.trapacas["invencivel"]:   # F4: itens infinitos
		Jogo.itens[escolha] = int(Jogo.itens[escolha]) - 1
	await _avisar("%s usa %s." % [c.nome, d["nome"]], 0.6)
	Som.efeito("cura")
	if reviver:
		h.vivo = true
		h.pv = maxi(1, int(h.pv_max * float(d["reviver"])))
		h.barra = 0.0
		h.animar_levantar()
		h.fx("holy-heal", h.global_position, 2.6)
		h.numero("De pé! +%d" % h.pv, Color("9fffb0"), true)
		await get_tree().create_timer(0.6).timeout
		return true
	h.fx("holy-heal", h.global_position, 2.2)
	h.fx("heal-plus", h.ponto_mira() + Vector2(0, -30), 2.0)
	if d.has("cura_pv"):
		var v := mini(int(d["cura_pv"]), h.pv_max - h.pv)
		h.pv += v
		h.numero("+%d" % v, Color("9fffb0"))
	if d.has("cura_pm"):
		var v := mini(int(d["cura_pm"]), h.pm_max - h.pm)
		h.pm += v
		h.numero("+%d PM" % v, Color("9ad0ff"))
	await get_tree().create_timer(0.5).timeout
	return true


func _tentar_fugir() -> bool:
	var vel_g := 0.0
	var vel_i := 0.0
	for h in herois:
		vel_g += h.atributo("velocidade") / herois.size()
	for e in _inimigos_vivos():
		vel_i += e.atributo("velocidade") / maxf(1.0, _inimigos_vivos().size())
	var chance := clampf(50.0 + 5.0 * (vel_g - vel_i), 10.0, 90.0)
	if randf() * 100.0 < chance:
		await _avisar("O grupo fugiu!", 0.9)
		_terminar("fuga")
		return true
	await _avisar("Não deu para fugir!", 0.9)
	return false


# ======================================================================= ações

func _ataque_fisico(at: Combatente, alvo: Combatente) -> void:
	await _avisar("%s ataca!" % at.nome, 0.35)
	if alvo.extra.get("recuado", false):
		alvo.numero("Longe demais", Color("cccccc"))
		await _avisar("%s recuou: golpes físicos não alcançam. Use técnicas mágicas!" % alvo.nome, 1.2)
		return
	await at.avancar(alvo)
	at.fx_lista(at.ficha.get("fx_golpe", []), alvo)
	var r := _calcular_fisico(at, alvo, 1.0, at.ficha.get("elemento", ""))
	await _aplicar_resultado(at, alvo, r)
	# ataque básico não pinta o campo: só técnicas pintam (pedido do usuário, 08/12)
	await at.voltar()


## Efeito grande dos Ecos: cada elemento tem o seu.
func _efeito_eco(at: Combatente, alvos: Array, elemento: String) -> void:
	await Jogo.piscar(DadosBatalha.COR_ELEMENTO.get(elemento, Color.WHITE), 0.25)
	match elemento:
		"Luz":
			for a in alvos:
				at.raio_de_luz(a.ponto_mira(), 60.0)
				await get_tree().create_timer(0.12).timeout
		"Raio" when at.ficha.has("fx_defesa"):   # Kiro: rajada do braço-canhão em cada alvo
			for a in alvos:
				at.fx_lista([["railgun-shot", 2.4, "meio"], ["laser-impact", 2.6, "meio"]], a)
				at.efeito_em(a.ponto_mira(), DadosBatalha.COR_ELEMENTO.get(elemento, Color.WHITE), elemento, true)
				await get_tree().create_timer(0.12).timeout
		_:
			for a in alvos:
				at.efeito_em(a.ponto_mira(), DadosBatalha.COR_ELEMENTO.get(elemento, Color.WHITE), elemento, true)
				if elemento == "Fogo":
					Som.efeito("explosao", -6.0)
				await get_tree().create_timer(0.12).timeout
	await get_tree().create_timer(0.35).timeout


func _usar_tecnica(at: Combatente, tid: String, alvo: Combatente) -> void:
	var t: Dictionary = DadosBatalha.TECNICAS[tid]
	at.pm -= int(t["pm"])
	_por_em_recarga(at, tid)
	var elemento: String = t.get("elemento", "")
	var cor: Color = DadosBatalha.COR_ELEMENTO.get(elemento, Color.WHITE)
	await _avisar("%s usa %s!" % [at.nome, t["nome"]], 0.6)
	var alvos := _alvos_da_area(alvo, t["area"])
	# combo: mesmo elemento da última técnica de OUTRO herói = +15% de dano
	_mult_combo = 1.0
	if not at.e_inimigo and elemento != "" and not t.get("eco", false):
		var antes = _ultima_tecnica["heroi"]
		if antes != null and antes != at and _ultima_tecnica["elemento"] == elemento:
			_mult_combo = 1.0 + DadosBatalha.BONUS_COMBO
			at.numero("Combo!", COR_DESTAQUE, true)
		_ultima_tecnica = {"heroi": at, "elemento": elemento}
	if t["tipo"] == "fisico" and alvo.extra.get("recuado", false):
		alvo.numero("Longe demais", Color("cccccc"))
		await _avisar("%s recuou: golpes físicos não alcançam." % alvo.nome, 1.0)
	elif t["tipo"] == "fisico":
		await at.avancar(alvo)
		for a in alvos:
			if elemento != "" and not t.get("fx_troca", false):
				at.efeito_em(a.ponto_mira(), cor, elemento)
			elif elemento != "":
				Som.efeito_elemento(elemento)
			at.fx_lista(t.get("fx", []), a)
			var r := _calcular_fisico(at, a, float(t.get("mult", 1.0)), elemento)
			r["tecnica"] = tid
			await _aplicar_resultado(at, a, r)
			if not r["errou"] and t.has("atrasa"):
				_atrasar(a, float(t["atrasa"]))
		await at.voltar()
	else:
		at.conjurar(elemento)
		await at.animar_tecnica(cor)
		var visual: String = t.get("visual", "")
		if t.get("eco", false):
			at.circulo_magico(elemento)
			await _efeito_eco(at, alvos, elemento)
		else:
			if visual == "raio" and elemento != "Raio":   # o Raio já cai do céu no impacto
				for a in alvos:
					at.raio_de_luz(a.ponto_mira())
				await get_tree().create_timer(0.15).timeout
			elif visual == "projetil" or visual == "arco":
				await at.lancar(alvo.ponto_mira(), elemento, visual == "arco", String(t.get("projetil", "")))
			for a in alvos:
				if t.get("fx_troca", false):
					Som.efeito_elemento(elemento)
				else:
					at.efeito_em(a.ponto_mira(), cor, elemento)
				at.fx_lista(t.get("fx", []), a)
			if t.has("som"):
				Som.efeito(String(t["som"]), -2.0)
		await get_tree().create_timer(0.25).timeout
		for a in alvos:
			var r := _calcular_magico(at, a, float(t["poder"]), elemento)
			r["tecnica"] = tid
			await _aplicar_resultado(at, a, r)
			if t.has("estado") and a.vivo and randf() < 0.6:
				a.estados[t["estado"]] = 3
				a.numero("Queimadura", Color("ff9a5a"))
			if t.has("atrasa") and a.vivo:
				_atrasar(a, float(t["atrasa"]))
	if t.has("cura_grupo"):
		for h in herois.filter(func(x): return x.vivo):
			var v := mini(int(h.pv_max * float(t["cura_grupo"])), h.pv_max - h.pv)
			h.pv += v
			h.numero("+%d" % v, Color("9fffb0"))
			h.fx("holy-heal", h.global_position, 2.2)
		Som.efeito("cura")
	_mult_combo = 1.0
	if t.get("eco", false):
		campo.clear()
	else:
		_pintar_campo(elemento)
	if t.has("areia"):
		_ganhar_areia(int(t["areia"]))


func _atrasar(alvo: Combatente, quanto: float) -> void:
	if alvo.ficha.get("chefe", false):
		quanto /= 2.0
	if alvo.ficha.get("truque", "") == "investida" and alvo.extra.get("carregando", false):
		alvo.extra["carregando"] = false
		alvo.sprite.frame = int(alvo.ficha["q_parado"])
		alvo.numero("Investida cancelada!", COR_DESTAQUE, true)
	alvo.barra = maxf(0.0, alvo.barra - quanto)


func _alvos_da_area(alvo: Combatente, area: String) -> Array:
	var vivos := _inimigos_vivos() if alvo.e_inimigo else herois.filter(func(h): return h.vivo)
	match area:
		"todos":
			return vivos
		"linha":
			# o alvo e quem estiver atrás dele (mais longe dos heróis), na mesma faixa
			return vivos.filter(func(o): return o == alvo or (o.position.x <= alvo.position.x and absf(o.position.y - alvo.position.y) < 110.0))
		"circulo":
			return vivos.filter(func(o): return o.position.distance_to(alvo.position) < 170.0)
	return [alvo]


func _calcular_fisico(at: Combatente, alvo: Combatente, mult: float, elemento: String) -> Dictionary:
	var r := {"valor": 0, "critico": false, "errou": false, "fraqueza": false, "elemento": elemento, "fisico": true}
	var acerto := clampf(at.atributo("precisao") - alvo.atributo("evasao"), 10.0, 100.0)
	if randf() * 100.0 > acerto:
		r["errou"] = true
		return r
	var ataque := at.atributo("forca") + at.atributo("arma")
	var dano := ataque * 2.0 * mult * 100.0 / (100.0 + alvo.atributo("defesa"))
	dano *= randf_range(0.9, 1.1) * _mult_chefe(at)
	var m_el := DadosBatalha.mult_elemento(elemento, alvo.ficha.get("elemento", ""))
	r["fraqueza"] = m_el > 1.0
	dano *= m_el * _mult_campo(elemento)
	if alvo.estados.has("analisado"):
		dano *= 1.1
	if randf() * 100.0 < at.atributo("sorte") / 4.0:
		r["critico"] = true
		dano *= 1.5
	if alvo.defendendo:
		dano *= 0.5
	r["valor"] = maxi(1, int(round(dano)))
	return r


func _calcular_magico(at: Combatente, alvo: Combatente, poder: float, elemento: String) -> Dictionary:
	var r := {"valor": 0, "critico": false, "errou": false, "fraqueza": false, "elemento": elemento, "fisico": false}
	var dano := poder * (1.0 + at.atributo("magia") / 20.0) * 100.0 / (100.0 + alvo.atributo("resistencia"))
	dano *= randf_range(0.9, 1.1) * _mult_chefe(at)
	var m_el := DadosBatalha.mult_elemento(elemento, alvo.ficha.get("elemento", ""))
	r["fraqueza"] = m_el > 1.0
	dano *= m_el * _mult_campo(elemento)
	if alvo.estados.has("analisado"):
		dano *= 1.1
	if alvo.defendendo:
		dano *= 0.5
	r["valor"] = maxi(1, int(round(dano)))
	return r


func _aplicar_resultado(at: Combatente, alvo: Combatente, r: Dictionary) -> void:
	if r["errou"]:
		Som.efeito("errou")
		alvo.numero("Errou", Color("cccccc"))
		await get_tree().create_timer(0.3).timeout
		return
	if r["fraqueza"]:
		alvo.numero("Fraqueza!", COR_DESTAQUE)
	if not at.e_inimigo:
		_ganhar_areia(DadosBatalha.AREIA_POR_ACERTO
			+ (DadosBatalha.AREIA_FRAQUEZA if r["fraqueza"] else 0)
			+ (DadosBatalha.AREIA_CRITICO if r["critico"] else 0))
	# o fragmento brilha com a Luz do Ren (cripta)
	if opcoes.get("fragmento", false) and at.id == "ren" and r.get("elemento", "") == "Luz":
		at.numero("O fragmento brilha!", Color("c8a0ff"))
	# Rainha Hoela: no ar, só técnicas acertam; 3 técnicas seguidas ou Raio fazem ela pousar
	if alvo.ficha.get("truque", "") == "voo" and not alvo.extra.get("pousada", false):
		if not r.has("tecnica"):
			alvo.extra["seguidas"] = 0
			alvo.numero("No ar!", Color("cccccc"))
			if not _ja_avisou("voo"):
				await _avisar("A Rainha voa alto demais: golpes comuns não alcançam. Usem técnicas!", 1.8)
			await get_tree().create_timer(0.3).timeout
			return
		alvo.extra["seguidas"] = int(alvo.extra.get("seguidas", 0)) + 1
		if r.get("elemento", "") == "Raio" or int(alvo.extra["seguidas"]) >= 3:
			alvo.extra["pousada"] = true
			alvo.extra["pouso"] = 2
			alvo.extra["seguidas"] = 0
			alvo.sprite.frame = int(alvo.ficha.get("q_pousada", alvo.ficha["q_parado"]))
			alvo.numero("Pousou!", COR_DESTAQUE, true)
		else:
			alvo.numero("Técnicas seguidas: %d/3" % int(alvo.extra["seguidas"]), Color("bfe8ff"))
	# Abade com o Olho do Ninho: a Luz do Ren faz o Olho piscar (ele perde o próximo turno)
	if alvo.ficha.get("truque", "") == "olho" and at.id == "ren" and r.get("elemento", "") == "Luz" \
			and not alvo.extra.get("atordoado", false):
		alvo.extra["atordoado"] = true
		alvo.numero("O Olho piscou!", Color("c8ffb0"), true)
	# Guardião do Domo: Luz no olho roxo atordoa (perde o próximo turno)
	if alvo.ficha.get("truque", "") == "guardiao" and r.get("elemento", "") == "Luz" \
			and not alvo.extra.get("atordoado", false):
		alvo.extra["atordoado"] = true
		alvo.numero("Olho atingido!", Color("c8a0ff"), true)
	# Drone Congelado: a crosta de gelo segura os 2 primeiros golpes físicos; Fogo derrete na hora
	if alvo.ficha.get("truque", "") == "gelo" and not alvo.extra.get("sem_gelo", false):
		if r.get("elemento", "") == "Fogo":
			alvo.extra["sem_gelo"] = true
			alvo.numero("Gelo derretido!", Color("ff9a5a"), true)
		elif r.get("fisico", false):
			alvo.extra["gelo"] = int(alvo.extra.get("gelo", 0)) + 1
			Som.efeito("golpe", -4.0)
			if int(alvo.extra["gelo"]) >= 2:
				alvo.extra["sem_gelo"] = true
				alvo.numero("O gelo quebrou!", Color("bfe8ff"), true)
			else:
				alvo.numero("Só trincou o gelo (1/2)", Color("bfe8ff"))
			if not _ja_avisou("gelo"):
				await _avisar("O gelo segura os golpes. O Fogo da Iara derrete a crosta na hora.", 2.2)
			await get_tree().create_timer(0.3).timeout
			return
	# Cavaleiro Oco: o primeiro Fogo derrete as juntas
	if alvo.ficha.get("truque", "") == "armadura" and r.get("elemento", "") == "Fogo" \
			and not alvo.extra.get("derretido", false):
		alvo.extra["derretido"] = true
		alvo.numero("Juntas derretidas!", Color("ff9a5a"), true)
		await _avisar("O Fogo derreteu as juntas da armadura! Defesa do %s pela metade." % alvo.nome, 1.3)
	# Gárgula de Vitral: golpes físicos racham o vidro
	if alvo.ficha.get("truque", "") == "vidro" and r.get("fisico", false):
		alvo.extra["rachaduras"] = int(alvo.extra.get("rachaduras", 0)) + 1
		var n := int(alvo.extra["rachaduras"])
		if n >= 3:
			alvo.numero("Estilhaçou!", COR_DESTAQUE, true)
			await _causar_dano(alvo, alvo.pv, true)
			return
		alvo.numero("Rachou! (%d/3)" % n, Color("bfe8ff"))
	if r.get("fisico", false):
		Som.efeito("critico" if r["critico"] else "golpe", -2.0)
		alvo.faisca(r.get("elemento", ""), r["critico"])
	await _causar_dano(alvo, int(r["valor"]), r["critico"])
	# Gota Suspensa: golpe físico (que não seja de Luz) leva um contra-ataque de vidro
	if alvo.vivo and alvo.e_inimigo and not at.e_inimigo and at.vivo \
			and alvo.ficha.get("truque", "") == "contra" and r.get("fisico", false) \
			and r.get("elemento", "") != "Luz":
		alvo.numero("Contra-ataque!", COR_DESTAQUE)
		var rc := _calcular_fisico(alvo, at, 1.1, "Água")
		rc["errou"] = false
		await _causar_dano(at, int(rc["valor"]))
	# Eco Cinzento: guarda a última técnica que levou para devolver
	if alvo.ficha.get("truque", "") == "imitacao" and not at.e_inimigo and r.has("tecnica"):
		alvo.extra["imitar"] = r["tecnica"]
	# Batedor Vaerin: depois de levar dano, recua por um turno
	if alvo.vivo and alvo.ficha.get("truque", "") == "recua" and not alvo.extra.get("recuado", false):
		await alvo.recuar(true)
		await _avisar("%s recuou para longe! Só técnicas mágicas alcançam." % alvo.nome, 1.1)
	# a Sentinela: golpes perto da Badalada travam o ponteiro
	if alvo.vivo and alvo.ficha.get("truque", "") == "badalada" and int(alvo.extra["contagem"]) <= 1:
		alvo.extra["travas"] = int(alvo.extra["travas"]) + 1
		if int(alvo.extra["travas"]) >= 2:
			alvo.extra["travas"] = 0
			alvo.extra["contagem"] = _contagem_max(alvo)
			alvo.numero("Ponteiro travado!", COR_DESTAQUE, true)
			await _avisar("O ponteiro travou! A Badalada foi cancelada.", 1.2)
		else:
			await _avisar("O ponteiro tremeu... mais um golpe antes da Badalada!", 1.0)


func _causar_dano(alvo: Combatente, valor: int, critico := false, cor := Color.WHITE) -> void:
	if not alvo.e_inimigo and Jogo.trapacas["invencivel"]:
		valor = 0   # trapaça F4: heróis não tomam dano
	var ate := float(opcoes.get("ate_pv", 0.0))
	if ate > 0.0 and alvo.e_inimigo and alvo.ficha.get("chefe", false) and alvo.vivo:
		var limite := int(alvo.pv_max * ate)
		if alvo.pv - valor <= limite:
			valor = maxi(0, alvo.pv - limite)
			alvo.pv -= valor
			await alvo.animar_dano(valor, critico, cor)
			alvo.vivo = false
			prontos.erase(alvo)
			_ganhos["xp"] += int(alvo.ficha.get("xp", 0))
			_ganhos["pt"] += int(alvo.ficha.get("pt", 0))
			for iid in alvo.ficha.get("itens", {}):
				_ganhar_item(iid)
			if alvo.ficha.has("q_pousada"):
				alvo.sprite.frame = int(alvo.ficha["q_pousada"])
			await _avisar(String(opcoes.get("frase_fim", "%s se rende." % alvo.nome)), 1.6)
			# a luta acaba com a rendição: os aliados do chefe recuam juntos
			for o in inimigos:
				if o.vivo and o != alvo:
					o.vivo = false
					o.fugiu = true
					prontos.erase(o)
					var t: Tween = o.create_tween()
					t.tween_property(o, "modulate:a", 0.0, 0.5)
			return
	var antes := alvo.pv
	alvo.pv = maxi(0, alvo.pv - valor)
	if not alvo.e_inimigo:
		var perdido := float(antes - alvo.pv) / float(alvo.pv_max) * 100.0
		_ganhar_areia(int(perdido / 2.0))
	await alvo.animar_dano(valor, critico, cor)
	if alvo.pv > 0:
		await _talvez_furia(alvo)
	if alvo.pv <= 0 and alvo.vivo:
		Som.efeito("queda")
		alvo.vivo = false
		prontos.erase(alvo)
		if alvo.e_inimigo:
			_ganhos["xp"] += int(alvo.ficha.get("xp", 0))
			_ganhos["ouro"] += int(alvo.ficha.get("ouro", 0))
			_ganhos["pt"] += int(alvo.ficha.get("pt", 0))
			# itens que ele deixa (sorteio pela chance de cada um)
			var deixa: Dictionary = alvo.ficha.get("itens", {})
			for iid in deixa:
				if randf() < float(deixa[iid]):
					_ganhar_item(iid)
			if alvo.extra.get("roubou", false):
				_ganhar_item("tonico")
				await _avisar("Você recuperou o Tônico que a gaivota roubou!", 1.0)
		if alvo.ficha.get("truque", "") == "varredura" and alvo.ficha.has("q_destruido"):
			alvo.sprite.frame = int(alvo.ficha["q_destruido"])
			await get_tree().create_timer(0.5).timeout
		await alvo.animar_queda()
		if alvo.ficha.get("truque", "") == "bando":
			var resto := _inimigos_vivos().filter(func(o): return o.ficha.get("truque", "") == "bando")
			for o in resto:
				o.estados["rapido"] = 99
				o.numero("Mais rápido!", COR_DESTAQUE)
			if not resto.is_empty():
				await _avisar("O bando grita! Os outros Espinhos-Pardais ficam mais rápidos.", 1.1)
		# a marca some se o Abade cair
		if alvo.extra.has("marcado"):
			var m: Combatente = alvo.extra["marcado"]
			m.estados.erase("marcado")
		if alvo.e_inimigo and opcoes.has("fase2") and alvo.id == opcoes["fase2"].get("depois_de", ""):
			await _fase2()


## Segunda fase do chefe: quando o primeiro cai, entra o próximo.
## opcoes["fase2"] = {"depois_de": "pendulo", "id": "abade", "falas": "...", "areia": 100}
func _fase2() -> void:
	var f: Dictionary = opcoes["fase2"]
	opcoes.erase("fase2")
	# cutscene em CG do segundo chefe (se o vídeo existir); depois a música do chefe recomeça
	if Cinema.existe(f.get("video", "")):
		await Cinema.tocar(f["video"], _musica_da_batalha(true))
	if f.has("falas"):
		await Dialogo.falar(Roteiro.ler(f["falas"]))
	var pos := Vector2(330, 450)
	var veio_andando := _espectador != null
	if veio_andando:
		# quem assistia vem para o lugar do chefe caído
		var tw := create_tween()
		tw.tween_property(_espectador, "position", pos, 0.6).set_trans(Tween.TRANS_SINE)
		await tw.finished
		_espectador.queue_free()
		_espectador = null
	var c := _novo_inimigo(f["id"], pos)
	if not veio_andando:
		c.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(c, "modulate:a", 1.0, 0.5)
		await t.finished
	c._base = c.position
	if int(f.get("areia", 0)) > 0 and _tem_ren():
		areia = clampi(areia + int(f["areia"]), 0, DadosBatalha.AREIA_MAX)
		await _avisar("O fragmento reage ao Ren! +1 carga de Areia.", 1.4)


# ======================================================================= inimigos

func _vez_do_inimigo(e: Combatente) -> void:
	acao_em_andamento = true
	var vivos := herois.filter(func(h): return h.vivo)
	if vivos.is_empty():
		acao_em_andamento = false
		return
	var alvo: Combatente = vivos.pick_random()
	if e.id == "encapuzado" and randf() < 0.5:
		vivos.sort_custom(func(a, b): return a.pv < b.pv)
		alvo = vivos[0]
	# Juramento: golpes de um alvo só vão para quem jurou
	for h in vivos:
		if h.estados.has("juramento") and h != alvo:
			alvo = h
			h.numero("Juramento!", COR_DESTAQUE)
			break
	if e.extra.get("recuado", false):
		await e.recuar(false)

	match e.ficha.get("truque", ""):
		"ladra":
			e.extra["turnos"] = int(e.extra.get("turnos", 0)) + 1
			if e.extra.get("roubou", false) and int(e.extra["turnos"]) >= 3:
				await _avisar("A Gaivota-Ladra fugiu com o Tônico!", 1.0)
				e.vivo = false
				e.fugiu = true
				var t := create_tween().set_parallel()
				t.tween_property(e, "position", e.position + Vector2(-500, -300), 0.8)
				t.tween_property(e, "modulate:a", 0.0, 0.8)
				await t.finished
			else:
				await _avisar("%s dá uma bicada!" % e.nome, 0.35)
				await e.avancar(alvo)
				await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.0, "Vento"))
				if not e.extra.get("roubou", false) and int(Jogo.itens.get("tonico", 0)) > 0 and randf() < 0.6:
					Jogo.itens["tonico"] = int(Jogo.itens["tonico"]) - 1
					e.extra["roubou"] = true
					e.extra["turnos"] = 0
					e.numero("Roubou um Tônico!", COR_DESTAQUE)
					await _avisar("A gaivota roubou um Tônico! Derrote-a em 3 turnos dela ou ela foge.", 1.4)
				await e.voltar()
		"carapaca":
			if not e.extra.get("carapaca", false) and randf() < 0.4:
				e.extra["carapaca"] = true
				await _avisar("O Caranguejo-Relógio fecha a carapaça! (Defesa x3 até o próximo turno dele)", 1.3)
			else:
				e.extra["carapaca"] = false
				await _avisar("%s belisca com a garra!" % e.nome, 0.35)
				await e.avancar(alvo)
				await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.0, "Água"))
				await e.voltar()
		"badalada":
			await _turno_sentinela(e, alvo)
		"balanco":
			var b := int(e.extra.get("balanco", 0))
			e.extra["balanco"] = b + 1
			if b % 2 == 0:
				await _avisar("%s balança... vai MERGULHAR no próximo turno dele!" % e.nome, 1.0)
			else:
				await _avisar("%s mergulha!" % e.nome, 0.4)
				await e.avancar(alvo)
				await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.7, "Sombra"))
				_pintar_campo("Sombra")
				await e.voltar()
		"varredura":
			await _turno_pendulo(e, alvo)
		"hora_marcada":
			await _turno_abade(e, alvo)
		"guardiao":
			await _turno_guardiao(e, alvo)
		"voo":
			await _turno_hoela(e, alvo)
		"olho":
			await _turno_abade_olho(e, alvo)
		"investida":
			if not e.extra.get("carregando", false):
				e.extra["carregando"] = true
				await _avisar("%s raspa o chão... vai dar uma INVESTIDA! (Atrasar com a Areia cancela)" % e.nome, 1.2)
			else:
				e.extra["carregando"] = false
				e.sprite.frame = int(e.ficha["q_ataque"])
				await _avisar("INVESTIDA!", 0.4)
				await e.avancar(alvo)
				await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 2.0, "Terra"))
				_pintar_campo("Terra")
				await e.voltar()
		"contra":
			e.numero("...", Color("bfe8ff"))
			await _avisar("%s flutua, imóvel. Só reage se alguém bater." % e.nome, 0.6)
		"imitacao":
			var tid: String = e.extra.get("imitar", "")
			if tid != "" and DadosBatalha.TECNICAS.has(tid):
				e.extra.erase("imitar")
				await _usar_tecnica(e, tid, alvo)
			else:
				await _avisar("%s ataca!" % e.nome, 0.35)
				await e.avancar(alvo)
				await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.0, "Sombra"))
				await e.voltar()
		_:
			if not e.ficha.get("chefe", false) and randf() < CHANCE_MAGIA_INIMIGO:
				await _magia_do_inimigo(e, alvo)
			else:
				await _avisar("%s ataca!" % e.nome, 0.35)
				await e.avancar(alvo)
				await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.0, e.ficha.get("elemento", "")))
				await e.voltar()

	if not acabou:
		await _fim_do_turno(e)
	acao_em_andamento = false


## Inimigos comuns também lançam magia do próprio elemento (sem gastar PM).
const CHANCE_MAGIA_INIMIGO := 0.35
const MAGIA_DO_ELEMENTO := {
	"Fogo": "Brasa", "Água": "Jato d'Água", "Vento": "Rajada", "Terra": "Pedrada",
	"Raio": "Faísca", "Luz": "Clarão", "Sombra": "Sombra Fria",
}

func _magia_do_inimigo(e: Combatente, alvo: Combatente) -> void:
	var elemento: String = e.ficha.get("elemento", "Sombra")
	var nome_magia: String = MAGIA_DO_ELEMENTO.get(elemento, "Magia")
	if e.ficha.has("q_magia"):
		e.sprite.frame = int(e.ficha["q_magia"])
	await _avisar("%s usa %s!" % [e.nome, nome_magia], 0.5)
	e.conjurar(elemento)
	await get_tree().create_timer(0.35).timeout
	await e.efeito_em(alvo.ponto_mira(), DadosBatalha.COR_ELEMENTO.get(elemento, Color.WHITE), elemento)
	await _aplicar_resultado(e, alvo, _calcular_magico(e, alvo, 10.0 + e.atributo("magia") * 0.5, elemento))
	_pintar_campo(elemento)
	e.sprite.frame = int(e.ficha.get("q_parado", 0))


func _turno_pendulo(e: Combatente, alvo: Combatente) -> void:
	var contagem := int(e.extra["contagem"])
	if contagem <= 1:
		e.sprite.frame = int(e.ficha["q_ataque"])
		await _avisar("VARREDURA!", 0.5)
		await Jogo.piscar(Color("c8a060"), 0.3)
		e.fx("boss-roar-wave", e.ponto_mira(), 3.0)
		for h in herois.filter(func(x): return x.vivo):
			e.efeito_em(h.ponto_mira(), DadosBatalha.COR_ELEMENTO["Terra"], "Terra", true)
			var r := _calcular_fisico(e, h, 1.2, "Terra")
			r["errou"] = false
			await _aplicar_resultado(e, h, r)
		_pintar_campo("Terra")
		e.sprite.frame = int(e.ficha["q_parado"])
		e.extra["contagem"] = 3
	elif randf() < 0.3:
		await _avisar("O Pêndulo levanta uma ONDA DE AREIA!", 0.5)
		await Jogo.piscar(Color("c8a060"), 0.2)
		for h in herois.filter(func(x): return x.vivo):
			e.efeito_em(h.ponto_mira(), DadosBatalha.COR_ELEMENTO["Terra"], "Terra")
			await _aplicar_resultado(e, h, _calcular_magico(e, h, 10.0, "Terra"))
		_pintar_campo("Terra")
		e.extra["contagem"] = contagem - 1
	else:
		await _avisar("O Pêndulo Colossal desce num golpe!", 0.4)
		e.sprite.frame = int(e.ficha["q_ataque"])
		await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.0, "Terra"))
		_pintar_campo("Terra")
		e.sprite.frame = int(e.ficha["q_parado"])
		e.extra["contagem"] = contagem - 1
	if int(e.extra["contagem"]) <= 1 and e.vivo:
		e.avisar_golpe(herois.filter(func(x): return x.vivo))
		await _avisar("O Pêndulo toma impulso: a VARREDURA vem no próximo turno dele!", 1.2)


func _turno_abade(e: Combatente, alvo: Combatente) -> void:
	# 1) a Hora Marcada anda
	if e.extra.has("marcado"):
		var m: Combatente = e.extra["marcado"]
		e.extra["marca_turnos"] = int(e.extra["marca_turnos"]) - 1
		if not m.vivo or not m.estados.has("marcado"):
			e.extra.erase("marcado")
		elif int(e.extra["marca_turnos"]) <= 0:
			e.extra.erase("marcado")
			m.estados.erase("marcado")
			await _avisar("A HORA MARCADA chegou para %s!" % m.nome, 0.8)
			e.conjurar("Sombra")
			await e.animar_tecnica(DadosBatalha.COR_ELEMENTO["Sombra"])
			await e.lancar(m.ponto_mira(), "Sombra", true)
			e.efeito_em(m.ponto_mira(), DadosBatalha.COR_ELEMENTO["Sombra"], "Sombra")
			await _aplicar_resultado(e, m, _calcular_magico(e, m, 40.0, "Sombra"))
			_pintar_campo("Sombra")
			e.extra["sem_marca"] = 2
			return
		else:
			await _avisar("O ponteiro sobre %s avança... falta 1 turno do Abade!" % m.nome, 1.2)
	# 2) chama um Cavaleiro Oco se não houver nenhum
	var ocos := inimigos.filter(func(x): return x.vivo and x.id == "oco")
	if ocos.is_empty() and int(e.extra.get("chamadas", 0)) < 3 and randf() < 0.5:
		e.extra["chamadas"] = int(e.extra.get("chamadas", 0)) + 1
		await _avisar("Abade Morrow: Levantem-se, meus filhos!", 1.0)
		var c := _novo_inimigo("oco", Vector2(470, 330))
		c.modulate.a = 0.0
		var t := create_tween()
		t.tween_property(c, "modulate:a", 1.0, 0.5)
		await t.finished
		c._base = c.position
		c.barra = 0.0
		return
	# 3) marca um herói
	e.extra["sem_marca"] = int(e.extra.get("sem_marca", 0)) - 1
	if not e.extra.has("marcado") and int(e.extra["sem_marca"]) <= 0:
		e.extra["marcado"] = alvo
		e.extra["marca_turnos"] = 2
		alvo.estados["marcado"] = 1
		e.conjurar("Sombra")
		e.circulo_magico("Sombra")
		alvo.fx("rune-trap", alvo.global_position + Vector2(0, 6), 2.6, Color("c8a0ff"))
		await e.animar_tecnica(Color("c8a0ff"))
		alvo.numero("Hora Marcada", Color("c8a0ff"), true)
		await _avisar("O Abade marcou %s! Em 2 turnos dele, vem um golpe enorme.\nUse Areia > Adiantar em %s para desfazer a marca!" % [alvo.nome, alvo.nome], 3.0)
		return
	# 4) Sombra (às vezes em todo o grupo)
	if randf() < 0.35:
		await _avisar("Abade Morrow: NOITE SEM PONTEIROS!", 0.6)
		e.conjurar("Sombra")
		await e.animar_tecnica(DadosBatalha.COR_ELEMENTO["Sombra"])
		await Jogo.piscar(Color("5a3c8a"), 0.3)
		for h in herois.filter(func(x): return x.vivo):
			e.efeito_em(h.ponto_mira(), DadosBatalha.COR_ELEMENTO["Sombra"], "Sombra", true)
			await _aplicar_resultado(e, h, _calcular_magico(e, h, 12.0, "Sombra"))
		_pintar_campo("Sombra")
		return
	await _avisar("Abade Morrow lança Sombra!", 0.5)
	e.conjurar("Sombra")
	await e.animar_tecnica(DadosBatalha.COR_ELEMENTO["Sombra"])
	await e.lancar(alvo.ponto_mira(), "Sombra")
	e.efeito_em(alvo.ponto_mira(), DadosBatalha.COR_ELEMENTO["Sombra"], "Sombra")
	await _aplicar_resultado(e, alvo, _calcular_magico(e, alvo, 18.0, "Sombra"))
	_pintar_campo("Sombra")


func _contagem_max(_e: Combatente) -> int:
	# sempre 3 turnos até a Badalada (antes caía para 2 abaixo de metade do PV, junto com a Fúria: pesado demais)
	return 3


## Rainha Hoela (Prova do Voo): voa e solta Vendaval; pousada, golpeia com as garras.
func _turno_hoela(e: Combatente, alvo: Combatente) -> void:
	if e.extra.get("pousada", false):
		e.extra["pouso"] = int(e.extra.get("pouso", 2)) - 1
		if int(e.extra["pouso"]) <= 0:
			e.extra["pousada"] = false
			e.sprite.frame = int(e.ficha["q_parado"])
			await _avisar("A Rainha Hoela levanta voo de novo!", 0.9)
			return
		if randf() < 0.35:
			await _avisar("A Rainha bate as asas: RAJADA CORTANTE!", 0.5)
			await _aplicar_resultado(e, alvo, _calcular_magico(e, alvo, 15.0, "Vento"))
			_pintar_campo("Vento")
		else:
			await _avisar("A Rainha golpeia com as garras!", 0.4)
			await e.avancar(alvo)
			await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.25, "Vento"))
			await e.voltar()
		e.sprite.frame = int(e.ficha["q_pousada"])
		return
	if randf() < 0.6:
		e.sprite.frame = int(e.ficha["q_ataque"])
		await _avisar("VENDAVAL!", 0.5)
		for h in herois.filter(func(x): return x.vivo):
			await _aplicar_resultado(e, h, _calcular_magico(e, h, 13.0, "Vento"))
		_pintar_campo("Vento")
		e.sprite.frame = int(e.ficha["q_parado"])
	else:
		await _avisar("A Rainha mergulha do alto!", 0.4)
		await e.avancar(alvo)
		await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.35, "Vento"))
		await e.voltar()


## Abade com o Olho do Ninho: chama 2 Ocos, Envelhecer (Lento 3 turnos) e magia de Sombra.
func _turno_abade_olho(e: Combatente, alvo: Combatente) -> void:
	if e.extra.get("atordoado", false):
		e.extra["atordoado"] = false
		e.numero("Olho piscando", Color("c8ffb0"))
		await _avisar("O Olho do Ninho pisca, ofuscado pela Luz. O Abade perde a vez!", 1.2)
		return
	var n := int(e.extra.get("turnos", 0))
	e.extra["turnos"] = n + 1
	if n == 0:
		e.sprite.frame = int(e.ficha["q_magia"])
		await _avisar("O Abade ergue o Olho: \"Levantem-se, meus Ocos!\"", 1.2)
		for pos in [Vector2(250, 330), Vector2(250, 520)]:
			var o := _novo_inimigo("oco", pos)
			o.barra = 0.0
		e.sprite.frame = int(e.ficha["q_parado"])
		return
	if n % 2 == 1:
		var cands := herois.filter(func(h): return h.vivo and not h.estados.has("lento"))
		if not cands.is_empty():
			var h: Combatente = cands.pick_random()
			e.sprite.frame = int(e.ficha["q_magia"])
			await _avisar("ENVELHECER! O Olho faz o tempo passar depressa em %s." % h.nome, 1.2)
			h.estados["lento"] = 4
			h.numero("Lento", Color("c8a0ff"), true)
			e.sprite.frame = int(e.ficha["q_parado"])
			return
	if randf() < 0.4:
		e.sprite.frame = int(e.ficha["q_magia"])
		await _avisar("O Olho se abre: CHUVA DE SOMBRAS!", 0.6)
		for h in herois.filter(func(x): return x.vivo):
			await _aplicar_resultado(e, h, _calcular_magico(e, h, 10.0, "Sombra"))
		e.sprite.frame = int(e.ficha["q_parado"])
	else:
		await _avisar("O Abade lança uma esfera de Sombra!", 0.4)
		await _aplicar_resultado(e, alvo, _calcular_magico(e, alvo, 16.0, "Sombra"))
	_pintar_campo("Sombra")


## Guardião do Domo: Varredura de Segurança a cada 3 turnos; Luz no olho o atordoa.
func _turno_guardiao(e: Combatente, alvo: Combatente) -> void:
	if e.extra.get("atordoado", false):
		e.extra["atordoado"] = false
		e.numero("Atordoado", Color("c8a0ff"))
		await _avisar("O Guardião está atordoado e perde a vez!", 1.0)
		return
	var contagem := int(e.extra["contagem"])
	if contagem <= 1:
		e.sprite.frame = int(e.ficha.get("q_magia", e.ficha["q_ataque"]))
		await _avisar("VARREDURA DE SEGURANÇA!", 0.6)
		e.conjurar("Raio")
		e.fx("emp-pulse", e.ponto_mira(), 3.2)
		Som.efeito("magia_raio")
		await Jogo.piscar(Color("b070ff"), 0.3)
		for h in herois.filter(func(x): return x.vivo):
			var s := e.fx("scanner-sweep", h.global_position + Vector2(0, -10), 2.4)
			s.duracao = 0.9
			e.laser(h.ponto_mira())
			await get_tree().create_timer(0.15).timeout
			var r := _calcular_magico(e, h, 19.0, "Raio")
			await _aplicar_resultado(e, h, r)
		_pintar_campo("Raio")
		e.sprite.frame = int(e.ficha["q_parado"])
		e.extra["contagem"] = 3
	else:
		if randf() < 0.4:
			e.sprite.frame = int(e.ficha.get("q_magia", e.ficha["q_ataque"]))
			await _avisar("O Guardião solta uma DESCARGA!", 0.5)
			e.conjurar("Raio")
			await e.lancar(alvo.ponto_mira(), "Raio", false, "plasma-bolt-flight-violeta")
			e.fx("plasma-impact-violeta", alvo.ponto_mira(), 2.6)
			Som.efeito("magia_raio", -4.0)
			await _aplicar_resultado(e, alvo, _calcular_magico(e, alvo, 17.0, "Raio"))
			_pintar_campo("Raio")
			e.sprite.frame = int(e.ficha["q_parado"])
		else:
			await _avisar("O Guardião desce o punho de pistão!", 0.4)
			await e.avancar(alvo)
			await _aplicar_resultado(e, alvo, _calcular_fisico(e, alvo, 1.0, "Raio"))
			await e.voltar()
		e.extra["contagem"] = contagem - 1
		if contagem - 1 <= 1:
			e.avisar_golpe(herois.filter(func(x): return x.vivo))
			await _avisar("O Guardião trava a mira no grupo: a VARREDURA vem no próximo turno dele!", 1.4)


func _turno_sentinela(e: Combatente, alvo: Combatente) -> void:
	var contagem := int(e.extra["contagem"])
	if contagem <= 1:
		# BADALADA: puxa o sino bem para trás, vem com tudo e badala
		await _avisar("BADALADA!", 0.5)
		await e.antecipar_pendulo(16.0, 0.55, int(e.ficha["q_badalada"]))
		await e.balancar_pendulo(-9.0, 0.16)
		Som.efeito("sino", 4.0, 0.0)
		e.ondas_sino()
		_tranco(16.0, 0.45)
		await Jogo.piscar(Color("ffd85c"), 0.35)
		e.soltar_pendulo()
		for h in herois.filter(func(x): return x.vivo):
			e.efeito_em(h.ponto_mira(), DadosBatalha.COR_ELEMENTO["Luz"], "Luz", true)
			var r := _calcular_fisico(e, h, 1.2, "Luz")   # era 1.5
			r["errou"] = false
			h.clarao()
			await _aplicar_resultado(e, h, r)
		_pintar_campo("Luz")
		e.extra["contagem"] = _contagem_max(e)
		e.extra["travas"] = 0
	else:
		if randf() < 0.4:
			await _avisar("A Sentinela dispara um RAIO DE LUZ!", 0.5)
			await e.carregar_olho(0.5)
			e.conjurar("Luz")
			await e.lancar(alvo.ponto_mira(), "Luz")
			_tranco(6.0)
			e.efeito_em(alvo.ponto_mira(), DadosBatalha.COR_ELEMENTO["Luz"], "Luz")
			await _aplicar_resultado(e, alvo, _calcular_magico(e, alvo, 16.0, "Luz"))
			e.soltar_pendulo()
		else:
			await _avisar("A Sentinela golpeia com o braço-lâmina!", 0.4)
			# antecipação: recua e a lâmina brilha (dá tempo de ver o golpe vindo)
			await e.antecipar_pendulo(10.0, 0.32, int(e.ficha.get("q_antecipa", e.ficha["q_ataque"])))
			e.brilho_lamina()
			await get_tree().create_timer(0.16).timeout
			# o golpe: balança para frente e solta a meia-lua de luz até o alvo
			await e.balancar_pendulo(-12.0, 0.12, int(e.ficha["q_ataque"]))
			Som.efeito("errou", -2.0)   # zunido do corte
			await e.onda_lamina(alvo.ponto_mira())
			var r := _calcular_fisico(e, alvo, 1.0, "Luz")
			if not r["errou"]:
				# impacto: clarão, tranco e uma pausa curta antes do dano (hit-stop)
				alvo.clarao(0.09)
				_tranco(9.0)
				await get_tree().create_timer(0.09).timeout
			await _aplicar_resultado(e, alvo, r)
			e.soltar_pendulo()
		_pintar_campo("Luz")
		e.extra["contagem"] = contagem - 1
		e.extra["travas"] = 0
		if contagem - 1 <= 1:
			e.avisar_golpe(herois.filter(func(x): return x.vivo))
			await _avisar("O ponteiro está quase no 12! Acerte a Sentinela 2 vezes antes do próximo turno dela.\n(Dica: use Areia > Adiantar para agir antes.)", 2.2)


# ======================================================================= Areia e campo

func _tem_ren() -> bool:
	for h in herois:
		if h.id == "ren":
			return true
	return false


func _ganhar_areia(pontos: int) -> void:
	if _tem_ren():
		areia = clampi(areia + pontos, 0, DadosBatalha.AREIA_MAX)


func _pintar_campo(elemento: String) -> void:
	if elemento == "":
		return
	campo.push_front(elemento)
	if campo.size() > 3:
		campo.resize(3)


func _mult_campo(elemento: String) -> float:
	var m := _mult_combo
	for casa in campo:
		if casa == elemento:
			m += 0.1
		elif DadosBatalha.vence(casa, elemento):
			m -= 0.1
	return m


func _campo_cheio_de(elemento: String) -> bool:
	return campo.size() == 3 and campo.count(elemento) == 3


# ======================================================================= fim

func _inimigos_vivos() -> Array:
	return inimigos.filter(func(e): return e.vivo)


func _verificar_fim() -> void:
	if acabou:
		return
	if _inimigos_vivos().is_empty():
		_vitoria()
	elif herois.filter(func(h): return h.vivo).is_empty():
		_derrota()


func _ganhar_item(iid: String) -> void:
	var lista: Dictionary = _ganhos["itens"]
	lista[iid] = int(lista.get(iid, 0)) + 1


## Vitória: dá o ouro, os itens e a experiência, sobe de nível quem tiver XP
## e mostra a tela de vitória (tela_vitoria.gd), onde o jogador escolhe se cura o grupo.
func _vitoria() -> void:
	acabou = true
	menu_aberto = false
	_modo_entrada = ""
	_menu_caixa.visible = false
	_cursor.visible = false
	Jogo.ouro += int(_ganhos["ouro"])
	var itens: Dictionary = _ganhos["itens"]
	for iid in itens:
		Jogo.itens[iid] = int(Jogo.itens.get(iid, 0)) + int(itens[iid])
	var relatorio := []
	for h in herois:
		var dados: Dictionary = Jogo.dados_heroi(h.id)
		var antes := int(dados.get("nivel", 1))
		dados["xp"] = int(dados.get("xp", 0)) + int(_ganhos["xp"])
		while int(dados["xp"]) >= DadosBatalha.xp_para_subir(int(dados["nivel"])):
			dados["xp"] = int(dados["xp"]) - DadosBatalha.xp_para_subir(int(dados["nivel"]))
			dados["nivel"] = int(dados["nivel"]) + 1
		var depois := int(dados["nivel"])
		var r := {"heroi": h, "nivel_antes": antes, "nivel_depois": depois,
			"xp": int(dados["xp"]), "xp_prox": DadosBatalha.xp_para_subir(depois),
			"ganhos": {}, "tecnicas": []}
		if depois > antes:
			var velha := DadosBatalha.ficha_heroi(h.id, antes)
			var nova := DadosBatalha.ficha_heroi(h.id, depois)
			for chave in DadosBatalha.NOME_ATRIBUTO:
				var d := int(nova[chave]) - int(velha[chave])
				if d > 0:
					r["ganhos"][chave] = d
			for tid in nova.get("tecnicas", []):
				var nv := int(DadosBatalha.TECNICAS[tid].get("nivel", 1))
				if nv > antes and nv <= depois:
					r["tecnicas"].append(DadosBatalha.TECNICAS[tid]["nome"])
			# subir de nível enche PV e PM
			h.pv_max = int(nova["pv"])
			h.pm_max = int(nova["pm"])
			h.pv = h.pv_max
			h.pm = h.pm_max
		Jogo.grupo[h.id] = dados
		relatorio.append(r)
	# quem está na reserva também aprende um pouco (metade da experiência)
	var na_luta := herois.map(func(x): return x.id)
	for id in Jogo.membros_disponiveis():
		if na_luta.has(id):
			continue
		var dr: Dictionary = Jogo.dados_heroi(id)
		dr["xp"] = int(dr.get("xp", 0)) + int(int(_ganhos["xp"]) * DadosBatalha.XP_RESERVA)
		while int(dr["xp"]) >= DadosBatalha.xp_para_subir(int(dr.get("nivel", 1))):
			dr["xp"] = int(dr["xp"]) - DadosBatalha.xp_para_subir(int(dr["nivel"]))
			dr["nivel"] = int(dr["nivel"]) + 1
			dr["pv"] = -1
			dr["pm"] = -1
	Som.musica("vitoria", true)
	if int(_ganhos["ouro"]) > 0:
		Som.efeito("moedas")
	# esconde as janelas da luta (fila, status, campo) por trás da tela de vitória
	for filho in get_children():
		if filho is Control and filho != _fundo:
			filho.visible = false
	var tela := TelaVitoria.new()
	add_child(tela)
	await tela.mostrar({"ouro": int(_ganhos["ouro"]), "ouro_total": Jogo.ouro,
		"xp": int(_ganhos["xp"]), "itens": itens, "herois": relatorio})
	for h in herois:
		var dados: Dictionary = Jogo.grupo[h.id]
		dados["pv"] = maxi(1, h.pv)
		dados["pm"] = h.pm
	_terminar("vitoria")


func _derrota() -> void:
	acabou = true
	Som.parar_musica(1.5)
	menu_aberto = false
	_menu_caixa.visible = false
	await _mostrar_painel_fim(["O grupo foi derrotado...", "", "Aperte Z para tentar de novo."])
	_terminar("derrota")


func _terminar(resultado: String) -> void:
	acabou = true
	if resultado == "fuga":
		for h in herois:
			var dados: Dictionary = Jogo.dados_heroi(h.id)
			dados["pv"] = maxi(1, h.pv)
			dados["pm"] = h.pm
			Jogo.grupo[h.id] = dados
	await Jogo.escurecer()
	terminou.emit(resultado)


# ======================================================================= entrada

## Mostra uma lista e espera a escolha. Retorna o "id" do item ou null (cancelou).
func _escolher_na_lista(titulo: String, itens: Array, pode_cancelar: bool):
	if itens.is_empty():
		await _avisar("Nada para usar.", 0.7)
		return null
	_menu_caixa.visible = true
	_menu_titulo.text = titulo
	_lista_itens = itens
	_lista_indice = 0
	while _lista_indice < itens.size() - 1 and not itens[_lista_indice].get("ok", true):
		_lista_indice += 1
	_desenhar_lista()
	_modo_entrada = "lista"
	_quadro_abriu = Engine.get_process_frames()
	var v = await _escolheu
	if v == null and not pode_cancelar:
		return await _escolher_na_lista(titulo, itens, pode_cancelar)
	return v


## Escolhe um alvo (ou todos, conforme a área). Retorna [alvo] ou null.
func _escolher_alvo(candidatos: Array, area: String):
	if candidatos.is_empty():
		return null
	_alvos = candidatos
	_alvos.sort_custom(func(a, b): return a.position.y < b.position.y)
	_alvo_indice = 0
	_modo_entrada = "alvo"
	_quadro_abriu = Engine.get_process_frames()
	_mostrar_cursor(area)
	var v = await _escolheu
	_cursor.visible = false
	for c in herois + inimigos:
		c.modulate = Color(1, 1, 1, c.modulate.a)
	return v


func _tratar_entrada() -> void:
	if _modo_entrada == "" or Engine.get_process_frames() - _quadro_abriu < 2:
		return
	var cima := Input.is_action_just_pressed("mover_cima") or Input.is_action_just_pressed("mover_esquerda")
	var baixo := Input.is_action_just_pressed("mover_baixo") or Input.is_action_just_pressed("mover_direita")
	var ok := Input.is_action_just_pressed("interagir")
	var volta := Input.is_action_just_pressed("cancelar")
	if _modo_entrada == "lista":
		if cima or baixo:
			Som.efeito("cursor", -6.0, 0.0)
			_lista_indice = wrapi(_lista_indice + (-1 if cima else 1), 0, _lista_itens.size())
			_desenhar_lista()
		elif ok and _lista_itens[_lista_indice].get("ok", true):
			Som.efeito("confirmar", -6.0, 0.0)
			_modo_entrada = ""
			_escolheu.emit(_lista_itens[_lista_indice]["id"])
		elif volta:
			Som.efeito("cancelar", -6.0, 0.0)
			_modo_entrada = ""
			_escolheu.emit(null)
	elif _modo_entrada == "alvo":
		if cima or baixo:
			Som.efeito("cursor", -6.0, 0.0)
			_alvo_indice = wrapi(_alvo_indice + (-1 if cima else 1), 0, _alvos.size())
			_mostrar_cursor(_cursor.get_meta("area", "unico"))
		elif ok:
			_modo_entrada = ""
			_escolheu.emit([_alvos[_alvo_indice]])
		elif volta:
			Som.efeito("cancelar", -6.0, 0.0)
			_modo_entrada = ""
			_escolheu.emit(null)
	elif _modo_entrada == "confirmar" and ok:
		_modo_entrada = ""
		_escolheu.emit(true)


# ======================================================================= interface

func _estilo(cor := COR_JANELA, borda := COR_BORDA) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(1)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(10)
	return s


func _texto(t: String, tam := 22, cor := Color.WHITE) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("0a0f2a"))
	l.add_theme_constant_override("outline_size", 5)
	return l


func _barra(cor: Color, largura := 160.0, altura := 12.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(largura, altura)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var fundo := StyleBoxFlat.new()
	fundo.bg_color = Color("0a0f2a")
	fundo.set_corner_radius_all(3)
	var cheio := StyleBoxFlat.new()
	cheio.bg_color = cor
	cheio.set_corner_radius_all(3)
	b.add_theme_stylebox_override("background", fundo)
	b.add_theme_stylebox_override("fill", cheio)
	return b


## Arena no estilo Pokémon (feedback dos amigos, 14/12): ver arena_batalha.gd.
## O tema vem do cenário atual; Jogo.batalha(..., {"arena": "lava"}) força outro.
func _montar_fundo(fundo: Texture2D, lista_inimigos: Array) -> void:
	var tema: String = opcoes.get("arena", ArenaBatalha.tema_do_cenario(get_tree().current_scene))
	var chefe := ""
	for id in lista_inimigos:
		if DadosBatalha.INIMIGOS.get(id, {}).get("chefe", false):
			chefe = id
			break
	_arena = ArenaBatalha.new()
	add_child(_arena)
	_arena.montar(fundo, tema, chefe)
	_fundo = _arena.fundo
	# entrada: a arena "chega" com um zoom curto
	var t := create_tween()
	t.tween_method(_zoom_arena, 1.12, 1.0, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func _zoom_arena(z: float) -> void:
	_arena.scale = Vector2.ONE * z
	_arena.position = Vector2(640, 360) * (1.0 - z)


## Tranco de câmera no impacto: arena e lutadores tremem juntos, a interface fica parada.
## A arena ganha um zoom mínimo enquanto treme para a borda preta não aparecer.
func _tranco(forca := 8.0, segundos := 0.22) -> void:
	var passos := 6
	var t := create_tween()
	for i in passos:
		var f := forca * (1.0 - float(i) / passos)
		t.tween_callback(_deslocar_tela.bind(Vector2(randf_range(-f, f), randf_range(-f, f))))
		t.tween_interval(segundos / passos)
	t.tween_callback(_deslocar_tela.bind(Vector2.ZERO))


func _deslocar_tela(d: Vector2) -> void:
	_zoom_arena(1.0 if d == Vector2.ZERO else 1.03)
	_arena.position += d
	_mundo.position = d


func _montar_interface() -> void:
	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(raiz)

	# painel de baixo: status do grupo
	var baixo := PanelContainer.new()
	baixo.add_theme_stylebox_override("panel", _estilo())
	baixo.position = Vector2(340, 548 - maxi(0, herois.size() - 3) * 38)   # 4 heróis (luta da Hoela): sobe
	baixo.size = Vector2(920, 156)
	raiz.add_child(baixo)
	_status = VBoxContainer.new()
	_status.add_theme_constant_override("separation", 6)
	baixo.add_child(_status)
	for h in herois:
		_adicionar_linha_status(h)

	# menu de comandos (esquerda, embaixo)
	_menu_caixa = PanelContainer.new()
	_menu_caixa.add_theme_stylebox_override("panel", _estilo())
	_menu_caixa.position = Vector2(20, 400)
	_menu_caixa.custom_minimum_size = Vector2(310, 0)
	_menu_caixa.visible = false
	raiz.add_child(_menu_caixa)
	var col := VBoxContainer.new()
	_menu_caixa.add_child(col)
	_menu_titulo = _texto("", 22, COR_DESTAQUE)
	col.add_child(_menu_titulo)
	_menu_linhas = VBoxContainer.new()
	col.add_child(_menu_linhas)

	# topo: campo de elementos, fila de turnos, Barra de Areia
	# campo de elementos: relógio com três gemas (ver campo_elementos.gd), sem caixa
	_campo_relogio = CampoElementos.new()
	_campo_relogio.position = Vector2(14, 8)
	raiz.add_child(_campo_relogio)

	var fila_caixa := PanelContainer.new()
	fila_caixa.add_theme_stylebox_override("panel", _estilo())
	fila_caixa.position = Vector2(300, 14)
	raiz.add_child(fila_caixa)
	_fila = HBoxContainer.new()
	_fila.add_theme_constant_override("separation", 10)
	fila_caixa.add_child(_fila)

	if _tem_ren():
		var areia_caixa := PanelContainer.new()
		areia_caixa.add_theme_stylebox_override("panel", _estilo())
		areia_caixa.position = Vector2(1010, 14)
		raiz.add_child(areia_caixa)
		var areia_linha := HBoxContainer.new()
		areia_linha.add_theme_constant_override("separation", 6)
		areia_caixa.add_child(areia_linha)
		areia_linha.add_child(_texto("Areia", 20, Color("f0d090")))
		for i in 3:
			var b := _barra(Color("f0c060"), 52.0, 18.0)
			b.max_value = 100
			areia_linha.add_child(b)
			_areia_barras.append(b)

	_mensagem = _texto("", 26)
	_mensagem.position = Vector2(0, 84)
	_mensagem.size = Vector2(1280, 80)
	_mensagem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mensagem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	raiz.add_child(_mensagem)

	_cursor = _texto("▼", 34, COR_DESTAQUE)
	_cursor.visible = false
	_cursor.z_index = 60
	_mundo.add_child(_cursor)


func _adicionar_linha_status(h: Combatente) -> void:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 18)
	var gema_caixa := Control.new()
	gema_caixa.custom_minimum_size = Vector2(16, 24)
	gema_caixa.add_child(EtiquetaElemento.criar(h.ficha.get("elemento", ""), false))
	gema_caixa.get_child(0).position = Vector2(8, 16)
	linha.add_child(gema_caixa)
	var nome := _texto(h.nome, 24)
	nome.custom_minimum_size.x = 100
	var pv := _texto("", 22)
	pv.custom_minimum_size.x = 170
	var pm := _texto("", 22, Color("9ad0ff"))
	pm.custom_minimum_size.x = 130
	var tempo := _barra(COR_DESTAQUE, 300.0, 16.0)
	var marca := _texto("", 18, Color("c8a0ff"))
	linha.add_child(nome)
	linha.add_child(pv)
	linha.add_child(pm)
	linha.add_child(tempo)
	linha.add_child(marca)
	_status.add_child(linha)
	_linhas_status[h] = {"nome": nome, "pv": pv, "pm": pm, "tempo": tempo, "marca": marca}


func _atualizar_interface() -> void:
	for h in herois:
		var l: Dictionary = _linhas_status[h]
		l["pv"].text = "PV %d/%d" % [h.pv, h.pv_max]
		l["pv"].add_theme_color_override("font_color", Color("ff7070") if h.pv < h.pv_max / 4 else Color.WHITE)
		l["pm"].text = "PM %d/%d" % [h.pm, h.pm_max]
		l["tempo"].value = h.barra
		var sinais := []
		if h.estados.has("marcado"):
			sinais.append("MARCADO")
		if h.estados.has("juramento"):
			sinais.append("Juramento")
		if h.estados.has("muralha"):
			sinais.append("Musgo")
		l["marca"].text = " ".join(sinais)
		l["nome"].add_theme_color_override("font_color", Color("888888") if not h.vivo else Color.WHITE)
	for i in _areia_barras.size():
		_areia_barras[i].value = clampi(areia - i * 100, 0, 100)
	_campo_relogio.atualizar(campo)
	_atualizar_etiquetas()
	_desenhar_fila()


## Gema com o elemento embaixo dos pés de cada lutador (criada na primeira vez; some quando ele cai).
func _atualizar_etiquetas() -> void:
	for c in herois + inimigos:
		if not is_instance_valid(c):
			continue
		var el: String = c.ficha.get("elemento", "")
		if el == "":
			continue
		if not _etiquetas.has(c):
			var e := EtiquetaElemento.criar(el)
			c.add_child(e)
			e.position = Vector2(-30, 16) if not c.ficha.get("pendurado", false) else c.to_local(c.ponto_mira()) + Vector2(-30, 110)
			_etiquetas[c] = e
		_etiquetas[c].visible = c.vivo


## Prevê os próximos 6 turnos simulando as barras de tempo.
func _desenhar_fila() -> void:
	for filho in _fila.get_children():
		filho.queue_free()
	_fila.add_child(_texto("Vez:", 18, Color("c0c0d0")))
	var sim := {}
	for c in herois + inimigos:
		if c.vivo:
			sim[c] = c.barra
	var ordem := []
	for c in prontos:
		if c.vivo:
			ordem.append(c)
	var passos := 0
	while ordem.size() < 5 and passos < 400 and not sim.is_empty():
		passos += 1
		for c in sim.keys():
			sim[c] += (float(c.atributo("velocidade")) + 10.0) * 2.0 * c.mult_velocidade() * 0.05
			if sim[c] >= 100.0:
				sim[c] -= 100.0
				ordem.append(c)
	var contagens := {}
	for i in mini(5, ordem.size()):
		var c: Combatente = ordem[i]
		var texto := c.curto
		var cor := Color("9ad0ff") if not c.e_inimigo else Color("ff9a9a")
		if c.ficha.get("truque", "") == "badalada":
			var n := int(contagens.get(c, int(c.extra["contagem"])))
			if n <= 1:
				texto = "BADALADA"
				cor = Color("ffd85c")
			contagens[c] = n - 1 if n > 1 else _contagem_max(c)
		if c.ficha.get("truque", "") in ["varredura", "guardiao"]:
			var n := int(contagens.get(c, int(c.extra["contagem"])))
			if n <= 1:
				texto = "VARREDURA"
				cor = Color("ffd85c")
			contagens[c] = n - 1 if n > 1 else 3
		if c.ficha.get("truque", "") == "investida":
			var carregando: bool = contagens.get(c, c.extra.get("carregando", false))
			if carregando:
				texto = "INVESTIDA"
				cor = Color("ffd85c")
			contagens[c] = not carregando
		if c.ficha.get("truque", "") == "balanco":
			var b := int(contagens.get(c, int(c.extra.get("balanco", 0))))
			if b % 2 == 1:
				texto = "MERGULHO"
				cor = Color("ffd85c")
			contagens[c] = b + 1
		_fila.add_child(_texto(texto, 18, cor))


func _desenhar_lista() -> void:
	for filho in _menu_linhas.get_children():
		filho.queue_free()
	for i in _lista_itens.size():
		var item: Dictionary = _lista_itens[i]
		var ok: bool = item.get("ok", true)
		var cor: Color = item.get("cor", Color.WHITE) if ok else Color("707080")
		if i == _lista_indice:
			cor = COR_DESTAQUE if ok else Color("8a8060")
		_menu_linhas.add_child(_texto(("▶ " if i == _lista_indice else "   ") + String(item["texto"]), 24, cor))
	# o menu cresce para cima, sem sair da tela
	_menu_caixa.reset_size()
	_menu_caixa.position.y = 704.0 - (34.0 * _lista_itens.size() + 56.0)
	var dica: String = _lista_itens[_lista_indice].get("dica", "")
	_mensagem.text = dica


func _fechar_menu() -> void:
	_menu_caixa.visible = false
	_mensagem.text = ""


func _mostrar_cursor(area: String) -> void:
	_cursor.set_meta("area", area)
	var alvo: Combatente = _alvos[_alvo_indice]
	_cursor.visible = true
	_cursor.global_position = alvo.ponto_mira() + Vector2(-14, -120)
	var marcados := [alvo]
	if area != "unico":
		marcados = _alvos_da_area(alvo, area)
	for c in herois + inimigos:
		var brilho := Color(1.35, 1.35, 1.0) if marcados.has(c) else Color.WHITE
		c.modulate = Color(brilho.r, brilho.g, brilho.b, c.modulate.a)
	_mensagem.text = alvo.nome + ("  (área)" if area != "unico" else "")


func _destacar_heroi(h) -> void:
	for outro in herois:
		var l: Dictionary = _linhas_status[outro]
		l["nome"].add_theme_color_override("font_color", COR_DESTAQUE if outro == h else Color.WHITE)


func _avisar(texto: String, segundos: float) -> void:
	_mensagem.text = texto
	await get_tree().create_timer(segundos).timeout
	if _mensagem.text == texto:
		_mensagem.text = ""


func _tem_algum_item() -> bool:
	for iid in DadosBatalha.ITENS.keys():
		if int(Jogo.itens.get(iid, 0)) > 0:
			return true
	return false


func _mostrar_painel_fim(linhas: Array) -> void:
	_painel_fim = PanelContainer.new()
	_painel_fim.add_theme_stylebox_override("panel", _estilo())
	_painel_fim.position = Vector2(400, 200)
	_painel_fim.custom_minimum_size = Vector2(480, 0)
	add_child(_painel_fim)
	var col := VBoxContainer.new()
	_painel_fim.add_child(col)
	for i in linhas.size():
		var l := _texto(linhas[i], 30 if i == 0 else 24, COR_DESTAQUE if i == 0 else Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	col.add_child(_texto("", 10))
	var z := _texto("Z para continuar", 18, Color("c0c0d0"))
	z.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(z)
	_modo_entrada = "confirmar"
	_quadro_abriu = Engine.get_process_frames()
	await _escolheu


## Música própria de cada chefe (id do inimigo -> nome no som.gd). Chefe fora da
## lista usa "chefe"; luta comum usa "batalha".
const MUSICA_CHEFE := {
	"sentinela": "chefe_sentinela",
	"pendulo": "chefe_abade",
	"abade": "chefe_abade",
	"abade_olho": "chefe_abade",
	"guardiao_domo": "chefe_guardiao",
	"rainha_hoela": "chefe_hoela",
}


func _musica_da_batalha(tem_chefe: bool) -> String:
	for e in inimigos:
		if MUSICA_CHEFE.has(e.id):
			return MUSICA_CHEFE[e.id]
	return "chefe" if tem_chefe else "batalha"
