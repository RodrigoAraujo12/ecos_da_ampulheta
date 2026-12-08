extends StaticBody2D
## Parede de gotas de chuva paradas no ar (Futuro Parado).
## Bloqueia a passagem. Se `quebravel`, o Ren pode rachá-la com a Luz (aperte Z perto):
## "A gota racha e cai" e o caminho abre (guarda `id_flag`).

const Npc := preload("res://scripts/npc.gd")

@export var tamanho := Vector2(80, 40)
@export var quebravel := false
@export var id_flag := ""
@export var distancia := 70.0
@export var quantidade := 46

var _gotas: Array = []   # [posição, raio, fase]
var _balao: Node2D
var _tempo := 0.0
var _forma: CollisionShape2D


func _ready() -> void:
	if id_flag != "" and Jogo.flags.get(id_flag, false):
		queue_free()
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(name + str(position))
	for i in quantidade:
		var p := Vector2(rng.randf_range(-tamanho.x / 2.0, tamanho.x / 2.0),
				rng.randf_range(-tamanho.y, 0.0) - rng.randf_range(0.0, 40.0))
		_gotas.append([p, rng.randf_range(1.6, 3.4), rng.randf() * TAU])
	_forma = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(tamanho.x, maxf(16.0, tamanho.y * 0.5))
	_forma.shape = r
	_forma.position = Vector2(0, -r.size.y / 2.0)
	add_child(_forma)
	z_index = 1
	_balao = Npc.BalaoFala.new()
	_balao.position = Vector2(0, -tamanho.y - 50.0)
	_balao.visible = false
	add_child(_balao)


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	var perto := _perto(jogador.global_position)
	_balao.visible = perto and not Dialogo.ocupado() and not Jogo.em_transicao
	if _balao.visible and Input.is_action_just_pressed("interagir"):
		_tocar()


func _perto(p: Vector2) -> bool:
	var local := p - global_position
	return absf(local.x) < tamanho.x / 2.0 + distancia * 0.6 and local.y > -tamanho.y - distancia and local.y < distancia


func _tocar() -> void:
	if not quebravel:
		await Dialogo.falar([{"texto": "Gotas de chuva paradas no ar, duras como vidro. Não dá para passar."}])
		return
	set_process(false)
	_balao.visible = false
	await Dialogo.falar([{"texto": "Ren encosta a chave nas gotas. Uma luz quente corre por elas..."}])
	Som.efeito("magia")
	var t := create_tween()
	t.tween_method(func(v: float): modulate = Color(1.0 + v, 1.0 + v, 1.0 + v * 0.5, 1.0 - v * 0.2), 0.0, 1.0, 0.35)
	await t.finished
	Som.efeito("golpe")
	# as gotas caem
	var cair := create_tween().set_parallel()
	cair.tween_method(func(v: float): _queda = v, 0.0, 1.0, 0.6)
	cair.tween_property(self, "modulate:a", 0.0, 0.6)
	await cair.finished
	if id_flag != "":
		Jogo.flags[id_flag] = true
	await Dialogo.falar([{"texto": "A gota racha e cai. O caminho abriu."}])
	queue_free()


var _queda := 0.0:
	set(v):
		_queda = v
		queue_redraw()


func _draw() -> void:
	# sombra das gotas no chão
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, 0.3))
	draw_circle(Vector2(0, 0), tamanho.x * 0.55, Color(0.2, 0.3, 0.45, 0.18))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for g in _gotas:
		var p: Vector2 = g[0] + Vector2(0, _queda * (40.0 - g[0].y) * 1.0)
		var r: float = g[1]
		var brilho := 0.6 + 0.4 * sin(_tempo * 1.3 + g[2])
		# gota alongada: um traço fino com cabeça redonda
		draw_line(p + Vector2(0, -r * 3.2), p, Color(0.75, 0.88, 1.0, 0.45), r * 0.7)
		draw_circle(p, r, Color(0.78, 0.9, 1.0, 0.7))
		draw_circle(p + Vector2(-r * 0.35, -r * 0.35), r * 0.35, Color(1, 1, 1, 0.5 + 0.4 * brilho))
	if quebravel and _queda == 0.0:
		# um brilho quente avisa que esta parede racha
		var a := 0.12 + 0.08 * sin(_tempo * 2.5)
		draw_circle(Vector2(0, -tamanho.y * 0.5), tamanho.x * 0.35, Color(1.0, 0.9, 0.55, a))
