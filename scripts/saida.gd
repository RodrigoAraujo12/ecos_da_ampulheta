extends Area2D
## Saída de um cenário. Quando o jogador encosta, troca de tela.
## Preencha no Inspetor:
##   cena_destino  – o arquivo .tscn do próximo cenário (vazio = saída ainda sem destino)
##   spawn_destino – o nome do Marker2D (em Spawns) onde o jogador aparece lá

@export_file("*.tscn") var cena_destino := ""
@export var spawn_destino := ""


func _ready() -> void:
	body_entered.connect(_ao_entrar)


func _ao_entrar(corpo: Node2D) -> void:
	if not corpo.is_in_group("jogador"):
		return
	if cena_destino == "":
		Jogo.mostrar_aviso("Ainda não há nada aqui.")
		return
	Jogo.trocar_cenario(cena_destino, spawn_destino)
