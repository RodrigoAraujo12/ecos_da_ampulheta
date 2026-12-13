extends Node2D
## Ato I, Parte 2, cena 9: Ninho-Mãe. O segundo julgamento, a Prova do Voo contra a Rainha Hoela
## (acaba com 30% do PV dela), o Abade com o Olho do Ninho (a Rainha luta junto; o Kiro fica de fora
## protegendo o capitão), a trégua e a Fenda dos dois fragmentos, que leva ao Cais Entre Horas.
## Flags: ato1_ninho, ato1_hoela_prova, ato1_abade_2, ato1_tregua.

const NPC_CENA := preload("res://cenas/personagens/pescador.tscn")
const TEX_VAERIN := preload("res://assets/monstros/vaerin_andar.png")
const TEX_TOBIAS := preload("res://assets/personagens/tobias_andar.png")
const TEX_HOELA := preload("res://assets/personagens/hoela_andar.png")
const CENA_ABADE := preload("res://cenas/personagens/abade_mapa.tscn")
const CENA_CAPITAO := preload("res://cenas/personagens/capitao.tscn")
const CENA_CAIS := "res://cenas/cenarios/cais_entre_horas.tscn"

const POS_TRONO := Vector2(460, 168)
const POS_HOELA := Vector2(460, 215)
const POS_GALHO := Vector2(625, 200)
const POS_ESCADA := Vector2(457, 345)

const JULGAMENTO := """
* A Rainha Hoela desce do trono. Ela é alta, de penas brancas e cinzas, e os olhos dourados não piscam.
Hoela: Na última lua cheia, o Olho do Ninho sumiu deste altar.
Hoela: Na mesma noite, um homem de manto vermelho cruzou a minha floresta, fugindo da sua Catedral.
Hoela: E hoje chegam vocês, cheirando ao mesmo vidro.
Ren: Esse homem é o Abade Morrow. A gente lutou contra ele. Foi ele que roubou o Olho, não a gente.
Hoela: Palavras de humano. Ontem, um juiz de vocês também tinha palavras bonitas, não tinha?
Ren: ...Como você sabe disso?
Hoela: Não sei. Mas conheço o rosto de quem acabou de ser julgado injustamente. É o seu.
Iara: Então deixa ele provar.
Hoela: Entre os Vaerin, quem quer ser ouvido pede a Prova do Voo. Luta comigo até eu pousar. Se eu pousar, eu escuto.
Ren: Eu peço a Prova do Voo.
"""
const PROVA_1 := """
Hoela: Eu pousei. Eu escuto.
* Um estalo. Galhos secando. As folhas do salão ficam marrons em segundos.
"""
const PROVA_2 := """
Abade Morrow: Que comovente. A rainha e o ladrãozinho de relógios.
* O Abade Morrow está em cima do galho mais alto, com uma esfera de vidro verde na mão: o Olho do Ninho.
Abade Morrow: Vocês me tiraram a Catedral. Eu tiro a floresta. O Olho faz trezentos anos passarem nesta árvore numa noite só.
Hoela: Morrow!
Abade Morrow: E quando os humanos queimarem o que sobrar, a guerra recomeça. E a guerra junta fragmentos para a Ordem.
* Passos de metal subindo pelo tronco.
"""
const PROVA_3 := """
Tobias: Ninguém vai queimar nada. Eu trouxe o capitão. Ele ouviu tudo.
Capitão: ...Pelo rei. Era um padre o tempo todo.
Kiro: Capitão, fique atrás de mim. Eu protejo. Probabilidade de sucesso: alta.
Hoela: Humanos. Hoje, vocês voam comigo.
"""
const VITORIA_1 := """
* O Olho cai do galho. O Ren pega no ar.
* As folhas voltam a ficar verdes, devagar.
Abade Morrow: Isso não acaba aqui. A Ordem tem mais tempo que vocês.
"""
const VITORIA_2 := """
* O Abade quebra um relógio de bolso e some num clarão vermelho.
Hoela: O Olho do Ninho é nosso há mil anos.
Hoela: Mas vocês foram os primeiros humanos a devolver alguma coisa a esta floresta.
Hoela: Levem. O Olho dorme melhor longe de quem quer usá-lo. E um dia vocês devolvem.
* Ren recebeu o Olho do Ninho.
Tobias: Capitão. As tochas.
Capitão: ...Apaguem as tochas. Por hoje, ninguém queima nada.
Hoela: Por hoje é um bom começo.
* Na mão do Ren, o fragmento da torre e o Olho do Ninho brilham juntos.
Kiro: Leitura de energia: duas peças. Uma Fenda vai abrir em 3, 2...
"""
const HOELA_DEPOIS := """
Hoela: Vá. O vento leva vocês aonde precisam ir.
"""

