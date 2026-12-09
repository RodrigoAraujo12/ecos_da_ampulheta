extends Node2D
## Baú: aperte Z perto dele para pegar os itens. Abre uma vez só (guarda `id_flag`).
## itens: ex.: {"tonico": 2}

const Npc := preload("res://scripts/npc.gd")
## 2 quadros: fechado e aberto. O ponto do nó é o meio da base do baú.
const FOLHA := preload("res://assets/objetos/bau.png")

@export var id_flag := ""
@export var itens := {"tonico": 1}
@export var distancia := 80.0

var _balao: Node2D
var _sprite: Sprite2D


## Tamanho do baú em relação aos personagens do cenário (escala_personagens).
const TAMANHO := 0.75


func _ready() -> void:
	var cena := get_tree().current_scene
	var esc := 1.0
	if cena and "escala_personagens" in cena:
		esc = float(cena.escala_personagens)
	scale = Vector2.ONE * esc * TAMANHO
	_sprite = Sprite2D.new()
	_sprite.texture = FOLHA
	_sprite.hframes = 2
	_sprite.offset = Vector2(0, -FOLHA.get_height() / 2.0 + 2.0)
	_sprite.frame = 1 if _aberto() else 0
	add_child(_sprite)
	_balao = Npc.BalaoFala.new()
	_balao.position = Vector2(0, -FOLHA.get_height() - 8.0)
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
		nomes.append("%d %s" % [itens[id], DadosBatalha.nome_item(id) + ("s" if int(itens[id]) > 1 and DadosBatalha.ITENS.has(id) else "")])
	_sprite.frame = 1
	queue_redraw()
	await Dialogo.falar([{"texto": "Ren abriu o baú: " + ", ".join(nomes) + "!"}])


func _draw() -> void:
	# sombra no chão
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.35))
	draw_circle(Vector2(0, 2), 32.0, Color(0, 0, 0, 0.3))
