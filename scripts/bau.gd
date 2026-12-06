extends Node2D
## Baú: aperte Z perto dele para pegar os itens. Abre uma vez só (guarda `id_flag`).
## itens: ex.: {"tonico": 2}

const Npc := preload("res://scripts/npc.gd")

@export var id_flag := ""
@export var itens := {"tonico": 1}
@export var distancia := 80.0

var _balao: Node2D


func _ready() -> void:
	_balao = Npc.BalaoFala.new()
	_balao.position = Vector2(0, -50)
	_balao.visible = false
	add_child(_balao)
	queue_redraw()


func _aberto() -> bool:
	return id_flag != "" and Jogo.flags.get(id_flag, false)


func _process(_delta: float) -> void:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null or _aberto():
		_balao.visible = false
		return
	var perto := jogador.global_position.distance_to(global_position) < distancia
	_balao.visible = perto and not Dialogo.ocupado() and not Jogo.em_transicao
	if _balao.visible and Input.is_action_just_pressed("interagir"):
		_abrir()


func _abrir() -> void:
	Som.efeito("bau")
	Jogo.flags[id_flag] = true
	var nomes := []
	for id in itens:
		Jogo.itens[id] = int(Jogo.itens.get(id, 0)) + int(itens[id])
		nomes.append("%d %s" % [itens[id], DadosBatalha.ITENS[id]["nome"] + ("s" if int(itens[id]) > 1 else "")])
	queue_redraw()
	await Dialogo.falar([{"texto": "Ren abriu o baú: " + ", ".join(nomes) + "!"}])


func _draw() -> void:
	# baú desenhado por código (madeira e ferro)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.4))
	draw_circle(Vector2(0, 4), 26.0, Color(0, 0, 0, 0.35))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_rect(Rect2(-22, -26, 44, 26), Color("6b3e1f"))
	draw_rect(Rect2(-22, -26, 44, 26), Color("2a1a10"), false, 2.0)
	if _aberto():
		draw_rect(Rect2(-22, -40, 44, 10), Color("4a2a14"))
	else:
		draw_rect(Rect2(-22, -36, 44, 12), Color("8a5228"))
		draw_rect(Rect2(-22, -36, 44, 12), Color("2a1a10"), false, 2.0)
	draw_rect(Rect2(-3, -30, 6, 8), Color("e0c060"))