var _rodando := false
var _hoela: Node2D
var _luz: CanvasModulate


func _ready() -> void:
	var cena := get_tree().current_scene
	_luz = CanvasModulate.new()
	_luz.color = Color(1.0, 0.9, 0.8)
	cena.add_child.call_deferred(_luz)
	_criar_cena.call_deferred()


func _novo_npc(no: String, nome: String, tex: Texture2D, pos: Vector2, escala := 1.0, cor := Color.WHITE) -> Node2D:
	var npc := NPC_CENA.instantiate()
	npc.name = no
	var spr := npc.get_node("Sprite") as Sprite2D
	spr.texture = tex
	spr.offset = Vector2(0, -62)
	spr.modulate = cor
	npc.scale = Vector2(escala, escala)
	npc.set("nome", nome)
	npc.position = pos
	get_tree().current_scene.get_node("Mundo").add_child(npc)
	return npc


func _criar_cena() -> void:
	# guardas Vaerin em volta da arena
	for p in [Vector2(270, 215), Vector2(650, 215), Vector2(300, 300), Vector2(620, 300)]:
		var g := _novo_npc("Guarda%d" % int(p.x), "Vaerin", TEX_VAERIN, p)
		g.set("roteiro", "Vaerin: A Rainha está ouvindo. Fale com ela, não comigo.")
	_hoela = _novo_npc("Hoela", "Hoela", TEX_HOELA, POS_TRONO)
	_hoela.set("roteiro", HOELA_DEPOIS)
	if not Jogo.flags.get("ato1_hoela_prova", false):
		_hoela.set("roteiro", "")
		_julgamento()
	elif not Jogo.flags.get("ato1_tregua", false):
		_hoela.position = POS_HOELA
		_abade()


func _esperar_livre() -> void:
	await get_tree().process_frame
	while Jogo.em_transicao:
		await get_tree().process_frame


## Desce em direção à câmera trocando os quadros de passo da linha da frente (0 a 3),
## e para no quadro parado de frente (4).
func _andar_de_frente(npc: Node2D, alvo: Vector2, dur: float) -> void:
	var spr := npc.get_node("Sprite") as Sprite2D
	spr.flip_h = false
	var t := create_tween()
	t.tween_property(npc, "position", alvo, dur)
	var tempo := 0.0
	while t.is_running():
		tempo += get_process_delta_time()
		spr.frame = int(tempo * 6.0) % 4
		await get_tree().process_frame
	spr.frame = 4


func _julgamento() -> void:
	_rodando = true
	await _esperar_livre()
	Jogo.em_transicao = true
	Jogo.flags["ato1_ninho"] = true
	await Jogo.mostrar_titulo("Ninho-Mãe", 2.5)
	await _andar_de_frente(_hoela, POS_HOELA, 1.2)
	await Dialogo.falar(Roteiro.ler(JULGAMENTO))
	Som.musica("vilao")
	await Cinema.tocar("rainha_hoela")
	Jogo.em_transicao = false
	var r := await Jogo.batalha(["vaerin", "rainha_hoela", "vaerin"], {"sem_fuga": true, "historia": true,
			"ate_pv": 0.3, "frase_fim": "Hoela pousa."})
	if r != "vitoria":
		return
	Jogo.flags["ato1_hoela_prova"] = true
	Jogo.salvar()
	await _abade()


