extends Node2D
## Script base de TODO cenário.
## Estrutura esperada da cena:
##   Fundo (Sprite2D, centered desligado, na posição 0,0) – a imagem do cenário
##   Colisoes (StaticBody2D) – polígonos onde o jogador NÃO pode andar
##   Mundo (Node2D, Y-Sort ligado) – Jogador, NPCs e objetos que ficam na frente/atrás
##   Frente (Node2D, z_index alto) – recortes que ficam sempre na frente (topo da torre, copas)
##   Saidas (Node2D) – Area2D com saida.gd
##   Spawns (Node2D) – Marker2D com os pontos de chegada ("inicio", "da_praca"...)

@export var nome_cenario := ""
@export var zoom_camera := 1.0

@onready var fundo: Sprite2D = $Fundo


func _ready() -> void:
	var tamanho := fundo.texture.get_size() * fundo.scale
	_criar_bordas(tamanho)

	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador:
		var spawn: Node2D = null
		if Jogo.proximo_spawn != "":
			spawn = get_node_or_null("Spawns/" + Jogo.proximo_spawn)
		if spawn == null:
			spawn = get_node_or_null("Spawns/inicio")
		if spawn:
			jogador.global_position = spawn.global_position

		var camera := jogador.get_node_or_null("Camera") as Camera2D
		if camera:
			camera.limit_left = 0
			camera.limit_top = 0
			camera.limit_right = int(tamanho.x)
			camera.limit_bottom = int(tamanho.y)
			camera.zoom = Vector2.ONE * zoom_camera
			camera.call_deferred("reset_smoothing")

	Jogo.proximo_spawn = ""
	Jogo.mostrar_cena()


## Paredes invisíveis em volta da imagem, para o jogador não sair dela.
func _criar_bordas(tamanho: Vector2) -> void:
	var corpo := StaticBody2D.new()
	corpo.name = "Bordas"
	add_child(corpo)
	var e := 64.0
	var retangulos := [
		Rect2(-e, -e, tamanho.x + e * 2, e),       # cima
		Rect2(-e, tamanho.y, tamanho.x + e * 2, e), # baixo
		Rect2(-e, 0, e, tamanho.y),                 # esquerda
		Rect2(tamanho.x, 0, e, tamanho.y),          # direita
	]
	for r: Rect2 in retangulos:
		var forma := CollisionShape2D.new()
		var ret := RectangleShape2D.new()
		ret.size = r.size
		forma.shape = ret
		forma.position = r.get_center()
		corpo.add_child(forma)
