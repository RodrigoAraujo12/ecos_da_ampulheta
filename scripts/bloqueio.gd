extends StaticBody2D
## Obstáculo que some com a história (deslizamento, barricada, guarda...).
## Enquanto a flag `flag_liberado` não for verdadeira em Jogo.flags, ele bloqueia o caminho.
## Para liberar durante o jogo:  Jogo.flags["estrada_moinhos_livre"] = true
## O desenho de pedras é provisório; depois pode virar um Sprite2D com arte de verdade.

@export var tamanho := Vector2(80, 200)
@export var flag_liberado := ""


func _ready() -> void:
	if flag_liberado != "" and Jogo.flags.get(flag_liberado, false):
		queue_free()
		return
	var forma := CollisionShape2D.new()
	var ret := RectangleShape2D.new()
	ret.size = tamanho
	forma.shape = ret
	add_child(forma)
	queue_redraw()


func _draw() -> void:
	# monte de pedras provisório, preenchendo a área do bloqueio
	var cores := [Color("6b6470"), Color("57505c"), Color("7d7682")]
	var passos := int(tamanho.y / 30.0)
	for i in passos:
		var y := -tamanho.y / 2.0 + 15.0 + i * 30.0
		var x := sin(i * 1.7) * tamanho.x * 0.25
		var r := 22.0 + fmod(i * 7.0, 12.0)
		draw_circle(Vector2(x, y + 6), r, Color(0, 0, 0, 0.3))
		draw_circle(Vector2(x, y), r, cores[i % cores.size()])
		draw_circle(Vector2(x - r * 0.3, y - r * 0.3), r * 0.35, Color(1, 1, 1, 0.12))
