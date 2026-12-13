extends Node2D
## Ato I, Parte 2, cena 5: o Domo Abrigo (Futuro Parado).
## Ren dá corda no Kiro com a chave; o Guardião do Domo ataca (Kiro luta como convidado);
## depois, a gravação do Dia da Ampulheta e o plano para salvar o Tobias.
## Flags: ato1_domo (acordou o Kiro), kiro_na_equipe, ato1_gravacao (fim; Fenda de volta às Coroas).

const TEX_KIRO := preload("res://assets/personagens/kiro_andar.png")
const TEX_TOBIAS := preload("res://assets/personagens/tobias_andar.png")
const TEX_GUARDIAO := preload("res://assets/monstros/guardiao_domo_batalha.png")
const CENA_VOLTA := "res://cenas/cenarios/coroas_ponte.tscn"

const POS_CAPSULA := Vector2(465, 262)
const POS_GATILHO := Vector2(465, 330)
const POS_GUARDIAO := Vector2(640, 250)

const ENTRADA := """
* Dentro do domo, o ar tem cheiro de óleo. Aqui o tempo anda, devagar.
Iara: Está vendo? Aqui as luzes piscam. Isso aqui ainda funciona.
Ren: Tem alguém na cápsula.
* Um robô pequeno, branco e azul, de olhos apagados. Nas costas, um buraco de corda.
Ren: Fechadura de corda. Igual à da minha chave.
Iara: Ren, não sabemos o que isso faz.
Ren: É um relógio parado. E eu conserto relógios.
* Ren encaixa a chave. Três voltas. Clic, clic, clic.
"""
const ACORDA := """
* Os olhos do robô acendem.
Kiro: ...Sistema K-7. Data: erro. Hora: erro.
Kiro: Vocês têm movimento. Ninguém tem movimento há mil e um anos.
Kiro: Lis? Cadê a Lis?
* Um alarme toca. Do fundo do domo, algo grande se levanta.
Kiro: Guardião-1 ativado. Ele acha que vocês são invasores. Ele acha isso de todo mundo.
"""
const DEPOIS := """
Kiro: Guardião-1 era o meu irmão mais velho. O vidro roxo no olho dele não era dele.
* Kiro tira um caco roxo do rosto do Guardião. É pequeno, mas brilha como o fragmento do Ren.
Kiro: Mostrando o último registro. Ano 11.999. O Dia da Ampulheta.
"""
const GRAVACAO := """
* Uma menina de capa amarela amarra um cachecol vermelho no pescoço do Kiro.
Lis: Pronto! Agora você não pega friagem. Robô pega friagem?
Kiro: (gravação) Negativo.
Lis: Pega sim. Olha o céu, Kiro! Tem uma coisa enorme no céu!
* Sobre a baía, uma ampulheta de vidro se abre como um casulo.
* A areia começa a cair para cima. A chuva para. A Lis para no meio da risada.
* A gravação acaba.
"""
const CONVERSA := """
Kiro: Eu fiquei no domo esperando a Lis voltar a se mexer.
Iara: A Ampulheta... aparece quando os doze fragmentos se juntam.
Kiro: Correto. Este registro também mostra: doze pontos de energia caíram juntos, de doze lugares do mar.
Ren: Então dá para impedir. Se ninguém juntar os doze.
Kiro: Hipótese aceita. Eu vou junto.
Kiro: Se o futuro mudar, este futuro não existe. E eu talvez também não.
Kiro: Mas a Lis volta a se mexer. Aceito a troca.
Kiro: O cavaleiro na praça está preso pela regra do lugar onde a alma dele foi amarrada.
Kiro: Levem ele de volta à época dele, e ele volta a andar.
Ren: E como a gente volta?
Kiro: O domo tem um calibrador de Fendas. O fragmento de vocês mais o caco do meu irmão dão energia para uma viagem.
Kiro: Destino detectado: o lugar de onde o caco veio. Floresta, 300 anos antes do seu Presente. Muitas penas.
Iara: Penas... os Vaerin.
* Kiro sai e volta da praça com o Tobias congelado nas costas, sem esforço.
Kiro: Este cavaleiro pesa 41 quilos. Ele é oco.
Ren: Ele vai adorar saber disso.
"""

var _rodando := false
var _kiro: Sprite2D


func _ready() -> void:
	if Jogo.flags.get("ato1_gravacao", false):
		set_process(false)
		return
	if not Jogo.flags.get("ato1_domo", false):
		_kiro = _sprite(TEX_KIRO, POS_CAPSULA, 0)
		_kiro.material = preload("res://scripts/npc.gd").material_estatua()   # desligado


