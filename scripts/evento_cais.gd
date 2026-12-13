extends "res://scripts/evento_fogueira.gd"
## Ato I, Parte 2, cena 10: Cais Entre Horas. A Fenda dos dois fragmentos deixa o grupo numa doca
## fora do tempo. O Barqueiro recebe o grupo; na fogueira, conversas com o Kiro, o Tobias e a Iara
## (a revelação do Mundo-Espelho) e o Ren sozinho com os fragmentos. Ao dormir: fim do Ato I.
## O nó fica no lugar da fogueira. Flags: ato1_cais, ato1_fim.

const TEX_KIRO := preload("res://assets/personagens/kiro_andar.png")
const TEX_BARQUEIRO := preload("res://assets/personagens/barqueiro_andar.png")
const NPC_CENA := preload("res://cenas/personagens/pescador.tscn")
const CENA_TITULO := "res://cenas/titulo.tscn"

@export var pos_barqueiro := Vector2(120, 0)

const CAIS_CHEGADA := """
* O grupo cai numa doca de pedra. Embaixo, não tem mar. Tem céu.
Barqueiro: Quatro passageiros. Um sem coração, um sem rosto, um sem tempo e um sem lugar.
Ren: Quem é você?
Barqueiro: Eu levo quem se perde entre as horas. Este é o Cais Entre Horas.
Barqueiro: Daqui, cada arco leva a uma era. Mas os arcos só acendem com fragmentos.
Barqueiro: Vocês têm dois. Faltam dez. E outros também estão procurando.
Barqueiro: Descansem. A fogueira é de graça.
"""

const CAIS_CONVERSAS := {
	"kiro": ["Conversar com o Kiro", """
Kiro: Esta é a minha primeira fogueira. Temperatura agradável. Barulho agradável.
Ren: Kiro, sobre o que você disse... de deixar de existir.
Kiro: Se o Dia da Ampulheta não acontecer, ninguém constrói um robô para guardar memórias dele.
Kiro: Probabilidade de eu continuar existindo: desconhecida.
Kiro: Probabilidade de a Lis crescer: alta. Eu escolhi a segunda conta.
"""],
	"tobias": ["Conversar com o Tobias", """
Tobias: A Ana está viva, Ren. Trezentos anos atrás, mas viva. Isso é estranho de dizer.
Tobias: Eu quero o meu rosto de volta. Quero que ela me reconheça um dia.
Ren: Quando acharmos o resto da Ordem, a gente acha o ritual também.
"""],
	"iara": ["Conversar com a Iara", """
Iara: Eu prometi que contava. Então vou contar.
Iara: Existe outro mundo. Igual a este, como um reflexo num vidro sujo. Mais fumaça, mais ferro.
Iara: Lá também existe uma Maré-Alta. E lá também existiu um Ren Altair.
Ren: Existiu.
Iara: Ele morreu com sete anos, Ren. Uma febre. A mãe dele nunca superou.
Iara: Ela me criou. O nome dela é Elara.
* O Ren não diz nada por um bom tempo.
Ren: A minha mãe sumiu quando eu tinha sete anos.
Iara: Eu sei. Foi por isso que eu vim.
"""],
	"fragmentos": ["Olhar os dois fragmentos", """
* O fragmento da torre e o Olho do Ninho batem juntos, como dois corações.
* Na água de areia, por um instante, aparece o reflexo de um homem de cabelo cinza e máscara de relógio.
* Quando o Ren olha de novo, não tem ninguém.
"""],
}

const AO_DORMIR := """
Barqueiro: Nenhum arco vai acender para os doze fragmentos se vocês ficarem parados.
Barqueiro: Eles estão espalhados pelas ilhas do Mar Partido. E ninguém atravessa aquele mar sem licença.
Barqueiro: O arco do Presente está aceso. Tem um velho relojoeiro esperando do outro lado, preocupado.
Ren: Mestre Oren.
Barqueiro: Ele tem um barco. Vai precisar dele.
"""

