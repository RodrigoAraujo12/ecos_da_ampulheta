extends Area2D
## Saída de um cenário. Quando o jogador encosta, troca de tela.
## Preencha no Inspetor:
##   cena_destino  – o arquivo .tscn do próximo cenário (vazio = saída ainda sem destino)
##   spawn_destino – o nome do Marker2D (em Spawns) onde o jogador aparece lá
##   requer_flag   – (opcional) a saída só funciona se esta flag da história for true
##   aviso_bloqueado – texto mostrado enquanto a saída estiver bloqueada

@export_file("*.tscn") var cena_destino := ""
@export var spawn_destino := ""
@export var requer_flag := ""
@export var aviso_bloqueado := "Ainda não dá para passar por aqui."


func _ready() -> void:
	body_entered.connect(_ao_entrar)


func _ao_entrar(corpo: Node2D) -> void:
	if not corpo.is_in_group("jogador"):
		return
	if requer_flag != "" and not Jogo.flags.get(requer_flag, false):
		Jogo.mostrar_aviso(aviso_bloqueado)
		if name.to_lower().begins_with("port"):
			Som.efeito("rangido")
		return
	if cena_destino == "":
		Jogo.mostrar_aviso("Ainda não há nada aqui.")
		return
	if name.to_lower().begins_with("port"):
		Som.efeito("porta_abre")
	Jogo.trocar_cenario(cena_destino, spawn_destino)
