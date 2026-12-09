extends Node2D
## Ato I, Parte 2, cena 8: Floresta dos Ninhos.
## Duas escadas fechadas por cipós (alavancas: floresta_alavanca_1 e floresta_alavanca_2),
## uma criança Vaerin escondida e um velho Vaerin cego, poleiro de salvar e o elevador de cipó.
## No elevador, os batedores cercam o grupo (ato1_floresta_presos) e levam todos ao Ninho-Mãe.

const NPC_CENA := preload("res://cenas/personagens/pescador.tscn")
const TEX_VAERIN := preload("res://assets/monstros/vaerin_andar.png")
const CENA_NINHO := "res://cenas/cenarios/coroas_ninho_mae.tscn"

const POS_ELEVADOR := Vector2(852, 118)
const POS_GAIOLA := Vector2(852, 112)   # chão da gaiola pintada no cenário

const CHEGADA := """
* Árvores do tamanho de torres. Casas redondas de galhos presas nos troncos.
Iara: É o mesmo vale das cachoeiras. Só que trezentos anos mais novo.
Kiro: Umidade alta. Penas no chão: muitas. Estamos sendo observados: 94% de certeza.
"""
const CRIANCA := """
Criança Vaerin: Humanos! Mamãe disse que humanos comem ovo!
Ren: A gente não come ovo. Quer dizer... não ovo de gente.
Criança Vaerin: E o balde de metal? Ele come?
Kiro: Eu como eletricidade. E sou um autômato.
"""
const CRIANCA_DEPOIS := """
Criança Vaerin: Eu não vou contar para ninguém que vocês estão aqui. Só para a mamãe. E para a Rainha.
"""
const VELHO := """
Vaerin cego: Passos de humano. E um zumbido de abelha de ferro.
Vaerin cego: Esse cheiro de vidro... é o Olho? Não. É um irmão do Olho.
Vaerin cego: O Olho do Ninho sumiu na última lua cheia. Desde então, as folhas lá de cima envelhecem.
Vaerin cego: Se vocês têm um irmão dele, a Rainha vai querer ver.
"""
const VELHO_DEPOIS := """
Vaerin cego: Subam pelo elevador de cipó. Mas subam devagar. A Rainha não gosta de pressa.
"""
const ELEVADOR := """
* Asas por todos os lados. Doze arcos apontados para o grupo.
Vaerin: Humanos. E um... balde de metal.
Kiro: Eu sou um autômato. Baldes não falam.
Vaerin: A Rainha quer ver quem rouba o Olho do Ninho e depois volta para buscar mais.
Ren: A gente não roubou nada!
Vaerin: Então diga isso a ela. Subam.
"""

var _rodando := false


func _ready() -> void:
	var cena := get_tree().current_scene
	var luz := CanvasModulate.new()
	luz.color = Color(1.0, 0.93, 0.8)
	cena.add_child.call_deferred(luz)
	_criar_vaerin.call_deferred("CriancaVaerin", "Criança Vaerin", Vector2(205, 486), CRIANCA, CRIANCA_DEPOIS, 0.7, Color(1, 1, 1))
	_criar_vaerin.call_deferred("VelhoVaerin", "Vaerin cego", Vector2(600, 246), VELHO, VELHO_DEPOIS, 1.0, Color(0.82, 0.8, 0.78))
	if not Jogo.flags.get("ato1_floresta", false):
		_chegada.call_deferred()


func _criar_vaerin(no: String, nome: String, pos: Vector2, falas: String, depois: String, escala: float, cor: Color) -> void:
	var npc := NPC_CENA.instantiate()
	npc.name = no
	var spr := npc.get_node("Sprite") as Sprite2D
	spr.texture = TEX_VAERIN
	spr.offset = Vector2(0, -62)
	spr.modulate = cor
	npc.scale = Vector2(escala, escala)
	npc.set("nome", nome)
	var flag := "floresta_" + no.to_lower()
	npc.set("roteiro", depois if Jogo.flags.get(flag, false) else falas)
	npc.set("flag_ao_falar", flag)
	npc.set("distancia_conversa", 80.0)
	npc.position = pos
	get_tree().current_scene.get_node("Mundo").add_child(npc)


func _chegada() -> void:
	_rodando = true
	await get_tree().process_frame
	while Jogo.em_transicao:
		await get_tree().process_frame
	Jogo.flags["ato1_floresta"] = true
	await Jogo.mostrar_titulo("Floresta dos Ninhos", 2.5)
	await Dialogo.falar(Roteiro.ler(CHEGADA))
	Jogo.mostrar_aviso("Sigam a trilha até o elevador de cipó, lá no alto.")
	_rodando = false


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	for no in ["CriancaVaerin", "VelhoVaerin"]:
		var flag: String = "floresta_" + str(no).to_lower()
		if Jogo.flags.get(flag, false):
			var npc := get_tree().current_scene.get_node_or_null("Mundo/" + no)
			if npc and not npc.has_meta("trocou"):
				npc.set_meta("trocou", true)
				npc.set("falas", Roteiro.ler(CRIANCA_DEPOIS if no == "CriancaVaerin" else VELHO_DEPOIS))
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador and jogador.global_position.distance_to(POS_ELEVADOR) < 45.0 and not Jogo.flags.get("ato1_tregua", false):
		_elevador()


func _elevador() -> void:
	_rodando = true
	if not ResourceLoader.exists(CENA_NINHO):
		await Dialogo.falar([{"texto": "O elevador de cipó sobe até o Ninho-Mãe. (em construção)"}])
		var j := get_tree().get_first_node_in_group("jogador") as Node2D
		j.global_position += Vector2(-40, 10)
		_rodando = false
		return
	Jogo.em_transicao = true
	await Dialogo.falar(Roteiro.ler(ELEVADOR))
	Jogo.flags["ato1_floresta_presos"] = true
	await _subir_elevador()
	Jogo.em_transicao = false
	Jogo.trocar_cenario(CENA_NINHO, "entrada")


## O grupo entra na gaiola do elevador e sobe para a copa (some no alto).
func _subir_elevador() -> void:
	var grupo: Array = []
	var j := get_tree().get_first_node_in_group("jogador") as Node2D
	if j:
		grupo.append(j)
	for s in get_tree().get_nodes_in_group("equipe"):
		if s is Node2D and not grupo.has(s):
			grupo.append(s)
	var t := create_tween().set_parallel()
	for i in grupo.size():
		var alvo := POS_GAIOLA + Vector2((i - (grupo.size() - 1) / 2.0) * 10.0, 0)
		t.tween_property(grupo[i], "global_position", alvo, 0.5)
	await t.finished
	Som.efeito("golpe", -10.0)
	await Dialogo.falar([{"texto": "* O elevador de cipó range... e começa a subir, até a copa mais alta."}])
	var t2 := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	for n in grupo:
		t2.tween_property(n, "global_position:y", (n as Node2D).global_position.y - 160.0, 1.6)
		t2.tween_property(n, "modulate:a", 0.0, 1.6)
	await t2.finished
