extends Node2D
## Ato I, Parte 2, cenas 6 e 7: de volta à Ponte de Brann, três semanas depois.
## Chegada pela Fenda do Domo (ato1_volta_coroas): o Tobias volta a se mexer.
## No acampamento, o capitão não reconhece o Tobias e vai queimar a floresta ao nascer do sol;
## o Tobias fica (fora da equipe) e a saída oeste abre (ato1_oeste_livre).
## Opcional: a Ana, irmã do Tobias, na tenda (ato1_ana; dá 2 Tônicos).

const TEX_TOBIAS := preload("res://assets/personagens/tobias_andar.png")
const TEX_ANA := preload("res://assets/personagens/ana_andar.png")
const NPC_CENA := preload("res://cenas/personagens/camponesa.tscn")
const NPC_TOBIAS := preload("res://cenas/personagens/pescador.tscn")
const CENA_FLORESTA := "res://cenas/cenarios/coroas_floresta.tscn"

const POS_CHEGADA := Vector2(2112, 1150)
const POS_CAPITAO := Vector2(2130, 850)
const POS_TOBIAS_ACAMPAMENTO := Vector2(2180, 870)
const POS_ANA := Vector2(2050, 960)

const CHEGADA := """
* A Fenda cospe três pessoas e uma armadura na grama.
* A armadura do Tobias perde o cinza, de baixo para cima.
Tobias: ...e foi aí que eu... Onde estamos? Por que esse robô está me carregando?
Kiro: Bom dia, cavaleiro. Você ficou parado 2 horas e 14 minutos.
Tobias: Ren, quem é o pequeno?
Ren: Kiro. Longa história. A gente te conta na fogueira.
Kiro: Correto. Eu também gosto de fogueira. Nunca vi uma.
"""
const ACAMPAMENTO := """
Capitão: Vocês de novo. Onde está o Sir Brann? Sumiu há três semanas, depois de ir com vocês à Catedral.
Tobias: Estou bem aqui, capitão.
Capitão: Uma armadura que fala não é o Sir Brann. O Sir Brann tinha rosto.
Capitão: Os corujas mataram ele. E amanhã, ao nascer do sol, a gente queima a floresta inteira.
Iara: Vocês vão queimar a casa deles por uma coisa que eles não fizeram?
Capitão: Eles roubaram o nosso cavaleiro. A gente rouba a floresta deles.
Tobias: Ren. Eu fico. Se tem alguém que pode segurar este exército, é o cavaleiro que eles acham que morreu.
Tobias: Vocês vão até a Rainha. Tragam uma prova de que os Vaerin não têm culpa.
"""
const CAPITAO_DEPOIS := """
Capitão: Ao nascer do sol, a floresta queima. Se querem salvar alguém, sejam rápidos.
"""
const TOBIAS_FICA := """
Tobias: Vão pela margem oeste. Eu seguro o capitão aqui o quanto der.
"""
const ANA := """
Ana: Precisa de curativo? Ah... você é o amigo da armadura.
Ana: O meu irmão também usava uma assim. Ele sumiu. Dizem que os corujas...
Ana: Eu não acredito. O Tobias nunca perdeu uma luta para um coruja. Ele perdia para mim, no braço de ferro.
Ana: Tome, leve isto. Para a viagem.
* Ren recebeu 2 Tônicos.
* Do outro lado do acampamento, a armadura do Tobias olha para a tenda por um bom tempo.
"""
const ANA_DEPOIS := """
Ana: Se encontrar o meu irmão, diga que eu guardei a parte dele do bolo.
"""
const TOBIAS_ANA := """
Tobias: Ela cresceu. Tem a risada da nossa mãe.
Tobias: Não conta para ela, Ren. Ainda não. Eu não tenho nem rosto para mostrar.
"""

var _rodando := false
var _tobias: Node2D


func _ready() -> void:
	if not Jogo.flags.get("ato1_volta_coroas", false):
		set_process(false)
		return
	var cena := get_tree().current_scene
	# fim de tarde: tudo mais alaranjado
	var tarde := CanvasModulate.new()
	tarde.color = Color(1.0, 0.86, 0.72)
	cena.add_child.call_deferred(tarde)
	# o capitão agora fala outra coisa
	var capitao := cena.get_node_or_null("Mundo/Capitao")
	if capitao:
		capitao.set("flag_troca", "")
		capitao.set("falas", Roteiro.ler(CAPITAO_DEPOIS))
	# a margem oeste abre depois da conversa no acampamento
	var oeste := cena.get_node_or_null("Saidas/MargemOeste")
	if oeste:
		oeste.set("requer_flag", "ato1_oeste_livre")
		if ResourceLoader.exists(CENA_FLORESTA):
			oeste.set("cena_destino", CENA_FLORESTA)
			oeste.set("spawn_destino", "da_ponte")
		else:
			oeste.set("requer_flag", "nunca")
			oeste.set("aviso_bloqueado", "A Floresta dos Ninhos fica a oeste. (em construção)")
	_criar_ana.call_deferred()
	if Jogo.flags.get("ato1_acampamento", false):
		_criar_tobias_npc.call_deferred(POS_TOBIAS_ACAMPAMENTO)
	else:
		_chegada.call_deferred()


