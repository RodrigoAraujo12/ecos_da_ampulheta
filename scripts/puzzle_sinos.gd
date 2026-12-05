extends Node2D
## Ato I, Sala dos sinos: tocar os sinos na ordem certa abre o portão da cripta.
## Cada sino tem um ponto no chão (balãozinho, tecla Z). Ordem certa: `ordem_certa`.
## Errou: o sino grande toca sozinho, aparecem 2 Gárgulas de Vitral e a sala reinicia.
## Também tem o ponto do vitral, onde o Tobias repete a pista.

const Npc := preload("res://scripts/npc.gd")

@export var pontos: Array[Vector2] = []           ## onde o jogador toca cada sino (no chão)
@export var sinos: Array[Vector2] = []            ## onde fica cada sino no desenho (para o efeito)
@export var tipos: Array[String] = ["pequeno", "grande", "pequeno"]
@export var ordem_certa: Array[String] = ["pequeno", "grande", "pequeno"]
@export var ponto_vitral := Vector2.ZERO
@export var distancia := 60.0

const ABRIU := """
* O portão de ferro se abre. De baixo vem um rangido lento, como um relógio gigante.
Tobias: Lá embaixo. Foi lá que eu perdi o meu rosto.
Ren: Dessa vez você não desce sozinho.
Iara: Se o Encapuzado entregou o fragmento ao Abade... ele está preparando alguma coisa.
"""

const ERROU := """
* O sino grande badala sozinho, fora de hora. DOOONG.
* Os vitrais rangem... duas gárgulas de vidro se soltam das janelas!
"""

const DICA := """
* No vitral, o relógio marca três horas.
Tobias: Pequeno, grande, pequeno. Foi assim que os sinos tocaram na noite do ritual.
"""

var _sequencia: Array[String] = []
var _baloes: Array[Node2D] = []
var _ocupado := false


func _ready() -> void:
	var todos := pontos.duplicate()
	if ponto_vitral != Vector2.ZERO:
		todos.append(ponto_vitral)
	for p in todos:
		var b: Node2D = Npc.BalaoFala.new()
		b.position = p + Vector2(0, -70)
		b.visible = false
		add_child(b)
		_baloes.append(b)


func _resolvido() -> bool:
	return Jogo.flags.get("ato1_sinos_resolvido", false)


func _process(_delta: float) -> void:
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	var livre := jogador != null and not _ocupado and not Dialogo.ocupado() and not Jogo.em_transicao
	var perto := -1
	for i in _baloes.size():
		var p: Vector2 = pontos[i] if i < pontos.size() else ponto_vitral
		var ok := livre and jogador.global_position.distance_to(global_position + p) < distancia
		if i < pontos.size() and _resolvido():
			ok = false
		if ok and perto < 0:
			perto = i
		_baloes[i].visible = ok and perto == i
	if perto >= 0 and Input.is_action_just_pressed("interagir"):
		if perto < pontos.size():
			_tocar(perto)
		else:
			_dica()


func _dica() -> void:
	_ocupado = true
	var falas := Roteiro.ler(DICA)
	if not Jogo.flags.get("tobias_na_equipe", false):
		falas = falas.slice(0, 1)
	await Dialogo.falar(falas)
	_ocupado = false


func _tocar(i: int) -> void:
	_ocupado = true
	var tipo: String = tipos[i]
	await _badalar(i, tipo == "grande")
	_sequencia.append(tipo)
	var n := _sequencia.size()
	if _sequencia != ordem_certa.slice(0, n):
		_sequencia.clear()
		await get_tree().create_timer(0.4).timeout
		await _badalar(tipos.find("grande"), true)
		await Dialogo.falar(Roteiro.ler(ERROU))
		var r := await Jogo.batalha(["gargula", "gargula"])
		if r == "derrota":
			return
		Jogo.mostrar_aviso("Os sinos se calaram. A sala voltou ao começo.")
	elif n == ordem_certa.size():
		Jogo.flags["ato1_sinos_resolvido"] = true
		await get_tree().create_timer(0.4).timeout
		await Jogo.piscar(Color("ffd85c"), 0.4)
		await Dialogo.falar(Roteiro.ler(ABRIU))
		Jogo.mostrar_aviso("O portão de ferro da cripta está aberto.")
	else:
		Jogo.mostrar_aviso("Dong... (%d)" % n)
	_ocupado = false


## Efeito de som "visual": ondas saindo do sino.
func _badalar(i: int, grande: bool) -> void:
	var centro: Vector2 = sinos[i] if i >= 0 and i < sinos.size() else pontos[maxi(i, 0)]
	for k in (3 if grande else 2):
		var onda := Line2D.new()
		onda.width = 4.0 if grande else 3.0
		onda.default_color = Color(1.0, 0.85, 0.4, 0.9)
		for a in 25:
			var ang := TAU * a / 24.0
			onda.add_point(Vector2(cos(ang), sin(ang) * 0.6) * 20.0)
		onda.position = centro
		onda.z_index = 30
		add_child(onda)
		var t := create_tween().set_parallel()
		t.tween_property(onda, "scale", Vector2.ONE * (5.0 if grande else 3.0), 0.7)
		t.tween_property(onda, "modulate:a", 0.0, 0.7)
		t.chain().tween_callback(onda.queue_free)
		await get_tree().create_timer(0.18).timeout
	await get_tree().create_timer(0.35).timeout
