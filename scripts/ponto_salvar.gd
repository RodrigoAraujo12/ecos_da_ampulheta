extends Node2D
## Ponto de descanso e salvamento (cama, fogueira...).
## Quando o jogador chega perto, aparece o balãozinho "..."; apertando Z
## mostra a `mensagem`, recupera PV e PM de todo o grupo e salva o jogo.

const Npc := preload("res://scripts/npc.gd")

@export var distancia := 110.0
@export_multiline var mensagem := "* Ren descansa um pouco. PV e PM recuperados."
## Fogueira: descansar aqui faz cair a noite (o relógio do dia vai para esta hora).
## -1 = não mexe no relógio.
@export var passa_para_hora := -1.0

var _balao: Node2D


func _ready() -> void:
	_balao = Npc.BalaoFala.new()
	_balao.visible = false
	add_child(_balao)


func _process(_delta: float) -> void:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	var perto := jogador.global_position.distance_to(global_position) < distancia
	var livre := not Dialogo.ocupado() and not Jogo.em_transicao
	_balao.visible = perto and livre
	if _balao.visible:
		_balao.position.y = -40.0 + sin(Time.get_ticks_msec() / 200.0) * 3.0
	if perto and livre and Input.is_action_just_pressed("interagir"):
		_descansar()


func _descansar() -> void:
	Som.efeito("salvar")
	await Dialogo.falar(Roteiro.ler(mensagem))
	if passa_para_hora >= 0.0:
		await Jogo.escurecer()
		Jogo.hora = passa_para_hora
		await get_tree().create_timer(0.4).timeout
		await Jogo.clarear()
		Jogo.mostrar_aviso("A noite caiu." if Jogo.periodo_do_dia() == "noite" else "O tempo passou.")
	for id in Jogo.grupo:
		Jogo.grupo[id]["pv"] = -1
		Jogo.grupo[id]["pm"] = -1
	Jogo.mostrar_aviso("Jogo salvo." if Jogo.salvar() else "Não foi possível salvar o jogo.")
