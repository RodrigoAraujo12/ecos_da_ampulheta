extends Node2D
## Alavanca de cipó da Floresta dos Ninhos. Z perto dela: puxa e guarda `id_flag`
## (os portões de cipó com a mesma flag se abrem). A haste é uma figura recortada do
## próprio cenário (`haste`, girando em `pivo_haste`); ao puxar, ela tomba para o outro lado.
## `base` = caixa da alavanca, para quando o cenário não tem uma pintada.
## `emperrada` = só balança e mostra a `mensagem`.

const Npc := preload("res://scripts/npc.gd")

@export var id_flag := ""
@export var emperrada := false
@export var distancia := 60.0
@export_multiline var mensagem := "* Ren puxa a alavanca. Lá em cima, alguma coisa range e cai."
@export var haste: Texture2D
@export var pivo_haste := Vector2.ZERO
@export var base: Texture2D
@export var pivo_base := Vector2.ZERO
@export var escala := 0.55

var _balao: Node2D
var _haste: Sprite2D


func _ready() -> void:
	_balao = Npc.BalaoFala.new()
	_balao.visible = false
	_balao.position = Vector2(0, -52)
	add_child(_balao)
	if base:
		var b := Sprite2D.new()
		b.texture = base
		b.centered = false
		b.offset = -pivo_base
		b.scale = Vector2.ONE * escala
		add_child(b)
	if haste:
		_haste = Sprite2D.new()
		_haste.texture = haste
		_haste.centered = false
		_haste.offset = -pivo_haste
		_haste.scale = Vector2.ONE * escala
		add_child(_haste)
		if id_flag != "" and Jogo.flags.get(id_flag, false):
			_haste.scale.x = -escala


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
	set_process(false)
	_balao.visible = false
	if emperrada:
		# força, mas não vai: a haste só treme
		Som.efeito("golpe", -12.0)
		if _haste:
			var t := create_tween()
			for i in 3:
				t.tween_property(_haste, "rotation", -0.12, 0.06)
				t.tween_property(_haste, "rotation", 0.06, 0.06)
			t.tween_property(_haste, "rotation", 0.0, 0.06)
			await t.finished
		await Dialogo.falar(Roteiro.ler(mensagem))
		set_process(true)
		return
	Som.efeito("golpe", -6.0)
	if _haste:
		var t := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(_haste, "scale:x", -escala, 0.35)
		await t.finished
	if id_flag != "":
		Jogo.flags[id_flag] = true
	await Dialogo.falar(Roteiro.ler(mensagem))
	set_process(true)
