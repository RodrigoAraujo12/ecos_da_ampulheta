extends Node2D
## Ato I, Parte 2, cenas 2 e 3: a prisão de Vellmor e o gabinete do Chanceler.
## 1. Na cela (ato1_cela): o Ren sai sozinho com a chave de corda; Iara e Tobias ficam
##    fora da equipe (flags["fora_da_equipe"]). Com 4 votos ou mais no julgamento, o
##    carcereiro deixa a despensa aberta (baú).
## 2. Na guarita (ato1_guarita): a "armadura decorativa" é o Tobias; a Iara entra; equipe volta.
## 3. No gabinete (ato1_gabinete): Dorn se revela da Ordem e força o fragmento; a Fenda
##    instável puxa o grupo para o Futuro Parado.

const Bau := preload("res://scripts/bau.gd")
const TEX_IARA := preload("res://assets/personagens/lara_voss_andar.png")
const TEX_TOBIAS := preload("res://assets/personagens/tobias_andar.png")
const TEX_GUARDA := preload("res://assets/personagens/guarda_vellmor_andar.png")
const TEX_DORN := "res://assets/personagens/dorn_andar.png"
const TEX_DORN_PROVISORIO := preload("res://assets/personagens/abade_andar.png")
const CENA_FUTURO := "res://cenas/cenarios/futuro_mare_alta.tscn"

const POS_GUARITA := Vector2(462, 405)
const POS_GABINETE := Vector2(462, 100)
const POS_DORN := Vector2(462, 76)

const CELA := """
* Uma cela de pedra. Uma janela pequena. Uma cama de palha.
Ren: Sem espada, sem fragmento... mas ninguém pensou em tirar a chave de corda.
Ren: Fechadura de três pinos. Igual à do relógio da praça.
* Clic.
"""
const CARCEREIRO := """
* Um papel dobrado foi enfiado entre as grades.
* \"Vi o julgamento. Você não merecia. A despensa ao lado das celas ficou aberta. O gabinete do Chanceler fica lá em cima. Boa sorte. — O carcereiro\"
"""
const GUARITA := """
* Um barulho de metal. A "armadura decorativa" da guarita se mexe.
Tobias: Psst. Ren.
Ren: Tobias?! Você estava aí o tempo todo?
Tobias: Me colocaram na guarita como enfeite. Ninguém revista uma armadura vazia.
Iara: E eu não existo em nenhum registro. Ninguém prende quem não existe.
Iara: O Dorn subiu com o fragmento. Tem luz no gabinete.
"""
const GABINETE_SEM_EQUIPE := """
Ren: (Sozinho e sem arma contra o Chanceler? Melhor achar a Iara e o Tobias primeiro.)
"""
const GABINETE := """
* O Chanceler está de costas, diante de um altar pequeno. O fragmento brilha nas mãos dele.
Chanceler Dorn: "Quando os doze se juntarem, o tempo vai parar, e ninguém mais vai sofrer."
Ren: Esse é o lema da Ordem do Ponteiro.
Chanceler Dorn: Trezentos anos de Ordem, rapaz. Juízes, guardas, padres. Estamos em todo lugar.
Tobias: Então foram vocês que me deixaram assim.
Chanceler Dorn: Sir Brann? Ora, ora. O primeiro Oco ainda anda.
Chanceler Dorn: O Abade Morrow mandou lembranças.
Ren: Devolve o fragmento.
Chanceler Dorn: Pegue, se conseguir.
* Dorn aperta o cristal com força. O cristal estala.
* O ar treme. O fogo das velas para no ar.
Iara: Ele está forçando o fragmento! Vai rasgar o tempo!
"""
const FENDA := """
Chanceler Dorn: Não... não era para...
* O fragmento escapa da mão de Dorn e voa para o Ren.
* A Fenda puxa os três. Dorn se segura na mesa e fica.
"""

var _rodando := false
var _avisou_gabinete := false


func _ready() -> void:
	# a porta da cela só fica trancada enquanto o Ren está preso (depois do julgamento)
	if Jogo.flags.get("ato1_cela", false) or not Jogo.flags.get("ato1_julgamento", false):
		_abrir_porta(false)
	if not Jogo.flags.get("ato1_julgamento", false) or Jogo.flags.get("ato1_gabinete", false):
		set_process(false)
		return
	if Jogo.flags.get("ato1_cela", false) and int(Jogo.flags.get("julgamento_votos", 0)) >= 4:
		_criar_despensa()
	if not Jogo.flags.get("ato1_cela", false):
		Jogo.flags["fora_da_equipe"] = ["lara", "tobias"]
		_cela.call_deferred()


func _criar_despensa() -> void:
	var b := Node2D.new()
	b.set_script(Bau)
	b.set("id_flag", "prisao_despensa")
	b.set("itens", {"tonico": 2, "eter": 1})
	b.position = Vector2(668, 428)
	get_tree().current_scene.get_node("Mundo").add_child.call_deferred(b)


