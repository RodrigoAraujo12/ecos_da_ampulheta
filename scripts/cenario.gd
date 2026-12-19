extends Node2D
## Script base de TODO cenário.
## Estrutura esperada da cena:
##   Fundo (Sprite2D, centered desligado, na posição 0,0) – a imagem do cenário
##   Colisoes (StaticBody2D) – polígonos onde o jogador NÃO pode andar
##   Mundo (Node2D, Y-Sort ligado) – Jogador, NPCs e objetos que ficam na frente/atrás
##   Frente (Node2D, z_index alto) – recortes que ficam sempre na frente (topo da torre, copas)
##   Saidas (Node2D) – Area2D com saida.gd
##   Spawns (Node2D) – Marker2D com os pontos de chegada ("inicio", "da_praca"...)
##
## Membros da equipe (ex.: Iara, quando Jogo.flags["lara_na_equipe"]) são criados
## automaticamente dentro de Mundo e seguem o jogador.

## Quem pode entrar na equipe: flag que libera -> cena do seguidor.
const EQUIPE := [
	["lara_na_equipe", "res://cenas/personagens/lara_seguidora.tscn"],
	["tobias_na_equipe", "res://cenas/personagens/tobias_seguidor.tscn"],
	["kiro_na_equipe", "res://cenas/personagens/kiro_seguidor.tscn"],
]


## true se quem entra com esta flag está no grupo ativo agora (até 3, ver Jogo.equipe_ativa).
## Quem está na reserva não segue o Ren pelo mapa.
static func _membro_ativo(flag: String) -> bool:
	return Jogo.equipe_ativa().has(flag.trim_suffix("_na_equipe"))

@export var nome_cenario := ""
@export var zoom_camera := 1.0
## Música deste cenário (nome da tabela do som.gd). Vazio = usa a tabela MUSICA_DO_CENARIO.
@export var musica := ""
## Tamanho dos personagens neste cenário (1 = normal). Use menos de 1 em salas cuja arte
## foi desenhada "maior" (Catedral, Sala do trono...), para o Ren não ficar gigante perto
## dos bancos e das portas. Vale para o Ren, a equipe, NPCs e inimigos dentro de Mundo.
@export_range(0.3, 1.5, 0.01) var escala_personagens := 1.0
## Escurecido suave nas bordas da tela (0 = sem). Dá profundidade e foca o centro.
@export_range(0.0, 1.0, 0.05) var vinheta := 0.35
## Arena das batalhas deste cenário: campo, floresta, vila, interior, lava ou futuro.
## Vazio = escolhe pelo nome do cenário (ArenaBatalha.TEMA_DA_CENA).
@export var arena := ""

const SHADER_VINHETA := """
shader_type canvas_item;
uniform float forca = 0.35;
void fragment() {
	vec2 d = (UV - 0.5) * vec2(1.0, 0.82);
	float v = smoothstep(0.32, 0.78, length(d) * 1.25);
	COLOR = vec4(0.02, 0.01, 0.04, v * forca);
}
"""

## Scripts de quem é personagem (os outros filhos de Mundo, como baús e pêndulos, não mudam).
const SCRIPTS_PERSONAGEM := ["jogador.gd", "encapuzado.gd", "npc.gd", "seguidor.gd",
		"lara_praca.gd", "caranguejo_relogio.gd", "gaivota_ladra.gd"]

@onready var fundo: Sprite2D = $Fundo


func _ready() -> void:
	var tamanho := fundo.texture.get_size() * fundo.scale
	_criar_bordas(tamanho)
	_criar_vinheta()
	if not is_equal_approx(escala_personagens, 1.0):
		for filho in $Mundo.get_children():
			_ajustar_tamanho(filho)
		$Mundo.child_entered_tree.connect(_ajustar_tamanho)

	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador:
		var spawn: Node2D = null
		if Jogo.proximo_spawn != "":
			spawn = get_node_or_null("Spawns/" + Jogo.proximo_spawn)
		if spawn == null:
			spawn = get_node_or_null("Spawns/inicio")
		if Jogo.posicao_ao_carregar != Vector2.INF:
			jogador.global_position = Jogo.posicao_ao_carregar  # veio de um save
			Jogo.posicao_ao_carregar = Vector2.INF
		elif spawn:
			jogador.global_position = spawn.global_position
		if jogador.has_method("reiniciar_rastro"):
			jogador.reiniciar_rastro()

		var camera := jogador.get_node_or_null("Camera") as Camera2D
		if camera:
			camera.limit_left = 0
			camera.limit_top = 0
			camera.limit_right = int(tamanho.x)
			camera.limit_bottom = int(tamanho.y)
			camera.zoom = Vector2.ONE * zoom_camera
			camera.call_deferred("reset_smoothing")

		_criar_equipe(jogador.global_position)

	Jogo.proximo_spawn = ""
	Som.musica_do_cenario(scene_file_path, musica)
	Som.ambiente_do_cenario(scene_file_path)
	Jogo.mostrar_cena()


## Cria os seguidores de quem já está na equipe.
func _criar_equipe(posicao: Vector2) -> void:
	var fila := 1
	for membro in EQUIPE:
		if _membro_ativo(membro[0]):
			_novo_seguidor(membro[1], posicao, fila)
			fila += 1


## Depois de trocar o grupo (menu > Grupo): tira quem foi para a reserva e cria quem entrou.
func refazer_equipe() -> void:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador == null:
		return
	for s in get_tree().get_nodes_in_group("equipe"):
		s.remove_from_group("equipe")
		s.queue_free()
	_criar_equipe(jogador.global_position)
	if jogador.has_method("reiniciar_rastro"):
		jogador.reiniciar_rastro()


## Chamado quando alguém entra para a equipe no meio do cenário.
func adicionar_equipe(posicao: Vector2) -> void:
	var fila := 1 + get_tree().get_nodes_in_group("equipe").size()
	for membro in EQUIPE:
		var ja_existe := false
		for s in get_tree().get_nodes_in_group("equipe"):
			if s.scene_file_path == membro[1]:
				ja_existe = true
		if _membro_ativo(membro[0]) and not ja_existe:
			_novo_seguidor(membro[1], posicao, fila)
			fila += 1


func _novo_seguidor(caminho: String, posicao: Vector2, fila: int) -> void:
	var s: Node2D = load(caminho).instantiate()
	s.posicao_na_fila = fila
	$Mundo.add_child(s)
	s.global_position = posicao


## Deixa um personagem do tamanho deste cenário (só uma vez por personagem).
func _ajustar_tamanho(no: Node) -> void:
	if not (no is Node2D) or no.has_meta("escala_cenario"):
		return
	var roteiro := no.get_script() as Script
	if roteiro == null or not SCRIPTS_PERSONAGEM.has(roteiro.resource_path.get_file()):
		return
	no.set_meta("escala_cenario", escala_personagens)
	(no as Node2D).scale *= escala_personagens
	if "distancia" in no:
		no.distancia *= escala_personagens  # seguidores andam mais juntinhos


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


## Vinheta: camada fixa na tela, abaixo da batalha (40) e do diálogo (80).
func _criar_vinheta() -> void:
	if vinheta <= 0.0:
		return
	var camada := CanvasLayer.new()
	camada.layer = 5
	camada.name = "Vinheta"
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = SHADER_VINHETA
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("forca", vinheta)
	r.material = m
	camada.add_child(r)
	add_child(camada)
