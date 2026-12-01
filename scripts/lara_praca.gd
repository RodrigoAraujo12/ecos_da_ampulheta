extends "res://scripts/npc.gd"
## Lara Voss parada na Praça Maré Alta. Depois da conversa, entra para a equipe
## e passa a seguir o Ren.
## O texto é provisório: edite à vontade.


func _ready() -> void:
	falas = [
		{"quem": "Lara", "texto": "Ei, você aí! Você é o Ren, não é? O garoto da chave gigante nas costas."},
		{"quem": "Ren", "texto": "Sou eu. E você é...?"},
		{"quem": "Lara", "texto": "Lara Voss. Caçadora de sucata, mecânica nas horas vagas... e a melhor com um arpão em toda Maré Alta."},
		{"quem": "Lara", "texto": "Desde que o relógio da torre parou, coisas estranhas andam acontecendo por aqui. Ontem à noite vi faíscas azuis saindo lá do alto."},
		{"quem": "Ren", "texto": "Faíscas azuis? Era exatamente isso que eu ia investigar."},
		{"quem": "Lara", "texto": "Então está decidido: eu vou com você. Alguém precisa garantir que você não caia daquele andaime."},
		{"texto": "Lara Voss entrou para a equipe!"},
	]
	super._ready()


func ao_terminar_conversa() -> void:
	Jogo.flags["lara_na_equipe"] = true
	var cena := get_tree().current_scene
	if cena.has_method("adicionar_equipe"):
		cena.adicionar_equipe(global_position)
	queue_free()
