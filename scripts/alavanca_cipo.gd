extends Node2D
## Alavanca de cipó da Floresta dos Ninhos. Z perto dela: puxa e guarda `id_flag`
## (os portões de cipó com a mesma flag se abrem). `desenhar` = desenha a alavanca por código
## (quando o cenário não tem uma pintada). `emperrada` = só mostra a `mensagem`.

const Npc := preload("res://scripts/npc.gd")

@export var id_flag := ""
@export var desenhar := false
@export var emperrada := false
@export var distancia := 60.0
@export_multiline var mensagem := "* Ren puxa a alavanca. Lá em cima, alguma coisa range e cai."

var _balao: Node2D
var _angulo := -0.6


func _ready() -> void:
	_balao = Npc.BalaoFala.new()
	_balao.visible = false
	_balao.position = Vector2(0, -52)
	add_child(_balao)
	if id_flag != "" and Jogo.flags.get(id_flag, false):
		_angulo = 0.6


func _process(_delta: float) -> void:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	var puxada: bool = id_flag != "" and Jogo.flags.get(id_flag, false)
	var perto := jogador.global_position.distance_to(global_position) < distancia
	_balao.visible = perto and not puxada and not Dialogo.ocupado() and not Jogo.em_transicao
	if _balao.visible and Input.is_action_just_pressed("interagir"):
		_puxar()


func _puxar() -> void:
	if emperrada:
		await Dialogo.falar(Roteiro.ler(mensagem))
		return
	set_process(false)
	_balao.visible = false
	Som.efeito("golpe", -6.0)
	var t := create_tween()
	t.tween_method(func(v: float): _angulo = v; queue_redraw(), -0.6, 0.6, 0.25)
	await t.finished
	if id_flag != "":
		Jogo.flags[id_flag] = true
	await Dialogo.falar(Roteiro.ler(mensagem))
	set_process(true)


func _draw() -> void:
	if not desenhar:
		return
	draw_rect(Rect2(-12, -8, 24, 10), Color("6b4a2b"))
	draw_rect(Rect2(-12, -8, 24, 3), Color("8a6440"))
	var ponta := Vector2(sin(_angulo), -cos(_angulo)) * 26.0 + Vector2(0, -6)
	draw_line(Vector2(0, -6), ponta, Color("4a3520"), 4.0)
	draw_circle(ponta, 4.0, Color("c0392b"))