## Grade da porta da cela: gira na dobradiça da direita e solta a passagem.
func _abrir_porta(animar: bool) -> void:
	var cena := get_tree().current_scene
	var tranca := cena.get_node_or_null("TrancaCela")
	if tranca:
		tranca.queue_free()
	var porta := cena.get_node_or_null("Mundo/PortaCela") as Sprite2D
	if porta == null:
		return
	var aberta := Vector2(0.14, 0.55)
	if not animar:
		porta.scale = aberta
		porta.modulate = Color(0.8, 0.8, 0.8)
		return
	Som.efeito("golpe", -12.0)
	var t := create_tween().set_parallel()
	t.tween_property(porta, "scale", aberta, 0.5).set_trans(Tween.TRANS_SINE)
	t.tween_property(porta, "modulate", Color(0.8, 0.8, 0.8), 0.5)
	await t.finished


func _cela() -> void:
	_rodando = true
	await get_tree().process_frame
	for s in get_tree().get_nodes_in_group("equipe"):
		s.queue_free()   # criados antes da flag; o Ren está sozinho
	while Jogo.em_transicao:
		await get_tree().process_frame
	await Dialogo.falar(Roteiro.ler(CELA))
	Som.efeito("confirmar")
	await _abrir_porta(true)
	Jogo.flags["ato1_cela"] = true
	if int(Jogo.flags.get("julgamento_votos", 0)) >= 4:
		await Dialogo.falar(Roteiro.ler(CARCEREIRO))
		_criar_despensa()
	Jogo.mostrar_aviso("Fuja da cela sem ser visto. Os guardas patrulham o corredor.")
	_rodando = false


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	if not Jogo.flags.get("ato1_guarita", false):
		if jogador.global_position.distance_to(POS_GUARITA) < 60.0:
			_guarita(jogador)
		elif jogador.global_position.distance_to(POS_GABINETE) < 60.0 and not _avisou_gabinete:
			_avisou_gabinete = true
			_rodando = true
			await Dialogo.falar(Roteiro.ler(GABINETE_SEM_EQUIPE))
			_rodando = false
	elif jogador.global_position.distance_to(POS_GABINETE) < 60.0:
		_gabinete(jogador)


func _sprite_parado(tex: Texture2D, pos: Vector2, olhar: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = 5
	s.vframes = 3
	s.offset = Vector2(0, -tex.get_height() / 3.0 * 0.48)
	var d := olhar - pos
	if absf(d.x) > absf(d.y):
		s.frame = 1 * 5 + 4
		s.flip_h = d.x > 0.0
	else:
		s.frame = (2 if d.y < 0.0 else 0) * 5 + 4
	s.position = pos
	s.scale = Vector2.ONE * float(get_tree().current_scene.get("escala_personagens"))
	get_tree().current_scene.get_node("Mundo").add_child(s)
	return s


func _guarita(jogador: Node2D) -> void:
	_rodando = true
	Jogo.em_transicao = true
	var tobias := _sprite_parado(TEX_TOBIAS, POS_GUARITA + Vector2(55, -6), jogador.global_position)
	tobias.modulate = Color(0.75, 0.75, 0.8)
	var iara := _sprite_parado(TEX_IARA, POS_GUARITA + Vector2(-120, 30), jogador.global_position)
	var t := create_tween()
	t.tween_property(iara, "position", POS_GUARITA + Vector2(-55, 10), 0.8)
	await Dialogo.falar(Roteiro.ler(GUARITA).slice(0, 3))
	tobias.modulate = Color.WHITE
	await Dialogo.falar(Roteiro.ler(GUARITA).slice(3))
	Jogo.flags.erase("fora_da_equipe")
	Jogo.flags["ato1_guarita"] = true
	tobias.queue_free()
	iara.queue_free()
	var cena := get_tree().current_scene
	if cena.has_method("adicionar_equipe"):
		cena.adicionar_equipe(jogador.global_position)
	Jogo.em_transicao = false
	Jogo.mostrar_aviso("Subam até o gabinete do Chanceler, no alto da escada.")
	_rodando = false


func _gabinete(jogador: Node2D) -> void:
	_rodando = true
	Jogo.em_transicao = true
	var dorn_tex: Texture2D = load(TEX_DORN) if ResourceLoader.exists(TEX_DORN) else TEX_DORN_PROVISORIO
	var dorn := _sprite_parado(dorn_tex, POS_DORN, POS_DORN + Vector2(0, -50))
	if dorn_tex == TEX_DORN_PROVISORIO:
		dorn.modulate = Color(0.75, 0.85, 1.25)
	Som.parar_musica(1.0)
	await Dialogo.falar(Roteiro.ler(GABINETE))
	var fenda := Fenda.criar(get_tree().current_scene, jogador.global_position + Vector2(0, 30))
	await Jogo.piscar(Color("8a3cff"), 0.3)
	await fenda.abrir()
	await Dialogo.falar(Roteiro.ler(FENDA))
	Jogo.itens["fragmento_torre"] = 1
	Jogo.flags["ato1_gabinete"] = true
	Jogo.flags["ato1_fenda_instavel"] = true
	await fenda.puxar([jogador] + get_tree().get_nodes_in_group("equipe"))
	await fenda.fechar()
	await Jogo.piscar(Color.WHITE, 0.8)
	Jogo.em_transicao = false
	if ResourceLoader.exists(CENA_FUTURO):
		Jogo.trocar_cenario(CENA_FUTURO, "fenda")
	else:
		await Jogo.mostrar_titulo("Ato I, Parte 2\nContinua em: O Futuro Parado", 3.5)
		Jogo.mostrar_aviso("Continua no Futuro Parado (em construção).")
	queue_free()
