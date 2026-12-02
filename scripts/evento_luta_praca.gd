extends Node2D
## Prólogo, na Praça Maré Alta: Lara cercada pelos Encapuzados.
## Quando o Ren chega perto, começa a cena: conversa, batalha, um Encapuzado
## foge para a torre do relógio com o fragmento e a Lara entra na equipe.
## Os textos estão aqui embaixo: edite à vontade.

@export var raio := 380.0
@export var lara: NodePath
@export var encapuzados: Array[NodePath] = []   ## o ÚLTIMO da lista é o que foge
@export var porta_torre := Vector2(1473, 769)

const ANTES := """
Lara: Fiquem longe! Esse cristal não é de vocês!
Encapuzado: Entregue o fragmento, menina. A Ordem do Ponteiro não pede duas vezes.
Ren: Ei! Três contra uma? Isso não é muito justo.
Lara: ...!
Encapuzado: Mais um curioso. Acabem com os dois.
"""

const FUGA := """
Encapuzado: Já tenho o que vim buscar. O guardião vai cuidar de vocês!
Lara: Não! O fragmento!
"""

const DEPOIS := """
* O Encapuzado some pela porta da torre do relógio.
Lara: Você... não. Não pode ser.
Ren: A gente se conhece?
Lara: ...Esquece. Eu sou Lara. Lara Voss. Aquele sujeito levou uma coisa minha, e eu preciso dela de volta.
Ren: Ren Altair. Ele entrou na torre do relógio. Eu conserto aquele relógio desde criança: conheço cada engrenagem lá dentro.
Lara: Então você vai na frente.
* Lara Voss entrou para a equipe!
"""

var _rodando := false


func _ready() -> void:
	if Jogo.flags.get("prologo_luta_praca", false):
		for caminho in encapuzados:
			var e := get_node_or_null(caminho)
			if e:
				e.queue_free()
		queue_free()


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	var no_lara := get_node_or_null(lara) as Node2D
	if jogador == null or no_lara == null:
		return
	if jogador.global_position.distance_to(no_lara.global_position) < raio:
		_rodar(jogador, no_lara)


func _rodar(jogador: Node2D, no_lara: Node2D) -> void:
	_rodando = true
	var inimigos: Array = []
	for caminho in encapuzados:
		var e := get_node_or_null(caminho)
		if e:
			inimigos.append(e)
			e.olhar_para(jogador.global_position)

	await Dialogo.falar(Roteiro.ler(ANTES))
	var lista := []
	for e in inimigos:
		lista.append("encapuzado")
	var resultado := await Jogo.batalha(lista, {"convidados": ["lara"], "sem_fuga": true, "historia": true})
	if resultado != "vitoria":
		return  # derrota: o cenário recomeça e a cena acontece de novo

	# todos caem, menos o último, que pega o fragmento e foge
	var fugitivo: Node2D = inimigos.pop_back() if not inimigos.is_empty() else null
	for e in inimigos:
		e.derrotado()
	await get_tree().create_timer(0.6).timeout
	if fugitivo:
		await Dialogo.falar(Roteiro.ler(FUGA))
		await fugitivo.correr_para(porta_torre)
		fugitivo.derrotado()

	await Dialogo.falar(Roteiro.ler(DEPOIS))
	Jogo.flags["prologo_luta_praca"] = true
	Jogo.flags["lara_na_equipe"] = true
	var cena := get_tree().current_scene
	if cena.has_method("adicionar_equipe"):
		cena.adicionar_equipe(no_lara.global_position)
	no_lara.queue_free()
	Jogo.mostrar_aviso("Siga o Encapuzado até a torre do relógio.")
	queue_free()