func _sprite(tex: Texture2D, pos: Vector2, quadro: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = 5
	s.vframes = 3
	s.frame = quadro * 5 + 4
	s.offset = Vector2(0, -50)
	s.position = pos
	# mesmo tamanho dos outros personagens deste cenário
	s.scale = Vector2.ONE * float(get_tree().current_scene.get("escala_personagens"))
	get_tree().current_scene.get_node("Mundo").add_child.call_deferred(s)
	return s


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	if jogador.global_position.distance_to(POS_GATILHO) < 55.0:
		_acordar(jogador)


func _acordar(jogador: Node2D) -> void:
	_rodando = true
	Jogo.em_transicao = true
	if jogador.has_method("olhar_direcao"):
		jogador.olhar_direcao(Vector2.UP)
	await Dialogo.falar(Roteiro.ler(ENTRADA))
	Som.efeito("confirmar")
	if _kiro:
		_kiro.material = null
		var t := create_tween()
		t.tween_property(_kiro, "position:y", POS_CAPSULA.y + 20.0, 0.4).set_trans(Tween.TRANS_BACK)
		await t.finished
	await Jogo.piscar(Color("6ad0ff"), 0.25)
	Jogo.flags["ato1_domo"] = true
	var falas := Roteiro.ler(ACORDA)
	await Dialogo.falar(falas.slice(0, 4))
	Som.parar_musica(0.5)
	# o Guardião se levanta no fundo do domo
	var g := Sprite2D.new()
	g.texture = TEX_GUARDIAO
	g.hframes = 4
	g.offset = Vector2(0, -TEX_GUARDIAO.get_height() / 2.0)
	g.scale = Vector2.ONE * 0.9
	g.flip_h = true
	g.position = POS_GUARDIAO
	g.modulate.a = 0.0
	get_tree().current_scene.get_node("Mundo").add_child(g)
	var t2 := create_tween()
	t2.tween_property(g, "modulate:a", 1.0, 0.6)
	await Jogo.piscar(Color("b070ff"), 0.3)
	await Dialogo.falar(falas.slice(4))
	Som.musica("vilao")
	await Cinema.tocar("guardiao_domo")
	Jogo.em_transicao = false
	var resultado := await Jogo.batalha(["drone_congelado", "guardiao_domo", "drone_congelado"], {"convidados": ["kiro"], "sem_fuga": true, "historia": true})
	if resultado != "vitoria":
		return   # derrota: o cenário recomeça
	Jogo.em_transicao = true
	g.frame = 2
	var some := create_tween()
	some.tween_property(g, "modulate", Color(0.5, 0.5, 0.6, 1.0), 0.6)
	Jogo.flags["kiro_na_equipe"] = true
	Jogo.itens["caco_guardiao"] = 1
	await Dialogo.falar(Roteiro.ler(DEPOIS))
	await _gravacao()
	await Dialogo.falar(Roteiro.ler(CONVERSA))
	# o Kiro entra na equipe (o sprite parado vira o seguidor)
	if _kiro:
		_kiro.queue_free()
	var cena := get_tree().current_scene
	if cena.has_method("adicionar_equipe"):
		cena.adicionar_equipe(jogador.global_position)
	Jogo.flags["ato1_gravacao"] = true
	# o calibrador abre a Fenda para as Coroas
	Som.parar_musica(1.0)
	var fenda := Fenda.criar(cena, POS_CAPSULA + Vector2(0, 40))
	await Jogo.piscar(Color("8a3cff"), 0.3)
	await fenda.abrir()
	Jogo.itens.erase("caco_guardiao")
	await fenda.puxar([jogador] + get_tree().get_nodes_in_group("equipe"))
	await fenda.fechar()
	await Jogo.piscar(Color.WHITE, 0.8)
	Jogo.flags["ato1_volta_coroas"] = true
	Jogo.em_transicao = false
	Jogo.trocar_cenario(CENA_VOLTA, "fenda_volta")
	_rodando = false


## A gravação: tela escura com moldura de tela antiga, linhas de varredura e chiado.
func _gravacao() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 5
	add_child(camada)
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	camada.add_child(fundo)
	var tela := Panel.new()
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color("0d1a24")
	estilo.border_color = Color("6ad0ff")
	estilo.set_border_width_all(6)
	estilo.set_corner_radius_all(18)
	tela.add_theme_stylebox_override("panel", estilo)
	tela.position = Vector2(240, 60)
	tela.size = Vector2(800, 380)
	tela.modulate.a = 0.0
	camada.add_child(tela)
	var linhas := _Varredura.new()
	linhas.size = tela.size
	tela.add_child(linhas)
	var rotulo := Label.new()
	rotulo.text = "REGISTRO K-7  ·  ANO 11.999  ·  DIA DA AMPULHETA"
	rotulo.add_theme_font_size_override("font_size", 22)
	rotulo.add_theme_color_override("font_color", Color("6ad0ff"))
	rotulo.position = Vector2(30, 22)
	tela.add_child(rotulo)
	var ampulheta := Label.new()
	ampulheta.text = "⌛"
	ampulheta.add_theme_font_size_override("font_size", 150)
	ampulheta.add_theme_color_override("font_color", Color("e8d9a8"))
	ampulheta.position = Vector2(330, 80)
	tela.add_child(ampulheta)
	var t := create_tween().set_parallel()
	t.tween_property(fundo, "color:a", 0.85, 0.6)
	t.tween_property(tela, "modulate:a", 1.0, 0.8)
	await t.finished
	await Dialogo.falar(Roteiro.ler(GRAVACAO))
	var t2 := create_tween().set_parallel()
	t2.tween_property(fundo, "color:a", 0.0, 0.6)
	t2.tween_property(tela, "modulate:a", 0.0, 0.4)
	await t2.finished
	camada.queue_free()


class _Varredura extends Control:
	var _t := 0.0
	func _process(d: float) -> void:
		_t += d
		queue_redraw()
	func _draw() -> void:
		var y := 0.0
		while y < size.y:
			draw_rect(Rect2(6, y, size.x - 12, 1), Color(0.4, 0.8, 1.0, 0.07))
			y += 4.0
		var faixa := fmod(_t * 90.0, size.y)
		draw_rect(Rect2(6, faixa, size.x - 12, 18), Color(0.5, 0.9, 1.0, 0.08))