func _criar_ana() -> void:
	var ana := NPC_CENA.instantiate()
	ana.name = "Ana"
	ana.set("nome", "Ana")
	ana.set("roteiro", ANA if not Jogo.flags.get("ato1_ana", false) else ANA_DEPOIS)
	ana.set("flag_ao_falar", "ato1_ana_falou")
	ana.set("distancia_conversa", 75.0)
	ana.position = POS_ANA
	get_tree().current_scene.get_node("Mundo").add_child(ana)
	var s := ana.get_node_or_null("Sprite") as Sprite2D
	if s:
		s.texture = TEX_ANA


func _criar_tobias_npc(pos: Vector2) -> Node2D:
	var npc := NPC_TOBIAS.instantiate()
	npc.name = "TobiasAcampamento"
	var spr := npc.get_node("Sprite") as Sprite2D
	spr.texture = TEX_TOBIAS
	spr.offset = Vector2(0, -62)
	npc.set("nome", "Tobias")
	npc.set("roteiro", TOBIAS_FICA)
	npc.set("flag_troca", "ato1_ana")
	npc.set("roteiro_troca", TOBIAS_ANA)
	npc.position = pos
	get_tree().current_scene.get_node("Mundo").add_child(npc)
	_tobias = npc
	return npc


func _chegada() -> void:
	_rodando = true
	await get_tree().process_frame
	while Jogo.em_transicao:
		await get_tree().process_frame
	Jogo.em_transicao = true
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	var npc := _criar_tobias_npc(jogador.global_position + Vector2(70, 6))
	var spr := npc.get_node("Sprite") as Sprite2D
	spr.material = preload("res://scripts/npc.gd").material_estatua()
	await get_tree().create_timer(0.5).timeout
	var falas := Roteiro.ler(CHEGADA)
	await Dialogo.falar(falas.slice(0, 2))
	Som.efeito("magia", -4.0)
	for i in 3:
		spr.material = null
		await get_tree().create_timer(0.15).timeout
		spr.material = preload("res://scripts/npc.gd").material_estatua()
		await get_tree().create_timer(0.15).timeout
	spr.material = null
	await Dialogo.falar(falas.slice(2))
	Jogo.em_transicao = false
	await Jogo.mostrar_titulo("Ponte de Brann\nTrês semanas depois", 3.0)
	Jogo.mostrar_aviso("Falem com o capitão no acampamento.")
	_rodando = false


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	# Ana: depois da primeira conversa, dá os Tônicos (uma vez)
	if Jogo.flags.get("ato1_ana_falou", false) and not Jogo.flags.get("ato1_ana", false):
		Jogo.flags["ato1_ana"] = true
		Jogo.itens["tonico"] = int(Jogo.itens.get("tonico", 0)) + 2
		var ana := get_tree().current_scene.get_node_or_null("Mundo/Ana")
		if ana:
			ana.set("falas", Roteiro.ler(ANA_DEPOIS))
	if Jogo.flags.get("ato1_acampamento", false):
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador and jogador.global_position.distance_to(POS_CAPITAO) < 140.0:
		_acampamento(jogador)


func _acampamento(jogador: Node2D) -> void:
	_rodando = true
	Jogo.em_transicao = true
	if _tobias:
		var t := create_tween()
		t.tween_property(_tobias, "position", POS_TOBIAS_ACAMPAMENTO, 1.0)
		await t.finished
	await Dialogo.falar(Roteiro.ler(ACAMPAMENTO))
	Jogo.flags["ato1_acampamento"] = true
	Jogo.flags["ato1_oeste_livre"] = true
	var fora: Array = Jogo.flags.get("fora_da_equipe", [])
	if not fora.has("tobias"):
		fora.append("tobias")
	Jogo.flags["fora_da_equipe"] = fora
	Jogo.em_transicao = false
	Jogo.salvar()
	Jogo.mostrar_aviso("Atravessem a ponte e sigam pela margem oeste até a Floresta dos Ninhos.")
	_rodando = false
