extends Node2D
## Prólogo, sala do sino: o Encapuzado acorda a Sentinela da Torre, o grupo luta
## e o fragmento abre a Fenda. Fim do Prólogo.
## A Sentinela fica pendurada no teto da sala do sino (folha de 4 quadros).
## Os textos estão aqui embaixo: edite à vontade.

@export var raio := 300.0
@export var encapuzado: NodePath
@export var sentinela: NodePath   ## Sprite2D do chefe (folha de 4 quadros: parado, ataque, Badalada, dano)

const ANTES := """
Encapuzado: Tarde demais. O fragmento já está no mecanismo.
Ren: Pare! Você não sabe o que está mexendo!
Encapuzado: Sei muito bem. Acorde, guardião! A Hora Zero se aproxima!
* O sino começa a tocar sozinho. As engrenagens do teto giram ao contrário.
* Alguma coisa enorme se mexe dentro do sino...
Iara: Ren... o sino está se abrindo!
"""

const DEPOIS := """
* A Sentinela da Torre desaba, soltando faíscas.
* No mecanismo do relógio, o fragmento brilha cada vez mais forte, num roxo que dói nos olhos.
Iara: Não, não, não! Ele está reagindo ao relógio... igual daquela vez!
Ren: Daquela vez? Iara, do que você está falando?
* O ar no meio da sala se rasga como um pano velho. Areia começa a cair para cima.
Iara: Ren! Segura em mim!
"""

var _rodando := false
var _posicao_original := Vector2.INF


func _ready() -> void:
	if Jogo.flags.get("prologo_completo", false):
		var e := get_node_or_null(encapuzado)
		if e:
			e.queue_free()
		queue_free()


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador and jogador.global_position.distance_to(global_position) < raio:
		_rodar(jogador)


func _rodar(jogador: Node2D) -> void:
	_rodando = true
	var e := get_node_or_null(encapuzado)
	if e:
		e.olhar_para(jogador.global_position)
	await _mover_camera(jogador, global_position + Vector2(0, -120))
	Som.musica("vilao")
	await Dialogo.falar(Roteiro.ler(ANTES))

	if e:
		e.derrotado()  # foge na confusão
	var chefe := get_node_or_null(sentinela) as Sprite2D
	var balanco: Tween
	if Cinema.existe("sentinela"):
		# a descida e a badalada estão no vídeo em CG
		await Cinema.tocar("sentinela")
	elif chefe:
		# desce de dentro do sino, balançando nas correntes
		var base := chefe.position
		chefe.position = base - Vector2(0, 106)
		chefe.modulate.a = 0.0
		chefe.frame = 0
		chefe.visible = true
		var descida := create_tween().set_parallel()
		descida.tween_property(chefe, "position", base, 1.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		descida.tween_property(chefe, "modulate:a", 1.0, 0.6)
		await _tremer(jogador, 1.4)
		balanco = create_tween().set_loops()
		balanco.tween_property(chefe, "rotation_degrees", 4.0, 0.9).set_trans(Tween.TRANS_SINE)
		balanco.tween_property(chefe, "rotation_degrees", -4.0, 0.9).set_trans(Tween.TRANS_SINE)
		await get_tree().create_timer(0.6).timeout
		chefe.frame = 2  # Badalada
		Som.efeito("sino", 4.0, 0.0)
		await Jogo.piscar(Color("ffd85c"), 0.4)
		await _tremer(jogador, 0.6)
		chefe.frame = 0
	else:
		await _tremer(jogador, 1.2)
	if chefe:
		chefe.visible = false   # na tela de batalha ela aparece de novo
	var resultado := await Jogo.batalha(["gargula", "sentinela", "gargula"], {"sem_fuga": true, "historia": true})
	if resultado != "vitoria":
		return  # derrota: o cenário recomeça
	if Cinema.existe("sentinela_fim"):
		# a queda está no vídeo em CG
		if balanco:
			balanco.kill()
		await Cinema.tocar("sentinela_fim")
	elif chefe:
		chefe.visible = true
		# vencido: racha o mostrador, treme e despenca
		chefe.frame = 3
		await _tremer(jogador, 0.8)
		if balanco:
			balanco.kill()
		var queda := create_tween().set_parallel()
		queda.tween_property(chefe, "position:y", chefe.position.y + 70.0, 0.7).set_ease(Tween.EASE_IN)
		queda.tween_property(chefe, "rotation_degrees", 18.0, 0.7)
		queda.tween_property(chefe, "modulate:a", 0.0, 0.7)
		await queda.finished
		chefe.visible = false

	# as falas até "o ar se rasga" vêm antes da Fenda aparecer
	var falas: Array = Roteiro.ler(DEPOIS)
	var corte := falas.size()
	for i in falas.size():
		if "rasga" in String(falas[i].get("texto", "")):
			corte = i
			break
	await Dialogo.falar(falas.slice(0, corte))
	Som.parar_musica(1.0)
	var fenda := Fenda.criar(get_tree().current_scene, (jogador.global_position + global_position) / 2.0 + Vector2(0, -60))
	await Jogo.piscar(Color("8a3cff"), 0.3)
	_tremer(jogador, 1.4)
	await fenda.abrir()
	if corte < falas.size():
		await Dialogo.falar(falas.slice(corte))
	# Ren e Iara são puxados pela Fenda
	Jogo.em_transicao = true
	var grupo: Array = [jogador] + get_tree().get_nodes_in_group("equipe")
	await fenda.puxar(grupo)
	await fenda.fechar()
	await Jogo.piscar(Color.WHITE, 0.8)

	Jogo.flags["prologo_completo"] = true
	await Jogo.mostrar_titulo("Fim do Prólogo\nRen e Iara foram puxados pela Fenda...", 3.5)
	# Ato I: a Fenda leva os dois 300 anos para trás, para a Maré-Alta fortificada
	await Jogo.mostrar_titulo("Ato I\nA Era das Coroas", 2.5)
	Jogo.em_transicao = false
	Jogo.trocar_cenario("res://cenas/cenarios/coroas_mare_alta.tscn", "chegada")


## Desliza a câmera para mostrar `alvo` (o sino). Vector2.INF = volta para o jogador.
## Mexe na posição (e não no offset) para a câmera respeitar as bordas do cenário.
func _mover_camera(jogador: Node2D, alvo: Vector2) -> void:
	var camera := jogador.get_node_or_null("Camera") as Camera2D
	if camera == null:
		return
	if _posicao_original == Vector2.INF:
		_posicao_original = camera.position
	var destino := _posicao_original
	if alvo != Vector2.INF:
		destino = alvo - jogador.global_position
	var t := create_tween()
	t.tween_property(camera, "position", destino, 0.8).set_trans(Tween.TRANS_SINE)
	await t.finished


## Treme a câmera por alguns segundos.
func _tremer(jogador: Node2D, segundos: float) -> void:
	var camera := jogador.get_node_or_null("Camera") as Camera2D
	if camera == null:
		return
	var fim := Time.get_ticks_msec() + int(segundos * 1000.0)
	while Time.get_ticks_msec() < fim:
		camera.offset = Vector2(randf_range(-8, 8), randf_range(-6, 6))
		await get_tree().process_frame
	camera.offset = Vector2.ZERO
