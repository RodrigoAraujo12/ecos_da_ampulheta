extends Node2D
## Ato I, cripta: o Encapuzado entrega o fragmento ao Abade Morrow, luta em duas fases
## (Pêndulo Colossal, depois o Abade), o fragmento escolhe o Ren e abre uma Fenda
## que leva o grupo de volta ao Presente (Planalto Real, à noite).
## Os textos estão aqui embaixo: edite à vontade.

@export var raio := 110.0
@export var abade: NodePath
@export var encapuzado: NodePath

const ANTES_1 := """
* O Encapuzado do Prólogo se ajoelha diante de um velho de manto vermelho e entrega o fragmento.
Encapuzado: Mestre. Trouxe do futuro, como o senhor mandou.
Abade Morrow: Bom trabalho, irmão. Trezentos anos de espera... e a Semente ainda tem fome.
* O Abade encaixa o fragmento na ponta do Pêndulo Colossal. Ele começa a se mover sozinho.
"""

const ANTES_2 := """
Abade Morrow: Ah. Visitas. E... Brann. Meu primeiro milagre. Você voltou para casa.
Tobias: Devolva o que você tirou de mim.
Abade Morrow: Tirei? Eu te dei a eternidade. Sem fome, sem sono, sem velhice. Você devia me agradecer.
Iara: Você transforma gente em casca vazia e chama isso de presente?
Abade Morrow: Chamo de ensaio. Quando a Semente despertar, o mundo inteiro vai parar. Ninguém mais vai sofrer, porque nada mais vai acontecer.
Ren: Um mundo parado não é um mundo. É um túmulo.
Abade Morrow: Fala como alguém que tem muito tempo pela frente. Vamos ver.
"""

const FASE_2 := """
* O Pêndulo Colossal racha e despenca. O Abade avança, furioso.
Abade Morrow: Meu pêndulo! Insolentes... então eu mesmo marco a hora de vocês!
"""

const DEPOIS := """
* O Abade cai de joelhos. O fragmento se solta do pêndulo e voa até a mão do Ren.
Abade Morrow: Não... ele escolheu você? Um garoto?
* As doze armaduras nos nichos tremem e caem, vazias. Um sopro de vento passa pela cripta.
Tobias: ...Estão livres. Os meus homens. Eu senti.
Ren: E você, Tobias?
Tobias: Ainda estou aqui dentro. Mas lembrei de uma coisa. O nome da minha irmã. Ana.
Abade Morrow: Riam enquanto podem. A Ordem tem irmãos em todas as eras. O Ponteiro não para.
"""

const FENDA := """
* O Abade e o Encapuzado somem numa nuvem de fumaça vermelha.
* Entre os destroços do pêndulo, Ren encontra uma engrenagem partida e a guarda.
* Ren recebeu a Engrenagem Partida! Agora a Areia também pode ATRASAR um inimigo.
* O fragmento na mão do Ren começa a girar. O ar se rasga.
Iara: Outra Fenda! Ren, segura firme!
"""

var _rodando := false


func _ready() -> void:
	if Jogo.flags.get("ato1_abade_vencido", false):
		for caminho in [abade, encapuzado]:
			var n := get_node_or_null(caminho)
			if n:
				n.queue_free()
		queue_free()


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador and jogador.global_position.distance_to(global_position) < raio:
		_rodar(jogador)


func _rodar(jogador: Node2D) -> void:
	_rodando = true
	Jogo.flags["ato1_cripta"] = true
	var a := get_node_or_null(abade) as Node2D
	var e := get_node_or_null(encapuzado) as Node2D
	await Dialogo.falar(Roteiro.ler(ANTES_1))
	await _tremer(jogador, 0.8)
	if a:
		a.olhar_para(jogador.global_position)
	if e:
		e.olhar_para(jogador.global_position)
	Som.musica("vilao")
	await Dialogo.falar(Roteiro.ler(ANTES_2))
	await Cinema.tocar("pendulo")

	var resultado := await Jogo.batalha(["morcego", "pendulo", "morcego"], {
		"sem_fuga": true, "historia": true, "fragmento": true,
		"fase2": {"depois_de": "pendulo", "id": "abade", "falas": FASE_2, "areia": 100, "video": "abade"},
	})
	if resultado != "vitoria":
		return  # derrota: o cenário recomeça

	await Dialogo.falar(Roteiro.ler(DEPOIS))
	for n in [a, e]:
		if n:
			n.derrotado()
	Jogo.flags["ato1_abade_vencido"] = true
	Jogo.flags["areia_atrasar"] = true
	Jogo.itens["engrenagem_partida"] = 1
	# as falas até "o ar se rasga" vêm antes da Fenda aparecer
	var falas: Array = Roteiro.ler(FENDA)
	var corte := falas.size()
	for i in falas.size():
		if "rasga" in String(falas[i].get("texto", "")):
			corte = i
			break
	await Dialogo.falar(falas.slice(0, corte + 1))
	Som.parar_musica(1.0)
	var fenda := Fenda.criar(get_tree().current_scene, jogador.global_position + Vector2(70, -90))
	await Jogo.piscar(Color("8a3cff"), 0.3)
	_tremer(jogador, 1.4)
	await fenda.abrir()
	if corte + 1 < falas.size():
		await Dialogo.falar(falas.slice(corte + 1))
	Jogo.em_transicao = true
	await fenda.puxar([jogador] + get_tree().get_nodes_in_group("equipe"))
	await fenda.fechar()
	await Jogo.piscar(Color.WHITE, 0.8)
	Jogo.em_transicao = false
	Jogo.trocar_cenario("res://cenas/cenarios/planalto_real.tscn", "fenda")


func _tremer(jogador: Node2D, segundos: float) -> void:
	var camera := jogador.get_node_or_null("Camera") as Camera2D
	if camera == null:
		return
	var fim := Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < fim:
		camera.offset = Vector2(randf_range(-6, 6), randf_range(-4, 4))
		await get_tree().process_frame
	camera.offset = Vector2.ZERO
