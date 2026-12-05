extends Node2D
## Ato I, Ponte de Brann: o Batedor Vaerin ferido, o Cavaleiro Oco ataca os dois lados
## e o Sir Tobias entra na luta no 3º turno do grupo. Depois ele entra para a equipe.
## Os textos estão aqui embaixo: edite à vontade.

@export var raio := 130.0
@export var vaerin: NodePath          ## Batedor ferido (sprite do mapa, sem luta ao encostar)
@export var oco: NodePath             ## Cavaleiro Oco (começa escondido)
@export var tobias: NodePath          ## Tobias (sprite do mapa, começa escondido)
@export var oco_entra_de := Vector2(820, 900)
@export var fuga_vaerin := Vector2(700, 900)

const ANTES := """
* No meio da ponte, um Batedor Vaerin ferido aponta o arco para Ren.
Vaerin: Mais um humano! Vocês nunca param de vir.
Ren: Calma! A gente não é soldado. Só estamos procurando um homem de capuz vermelho.
Vaerin: Capuz vermelho...? Os monges? Foram eles que começaram tudo isso!
* Passos de metal. Algo enorme sobe a ponte, rangendo.
"""

const OCO_CHEGA := """
Iara: Ren... aquela armadura. Não tem ninguém dentro.
* Olhos vermelhos acendem dentro do elmo vazio.
Vaerin: Um Oco! Ele ataca qualquer coisa que se mexa!
"""

const TOBIAS_CHEGA := """
* Um segundo cavaleiro salta na frente do Oco e bloqueia o golpe com uma espada enorme.
* A armadura dele é verde de musgo. Flores brancas nascem nas juntas. Os olhos, dentro do elmo, são âmbar.
Tobias: Recuem! Este é meu.
"""

const DEPOIS_1 := """
* O Cavaleiro Oco desmorona. Só sobram placas de metal vazias.
Vaerin: ...Você salvou um Vaerin, cavaleiro?
Tobias: Salvei quem estava em perigo. Vá. Diga à sua rainha que os Ocos não lutam por nenhum rei.
* O Batedor hesita e foge para a margem oeste.
"""

const DEPOIS_2 := """
Ren: Obrigado. Eu sou Ren. Essa é a Iara.
Tobias: Sir Tobias Brann. Pelo menos é o que diz o meu escudo.
Iara: Você... também não tem ninguém aí dentro, não é?
Tobias: Tenho a mim mesmo. É só o que me sobrou. Não lembro do meu rosto, nem de como fiquei assim.
Tobias: Só lembro de uma sala escura na Catedral, de um pêndulo... e da voz do Abade Morrow rezando.
Ren: O homem que a gente persegue é da Ordem do Ponteiro. Ele foi para a Catedral.
Tobias: Então nossos caminhos são o mesmo. Se o Abade fez isso comigo, ele vai desfazer.
* Sir Tobias Brann entrou para a equipe!
"""

var _rodando := false


func _ready() -> void:
	var feito: bool = Jogo.flags.get("ato1_ponte", false)
	for caminho in [oco, tobias]:
		var n := get_node_or_null(caminho) as Node2D
		if n:
			n.visible = false
			if feito:
				n.queue_free()
	if feito:
		var v := get_node_or_null(vaerin)
		if v:
			v.queue_free()
		queue_free()


func _process(_delta: float) -> void:
	if _rodando or Jogo.em_transicao or Dialogo.ocupado():
		return
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	if jogador and jogador.global_position.distance_to(global_position) < raio:
		_rodar(jogador)


func _rodar(jogador: Node2D) -> void:
	_rodando = true
	var v := get_node_or_null(vaerin) as Node2D
	var o := get_node_or_null(oco) as Node2D
	var t := get_node_or_null(tobias) as Node2D
	if v:
		v.olhar_para(jogador.global_position)
	await Dialogo.falar(Roteiro.ler(ANTES))
	if o:
		var destino := o.global_position
		o.global_position = oco_entra_de
		o.visible = true
		await o.correr_para(destino, 160.0)
		o.olhar_para(jogador.global_position)
	await Dialogo.falar(Roteiro.ler(OCO_CHEGA))

	var resultado := await Jogo.batalha(["oco", "vaerin"], {
		"sem_fuga": true, "historia": true,
		"reforco": {"turno": 3, "id": "tobias", "falas": TOBIAS_CHEGA},
	})
	if resultado != "vitoria":
		return  # derrota: o cenário recomeça

	if o:
		o.derrotado()
	if t:
		t.global_position = jogador.global_position + Vector2(-70, 10)
		t.visible = true
		t.olhar_para(jogador.global_position)
	await get_tree().create_timer(0.5).timeout
	await Dialogo.falar(Roteiro.ler(DEPOIS_1))
	if v:
		await v.correr_para(fuga_vaerin, 380.0)
		v.queue_free()
	await Dialogo.falar(Roteiro.ler(DEPOIS_2))

	Jogo.flags["ato1_ponte"] = true
	Jogo.flags["tobias_na_equipe"] = true
	# o Tobias entra já com a vida da luta guardada; enche para começar bem
	Jogo.dados_heroi("tobias")
	var cena := get_tree().current_scene
	if cena.has_method("adicionar_equipe") and t:
		cena.adicionar_equipe(t.global_position)
	if t:
		t.queue_free()
	Jogo.mostrar_aviso("Sigam para o norte, até a Catedral do Ponteiro.")
	queue_free()
