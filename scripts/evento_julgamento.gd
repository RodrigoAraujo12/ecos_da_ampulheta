extends Node2D
## Ato I, Parte 2, cena 1: o julgamento do Ren na sala do trono de Vellmor.
## Acontece quando `ato1_parte1_fim` é true e `ato1_julgamento` ainda não.
## O jogador responde 3 perguntas; 3 testemunhas falam; 7 jurados votam.
## Os votos ficam em flags["julgamento_votos"] (0 a 7) e só mudam a ajuda do carcereiro.
## Dorn condena de qualquer jeito e manda o Ren para a prisão.

const TEX_IARA := preload("res://assets/personagens/lara_voss_andar.png")
const TEX_TOBIAS := preload("res://assets/personagens/tobias_andar.png")
const TEX_GUARDA := preload("res://assets/personagens/guarda_vellmor_andar.png")
const TEX_DORN := "res://assets/personagens/dorn_andar.png"
const TEX_DORN_PROVISORIO := preload("res://assets/personagens/abade_andar.png")
const JURADOS := [
	"res://assets/personagens/camponesa_andar.png", "res://assets/personagens/ferreiro_andar.png",
	"res://assets/personagens/pescador_andar.png", "res://assets/personagens/capitao_andar.png",
	"res://assets/personagens/camponesa_andar.png", "res://assets/personagens/ferreiro_andar.png",
	"res://assets/personagens/soldado_ferido_andar.png",
]

const ABERTURA := """
* Vellmor, três dias depois. O salão está cheio.
Chanceler Dorn: Ren Altair, aprendiz de relojoeiro de Maré-Alta.
Chanceler Dorn: Acusado de sequestrar uma moça sem nome, invadir a Torre do Relógio e... trazer uma armadura para a vila.
Tobias: Eu sou a armadura, senhor juiz. E estou aqui por vontade própria.
* O salão ri. Dorn bate o martelo.
Chanceler Dorn: Silêncio! O acusado vai responder.
"""

## [pergunta, [honesta, esperta, grosseira]]
const PERGUNTAS := [
	["Por que entrou na torre à força?", [
		"\"Um encapuzado roubou um cristal. Eu fui atrás.\"",
		"\"A porta estava aberta. Quem arrombou foi a Ordem.\"",
		"\"Porque ninguém mais ia entrar.\""]],
	["Onde esteve nos últimos dias?", [
		"\"Num lugar que vocês não vão acreditar. Trezentos anos atrás.\"",
		"\"Viajando com amigos.\"",
		"\"Não é da sua conta.\""]],
	["Quem é essa moça?", [
		"\"O nome dela é Iara. Ela me salvou, não o contrário.\"",
		"\"Uma cliente da oficina.\"",
		"\"Pergunta para ela.\""]],
]

const TESTEMUNHA_CRIANCA := """
* Uma criança sobe no banco das testemunhas.
Criança: Ele lutou contra os encapuzados pra salvar a moça! Eu vi da janela!
"""
const TESTEMUNHA_PESCADOR_SIM := """
* O pescador do farol tira o chapéu.
Pescador: O menino conserta relógio desde os sete anos. Nunca roubou nem um anzol.
"""
const TESTEMUNHA_PESCADOR_NAO := """
* O pescador do farol tira o chapéu.
Pescador: Nem conheço direito o rapaz. Só sei que ele passa correndo pelo píer.
"""
const TESTEMUNHA_GUARDA := """
* Um guarda da torre dá um passo à frente.
Guarda: Achamos o mecanismo quebrado e um cristal sumido. Quem mais estava lá?
"""
const GUARDA_ANULADO := """
Iara: A porta estava aberta, ele mesmo disse. Quem arrombou foi a Ordem!
* Alguns jurados concordam com a cabeça.
"""

const VEREDITO := """
Chanceler Dorn: O júri falou. E o júri... não importa.
Iara: Como assim, não importa?!
Chanceler Dorn: Este rapaz carrega um objeto perigoso. Pela segurança do reino, fica preso até a minha decisão.
Chanceler Dorn: E o cristal fica comigo.
* Dois guardas tiram o fragmento do bolso do Ren.
Ren: Isso não é seu!
Chanceler Dorn: Agora é. Levem.
"""

var _figurantes: Array[Node2D] = []
var _jurados: Array[Node2D] = []
var _votos := 0


func _ready() -> void:
	if not Jogo.flags.get("ato1_parte1_fim", false) or Jogo.flags.get("ato1_julgamento", false):
		queue_free()
		return
	_rodar.call_deferred()


func _escala() -> float:
	var c := get_tree().current_scene
	return float(c.get("escala_personagens")) if c and c.get("escala_personagens") != null else 1.0


