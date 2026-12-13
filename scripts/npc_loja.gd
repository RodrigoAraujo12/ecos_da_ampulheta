extends "res://scripts/npc.gd"
## Vendedor ou ferreiro: depois da fala (roteiro do Inspetor), abre a loja `loja`
## (id de DadosBatalha.LOJAS). Pedido do usuário (13/12): lojas e ferreiros para gastar o ouro.

@export var loja := "mercado_praca"
## Só aparece depois desta flag (ex.: a Praça só abre o comércio depois da luta da Iara).
@export var aparece_com_flag := ""


func _ready() -> void:
	if aparece_com_flag != "" and not Jogo.flags.get(aparece_com_flag, false):
		queue_free()
		return
	super._ready()


func ao_terminar_conversa() -> void:
	await Jogo.abrir_loja(loja)