func _abade() -> void:
	_rodando = true
	await _esperar_livre()
	Jogo.em_transicao = true
	await Dialogo.falar(Roteiro.ler(PROVA_1))
	# as folhas envelhecem
	var t := create_tween()
	t.tween_property(_luz, "color", Color(0.85, 0.68, 0.5), 1.2)
	Som.efeito("magia", -4.0)
	var abade := CENA_ABADE.instantiate()
	abade.position = POS_GALHO
	abade.modulate.a = 0.0
	get_tree().current_scene.get_node("Mundo").add_child(abade)
	var t2 := create_tween()
	t2.tween_property(abade, "modulate:a", 1.0, 0.6)
	await Jogo.piscar(Color("c0392b"), 0.25)
	await Dialogo.falar(Roteiro.ler(PROVA_2))
	# o Tobias sobe com o capitão
	var tobias := _novo_npc("TobiasNinho", "Tobias", TEX_TOBIAS, POS_ESCADA + Vector2(-12, 30))
	var capitao := CENA_CAPITAO.instantiate()
	capitao.position = POS_ESCADA + Vector2(20, 40)
	get_tree().current_scene.get_node("Mundo").add_child(capitao)
	var t3 := create_tween().set_parallel()
	t3.tween_property(tobias, "position", Vector2(420, 300), 1.0)
	t3.tween_property(capitao, "position", Vector2(505, 318), 1.2)
	await t3.finished
	await Dialogo.falar(Roteiro.ler(PROVA_3))
	# o Kiro fica protegendo o capitão; o Tobias volta para a equipe
	var fora: Array = Jogo.flags.get("fora_da_equipe", [])
	fora.erase("tobias")
	if not fora.has("kiro"):
		fora.append("kiro")
	Jogo.flags["fora_da_equipe"] = fora
	Jogo.flags["tobias_na_equipe"] = true
	Som.musica("chefe")
	await Cinema.tocar("abade_olho")
	Jogo.em_transicao = false
	var r := await Jogo.batalha(["encapuzado", "abade_olho", "encapuzado"], {"convidados": ["hoela"], "sem_fuga": true, "historia": true})
	if r != "vitoria":
		return
	Jogo.em_transicao = true
	fora = Jogo.flags.get("fora_da_equipe", [])
	fora.erase("kiro")
	Jogo.flags["fora_da_equipe"] = fora
	Jogo.flags["ato1_abade_2"] = true
	var t4 := create_tween()
	t4.tween_property(_luz, "color", Color(1.0, 0.9, 0.8), 2.0)
	await Dialogo.falar(Roteiro.ler(VITORIA_1))
	await Jogo.piscar(Color("c0392b"), 0.3)
	abade.queue_free()
	Jogo.itens["olho_do_ninho"] = 1
	await Dialogo.falar(Roteiro.ler(VITORIA_2))
	Jogo.flags["ato1_tregua"] = true
	tobias.queue_free()
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	var cena := get_tree().current_scene
	if cena.has_method("adicionar_equipe"):
		cena.adicionar_equipe(jogador.global_position)
	_hoela.set("roteiro", HOELA_DEPOIS)
	_hoela.set("falas", Roteiro.ler(HOELA_DEPOIS))
	# os dois fragmentos abrem uma Fenda
	if not ResourceLoader.exists(CENA_CAIS):
		Jogo.em_transicao = false
		Jogo.salvar()
		Jogo.mostrar_aviso("O Cais Entre Horas ainda está em construção.")
		_rodando = false
		return
	Som.parar_musica(1.0)
	var fenda := Fenda.criar(cena, Vector2(460, 250))
	await Jogo.piscar(Color("8a3cff"), 0.3)
	await fenda.abrir()
	await fenda.puxar([jogador] + get_tree().get_nodes_in_group("equipe"))
	await fenda.fechar()
	await Jogo.piscar(Color.WHITE, 0.8)
	Jogo.em_transicao = false
	Jogo.trocar_cenario(CENA_CAIS, "chegada")
	_rodando = false
