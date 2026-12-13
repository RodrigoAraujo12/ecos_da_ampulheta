extends Node2D
## Ato I, Parte 2, cena 4: Maré-Alta congelada (o Futuro Parado, ano 13.000).
## Chegada pela Fenda (ato1_futuro): o Tobias vira estátua e sai da equipe;
## Ren e Iara seguem sozinhos até o Domo, ao norte.
## Também desenha a chuva parada no ar e cuida do relógio da torre (11h59).

const TEX_TOBIAS := preload("res://assets/personagens/tobias_andar.png")
const POS_CHEGADA := Vector2(480, 300)
const POS_TOBIAS := Vector2(530, 330)
const POS_RELOGIO := Vector2(475, 258)

const CHEGADA := """
* Silêncio. Nenhuma gaivota. Nenhuma onda.
Iara: Ren... olha a chuva.
* As gotas estão paradas no ar, como vidro.
Ren: É a praça. A minha praça. Mas...
Tobias: Estou... pesado. Não consigo...
* A armadura do Tobias fica cinza, da cabeça aos pés. Ele para no meio do passo.
Ren: Tobias!
Iara: Ele é preso ao tempo pelo ritual da Ordem. Aqui o tempo não anda. Então ele também não.
Ren: A gente não vai deixar ele aqui.
Iara: Não vamos. Mas primeiro a gente precisa entender onde está.
* Ao norte, uma cúpula de vidro pisca uma luz azul.
"""
const TOBIAS_ESTATUA := """
* O Tobias está parado no meio do passo, cinza e frio como pedra.
Ren: Aguenta aí. A gente volta pra te buscar.
"""
const RELOGIO := """
* O relógio da torre parou em 11h59.
* Um minuto antes do meio-dia. Há mil anos.
"""

var _rodando := false


func _ready() -> void:
	Som.parar_musica(1.0)
	var mundo := get_tree().current_scene.get_node("Mundo")
	var frente := get_tree().current_scene.get_node_or_null("Frente")
	if frente:
		var chuva := ChuvaParada.new()
		chuva.area = Vector2(920, 518)
		frente.add_child(chuva)
	# o Eco Cinzento: sombra cinza do Ren
	var eco := mundo.get_node_or_null("Eco")
	if eco and eco.get_node_or_null("Sprite"):
		eco.get_node("Sprite").material = preload("res://scripts/npc.gd").material_estatua()
	# o Tobias fica como estátua na praça até o Kiro carregá-lo (fim do Domo)
	if not Jogo.flags.get("ato1_gravacao", false):
		_criar_estatua_tobias.call_deferred(mundo)
	if not Jogo.flags.get("ato1_futuro", false):
		_chegada.call_deferred()


func _criar_estatua_tobias(mundo: Node) -> void:
	var npc := preload("res://cenas/personagens/pescador.tscn").instantiate()
	var spr := npc.get_node("Sprite") as Sprite2D
	spr.texture = TEX_TOBIAS
	spr.offset = Vector2(0, -62)
	npc.set("nome", "Tobias")
	npc.set("estatua", true)
	npc.set("roteiro", TOBIAS_ESTATUA)
	npc.name = "TobiasEstatua"
	npc.position = POS_TOBIAS
	mundo.add_child(npc)
	var s := npc.get_node_or_null("Sprite") as Sprite2D
	if s:
		s.frame = 1 * s.hframes + 4   # de lado, olhando para a torre


func _chegada() -> void:
	_rodando = true
	await get_tree().process_frame
	while Jogo.em_transicao:
		await get_tree().process_frame
	Jogo.em_transicao = true
	var estatua := get_tree().current_scene.get_node_or_null("Mundo/TobiasEstatua") as Node2D
	var mat_pedra: Material = null
	var spr_estatua: Sprite2D = null
	if estatua:
		spr_estatua = estatua.get_node_or_null("Sprite") as Sprite2D
		if spr_estatua:
			mat_pedra = spr_estatua.material
			spr_estatua.material = null   # começa com a cor normal
	await get_tree().create_timer(0.6).timeout
	await Jogo.piscar(Color("8a3cff"), 0.4)
	var falas := Roteiro.ler(CHEGADA)
	await Dialogo.falar(falas.slice(0, 5))
	if Cinema.existe("tobias_estatua"):
		# cutscene em CG: o Tobias vira pedra
		await Cinema.tocar("tobias_estatua")
		if spr_estatua:
			spr_estatua.material = mat_pedra
	elif spr_estatua:
		Som.efeito("magia", -4.0)
		# vira pedra: pisca e o cinza sobe
		for i in 3:
			spr_estatua.material = mat_pedra
			await get_tree().create_timer(0.18).timeout
			spr_estatua.material = null
			await get_tree().create_timer(0.18).timeout
		spr_estatua.material = mat_pedra
	await Dialogo.falar(falas.slice(5))
	# o Tobias sai da equipe enquanto estiver congelado
	var fora: Array = Jogo.flags.get("fora_da_equipe", [])
	if not fora.has("tobias"):
		fora.append("tobias")
	Jogo.flags["fora_da_equipe"] = fora
	for s in get_tree().get_nodes_in_group("equipe"):
		if "tobias" in s.scene_file_path:
			s.queue_free()
	Jogo.flags["ato1_futuro"] = true
	Jogo.flags.erase("ato1_fenda_instavel")
	Jogo.em_transicao = false
	await Jogo.mostrar_titulo("O Futuro Parado\nMaré-Alta, ano 13.000", 3.0)
	Jogo.mostrar_aviso("Sigam até a cúpula de vidro, ao norte, pela escadaria.")
	_rodando = false


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	if jogador.global_position.distance_to(POS_RELOGIO) < 46.0 and Input.is_action_just_pressed("interagir"):
		_rodando = true
		await Dialogo.falar(Roteiro.ler(RELOGIO))
		_rodando = false


## Gotas de chuva paradas no ar por toda a tela (camada da frente).
class ChuvaParada extends Node2D:
	var area := Vector2(920, 518)
	var _gotas: Array = []
	var _tempo := 0.0

	func _ready() -> void:
		var rng := RandomNumberGenerator.new()
		rng.seed = 13000
		for i in 420:
			_gotas.append([Vector2(rng.randf() * area.x, rng.randf() * area.y), rng.randf_range(0.8, 1.9), rng.randf() * TAU])

	func _process(delta: float) -> void:
		_tempo += delta
		queue_redraw()

	func _draw() -> void:
		for g in _gotas:
			var p: Vector2 = g[0]
			var r: float = g[1]
			var a := 0.35 + 0.25 * sin(_tempo * 0.9 + g[2])
			draw_line(p + Vector2(0, -r * 4.0), p, Color(0.8, 0.9, 1.0, a * 0.6), r * 0.6)
			draw_circle(p, r * 0.8, Color(0.88, 0.95, 1.0, a))
