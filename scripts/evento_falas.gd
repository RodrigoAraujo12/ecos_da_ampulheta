extends Node2D
## Cena curta de diálogo que acontece UMA vez (cutscene simples).
## Coloque no cenário e preencha no Inspetor:
##   id_flag   – nome da flag que marca que a cena já aconteceu (ex.: "prologo_inicio")
##   raio      – 0 = começa assim que o cenário abre; > 0 = quando o jogador chega
##               a essa distância do nó
##   requer_flag – só acontece se esta flag estiver true (vazio = sem requisito)
##   roteiro   – uma fala por linha:
##                 Ren: texto da fala        (nome: texto; Ren e Iara mostram retrato)
##                 * texto de narração       (linha começando com *)
##   aviso_final – texto curto que aparece no rodapé no fim (ex.: o próximo objetivo)

@export var id_flag := ""
@export var raio := 0.0
@export var requer_flag := ""
@export_multiline var roteiro := ""
@export var aviso_final := ""

var _rodando := false


func _ready() -> void:
	if id_flag != "" and Jogo.flags.get(id_flag, false):
		queue_free()


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	if requer_flag != "" and not Jogo.flags.get(requer_flag, false):
		return
	if raio > 0.0:
		var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
		if jogador == null or jogador.global_position.distance_to(global_position) > raio:
			return
	_rodar()


func _rodar() -> void:
	_rodando = true
	await Dialogo.falar(Roteiro.ler(roteiro))
	if id_flag != "":
		Jogo.flags[id_flag] = true
	if aviso_final != "":
		Jogo.mostrar_aviso(aviso_final)
	queue_free()