const BARQUEIRO_DEPOIS := """
Barqueiro: O arco do Presente está aceso. Os outros esperam por fragmentos.
"""


func _ready() -> void:
	_noite = CanvasModulate.new()
	_noite.color = Color(0.62, 0.58, 0.78)
	get_parent().add_child.call_deferred(_noite)
	_fogo = FogueiraAnimada.new()
	# alinhada em cima da fogueira pintada no cenário (base do círculo em 484, 286)
	_fogo.scale = Vector2.ONE * 0.8
	_fogo.position = Vector2(-1, 18)
	add_child(_fogo)
	_criar_barqueiro.call_deferred()
	if Jogo.flags.get("ato1_fim", false):
		return
	_rodar_cais.call_deferred()


func _process(delta: float) -> void:
	_tempo += delta


func _criar_barqueiro() -> void:
	var npc := NPC_CENA.instantiate()
	npc.name = "Barqueiro"
	var spr := npc.get_node("Sprite") as Sprite2D
	spr.texture = TEX_BARQUEIRO
	# folha no estilo do Ren (quadros de 112 x 128), em escala normal
	spr.offset = Vector2(0, -62)
	npc.set("nome", "Barqueiro")
	npc.set("roteiro", BARQUEIRO_DEPOIS)
	npc.position = global_position + pos_barqueiro
	get_tree().current_scene.get_node("Mundo").add_child(npc)


func _rodar_cais() -> void:
	await get_tree().process_frame
	while Jogo.em_transicao:
		await get_tree().process_frame
	Jogo.em_transicao = true
	# CG da chegada: o grupo cai da Fenda como luzes e o Barqueiro ergue a lanterna
	await Cinema.tocar("cais_chegada")
	Jogo.em_transicao = true
	Som.musica("ninar")
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	for s in get_tree().get_nodes_in_group("equipe"):
		s.visible = false
	var fogo_pos := global_position
	if jogador:
		jogador.global_position = fogo_pos + Vector2(-80, 30)
		if jogador.has_method("reiniciar_rastro"):
			jogador.reiniciar_rastro()
	_figurante(TEX_IARA, fogo_pos + Vector2(80, 30), fogo_pos, -50.0)
	_figurante(TEX_TOBIAS, fogo_pos + Vector2(-20, -55), fogo_pos)
	_figurante(TEX_KIRO, fogo_pos + Vector2(55, -45), fogo_pos, -50.0)
	Jogo.flags["ato1_cais"] = true
	await Jogo.mostrar_titulo("Cais Entre Horas", 2.5)
	await Dialogo.falar(Roteiro.ler(CAIS_CHEGADA))
	if Jogo.salvar():
		Jogo.mostrar_aviso("Jogo salvo.")
	var feitas := {}
	while true:
		var opcoes := []
		for id in CAIS_CONVERSAS:
			if not feitas.has(id):
				opcoes.append([id, CAIS_CONVERSAS[id][0]])
		opcoes.append(["dormir", "Dormir"])
		var escolha: String = await _menu(opcoes)
		if escolha == "dormir":
			break
		feitas[escolha] = true
		await Dialogo.falar(Roteiro.ler(CAIS_CONVERSAS[escolha][1]))
	await Jogo.escurecer()
	await get_tree().create_timer(0.6).timeout
	await Jogo.clarear()
	await Dialogo.falar(Roteiro.ler(AO_DORMIR))
	Jogo.flags["ato1_fim"] = true
	for id in Jogo.grupo:
		Jogo.grupo[id]["pv"] = -1
		Jogo.grupo[id]["pm"] = -1
	for s in _figurantes:
		s.queue_free()
	_figurantes.clear()
	for s in get_tree().get_nodes_in_group("equipe"):
		s.visible = true
	Jogo.salvar()
	Som.parar_musica(2.0)
	await Jogo.mostrar_titulo("Fim do Ato I\nContinua no Ato II: O Mar Partido", 4.5)
	await Jogo.escurecer()
	Jogo.em_transicao = false
	Jogo.clarear.call_deferred()
	get_tree().change_scene_to_file(CENA_TITULO)
