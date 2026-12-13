extends Node2D
## Luta de história que acontece UMA vez: quando o jogador chega a `raio` deste nó,
## mostra `roteiro_antes`, luta contra `inimigos`, e se vencer some com os `sprites`
## do mapa, mostra `roteiro_depois` e marca `id_flag`.
## Ex.: os dois Encapuzados que guardam a porta da Catedral.

@export var id_flag := ""
@export var raio := 150.0
@export var requer_flag := ""
@export var inimigos: Array[String] = ["encapuzado"]
@export var sprites: Array[NodePath] = []
@export var sem_fuga := true
@export_multiline var roteiro_antes := ""
@export_multiline var roteiro_depois := ""
@export var aviso_final := ""

var _rodando := false


func _ready() -> void:
	if id_flag != "" and Jogo.flags.get(id_flag, false):
		for caminho in sprites:
			var s := get_node_or_null(caminho)
			if s:
				s.queue_free()
		queue_free()


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	if requer_flag != "" and not Jogo.flags.get(requer_flag, false):
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null or jogador.global_position.distance_to(global_position) > raio:
		return
	_rodar(jogador)


func _rodar(jogador: Node2D) -> void:
	_rodando = true
	for caminho in sprites:
		var s := get_node_or_null(caminho)
		if s and s.has_method("olhar_para"):
			s.olhar_para(jogador.global_position)
		if s is Node2D:
			Pvfx.emocao(s, "alert-exclaim")
	Pvfx.emocao(jogador, "alert-exclaim")
	await get_tree().create_timer(0.8).timeout
	if roteiro_antes != "":
		await Dialogo.falar(Roteiro.ler(roteiro_antes))
	var resultado := await Jogo.batalha(inimigos, {"sem_fuga": sem_fuga, "historia": true})
	if resultado != "vitoria":
		_rodando = false
		return
	for caminho in sprites:
		var s := get_node_or_null(caminho)
		if s and s.has_method("derrotado"):
			s.derrotado()
		elif s:
			s.queue_free()
	await get_tree().create_timer(0.5).timeout
	if roteiro_depois != "":
		await Dialogo.falar(Roteiro.ler(roteiro_depois))
	if id_flag != "":
		Jogo.flags[id_flag] = true
	if aviso_final != "":
		Jogo.mostrar_aviso(aviso_final)
	queue_free()