func _figurante(tex: Texture2D, pos: Vector2, olhar: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.hframes = 5
	s.vframes = 3
	s.offset = Vector2(0, -tex.get_height() / 3.0 * 0.48)
	var d := olhar - pos
	if absf(d.x) > absf(d.y):
		s.frame = 1 * 5 + 4
		s.flip_h = d.x > 0.0
	else:
		s.frame = (2 if d.y < 0.0 else 0) * 5 + 4
	s.position = pos
	s.scale = Vector2.ONE * _escala()
	get_tree().current_scene.get_node("Mundo").add_child(s)
	_figurantes.append(s)
	return s


func _rodar() -> void:
	await get_tree().process_frame
	Jogo.em_transicao = true
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	for s in get_tree().get_nodes_in_group("equipe"):
		s.visible = false
	var centro := Vector2(458, 330)
	if jogador:
		jogador.global_position = centro
		if jogador.has_method("reiniciar_rastro"):
			jogador.reiniciar_rastro()
		var spr := jogador.get_node_or_null("Sprite") as Sprite2D
		if spr:
			spr.frame = 2 * spr.hframes + 4   # de costas, olhando para o juiz
	var dorn_tex: Texture2D = load(TEX_DORN) if ResourceLoader.exists(TEX_DORN) else TEX_DORN_PROVISORIO
	var dorn := _figurante(dorn_tex, Vector2(458, 228), centro)
	if dorn_tex == TEX_DORN_PROVISORIO:
		dorn.modulate = Color(0.75, 0.85, 1.25)   # até a arte do Dorn chegar
	_figurante(TEX_GUARDA, centro + Vector2(-52, 12), Vector2(458, 228))
	_figurante(TEX_GUARDA, centro + Vector2(52, 12), Vector2(458, 228))
	_figurante(TEX_IARA, Vector2(330, 405), centro)
	_figurante(TEX_TOBIAS, Vector2(590, 405), centro)
	var lugares := [Vector2(165, 262), Vector2(215, 290), Vector2(265, 318),
		Vector2(755, 262), Vector2(705, 290), Vector2(655, 318), Vector2(160, 330)]
	for i in JURADOS.size():
		_jurados.append(_figurante(load(JURADOS[i]), lugares[i], centro))
	Som.musica("ninar")
	await Jogo.clarear()
	await Dialogo.falar(Roteiro.ler(ABERTURA))

	var respostas: Array[int] = []
	for p in PERGUNTAS.size():
		await Dialogo.falar([{"quem": "Chanceler Dorn", "texto": PERGUNTAS[p][0]}])
		var r: int = await MenuEscolha.escolher(self, PERGUNTAS[p][0], PERGUNTAS[p][1])
		respostas.append(r)
		await Dialogo.falar([{"quem": "Ren", "texto": String(PERGUNTAS[p][1][r]).trim_prefix("\"").trim_suffix("\"")}])
		if r == 0:
			_votos += 1
		elif r == 2:
			_votos -= 1
			Som.efeito("cursor", -4.0)
		# uma testemunha depois de cada pergunta
		match p:
			0:
				await Dialogo.falar(Roteiro.ler(TESTEMUNHA_CRIANCA))
				_votos += 1
			1:
				if Jogo.flags.get("falou_pescador", false):
					await Dialogo.falar(Roteiro.ler(TESTEMUNHA_PESCADOR_SIM))
					_votos += 1
					if respostas[1] == 1:
						_votos += 1   # "viajando com amigos" + alguém que conhece o Ren
				else:
					await Dialogo.falar(Roteiro.ler(TESTEMUNHA_PESCADOR_NAO))
			2:
				await Dialogo.falar(Roteiro.ler(TESTEMUNHA_GUARDA))
				if respostas[0] == 1:
					await Dialogo.falar(Roteiro.ler(GUARDA_ANULADO))
				else:
					_votos -= 1
				if respostas[2] == 1 and respostas[0] == 1:
					_votos += 1   # a história "esperta" ficou de pé
	_votos = clampi(_votos + 2, 0, 7)   # dois jurados já vieram com pena do rapaz
	Jogo.flags["julgamento_votos"] = _votos
	await _votacao()
	await Dialogo.falar(Roteiro.ler(VEREDITO))
	Jogo.flags["ato1_julgamento"] = true
	Jogo.itens.erase("fragmento_torre")
	await Jogo.escurecer()
	for s in _figurantes:
		s.queue_free()
	Jogo.em_transicao = false
	Jogo.trocar_cenario("res://cenas/cenarios/vellmor_prisao.tscn", "cela")
	queue_free()


## Os jurados levantam placas verdes (inocente) e vermelhas (culpado), um por um.
func _votacao() -> void:
	await Dialogo.falar(Roteiro.ler("* Os jurados votam."))
	for i in _jurados.size():
		var placa := ColorRect.new()
		placa.size = Vector2(14, 10)
		placa.position = Vector2(-7, -95)
		placa.color = Color("3fd16b") if i < _votos else Color("e0483c")
		_jurados[i].add_child(placa)
		Som.efeito("dialogo", -6.0)
		await get_tree().create_timer(0.45).timeout
	await get_tree().create_timer(0.5).timeout
	await Dialogo.falar([{"texto": "%d dizem inocente, %d dizem culpado." % [_votos, 7 - _votos]}])
