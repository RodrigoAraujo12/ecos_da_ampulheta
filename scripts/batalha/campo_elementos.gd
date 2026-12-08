class_name CampoElementos
extends Control
## Campo de elementos da batalha, desenhado como um relógio de vidro com três anéis
## (pedido do usuário, 08/12): o 1º elemento usado fica no centro, o 2º no anel do meio e o
## 3º no anel de fora. Quando entra um 4º, o mais antigo sai e os outros vão um anel para dentro.
## Com os três iguais, o relógio inteiro fica daquela cor e brilha.
## Ao lado, o nome do elemento que domina o campo.

const RAIO := 52.0
const VAZIO := Color(0.16, 0.18, 0.26, 0.9)
const BRONZE := Color(1.0, 0.85, 0.45, 0.85)

var campo: Array = []
var _giro := 0.0        # graus; o ponteiro anda 30° a cada elemento novo (tique)
var _brilho := 0.0      # pulso do anel novo
var _tiques := 0
var _rotulo: Label
var _tempo := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(RAIO * 2 + 150, RAIO * 2 + 8)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rotulo = Label.new()
	_rotulo.position = Vector2(RAIO * 2 + 16, RAIO - 26)
	_rotulo.add_theme_font_size_override("font_size", 22)
	_rotulo.add_theme_color_override("font_outline_color", Color("0a0f2a"))
	_rotulo.add_theme_constant_override("outline_size", 5)
	add_child(_rotulo)


func _process(delta: float) -> void:
	_tempo += delta
	queue_redraw()


## Recebe o campo atual (mais novo primeiro). Anima só quando muda.
func atualizar(novo: Array) -> void:
	if novo == campo:
		return
	var mudou_primeiro := novo.size() > 0 and (campo.is_empty() or novo != campo)
	campo = novo.duplicate()
	if mudou_primeiro:
		_tiques += 1
		var t := create_tween().set_parallel()
		t.tween_property(self, "_giro", 0.0, 0.35).from(-30.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		t.tween_property(self, "_brilho", 0.0, 0.8).from(1.0)
	_atualizar_rotulo()


func _atualizar_rotulo() -> void:
	var conta := {}
	for el in campo:
		if el != "":
			conta[el] = conta.get(el, 0) + 1
	var melhor := ""
	for el in conta:
		if melhor == "" or conta[el] > conta[melhor]:
			melhor = el
	if melhor == "":
		_rotulo.text = "Campo\nneutro"
		_rotulo.add_theme_color_override("font_color", Color("c0c0d0"))
	else:
		_rotulo.text = "Campo\n%s ×%d" % [melhor, conta[melhor]]
		_rotulo.add_theme_color_override("font_color", DadosBatalha.COR_ELEMENTO[melhor].lightened(0.25))


func _draw() -> void:
	var c := Vector2(RAIO + 4, RAIO + 4)
	var n := campo.size()
	# anel i (0 = centro): o mais antigo no centro, o mais novo por fora
	var aneis := ["", "", ""]
	for i in mini(n, 3):
		aneis[i] = campo[n - 1 - i]
	var cheio: bool = n >= 3 and aneis[0] != "" and aneis[0] == aneis[1] and aneis[1] == aneis[2]
	var raios := [RAIO * 0.36, RAIO * 0.64, RAIO * 0.92]
	# fundo de vidro
	draw_circle(c, RAIO, Color(0.02, 0.03, 0.06, 0.70))
	# do anel de fora para o de dentro (cada disco cobre o miolo do anterior)
	for i in [2, 1, 0]:
		var el: String = aneis[i]
		var r: float = raios[i]
		if el == "":
			draw_circle(c, r, VAZIO.darkened(0.15 * i))
		else:
			var cor: Color = DadosBatalha.COR_ELEMENTO[el]
			var novo: bool = (i == mini(n, 3) - 1)
			var luz: float = 0.25 * _brilho if novo else 0.0
			draw_circle(c, r, cor.darkened(0.30 - 0.12 * i).lightened(luz))
			# faixa mais clara na metade de cima de cada anel, como reflexo no vidro
			draw_arc(c, r - 3.0, deg_to_rad(200), deg_to_rad(340), 24, Color(1, 1, 1, 0.22), 2.0, true)
		draw_arc(c, r, 0, TAU, 64, Color(0, 0, 0, 0.55), 1.5, true)
	if cheio:
		var cor_cheia: Color = DadosBatalha.COR_ELEMENTO[aneis[0]]
		var pulso := 0.5 + 0.5 * sin(_tempo * 4.0)
		draw_circle(c, RAIO + 5.0, Color(cor_cheia.r, cor_cheia.g, cor_cheia.b, 0.15 + 0.2 * pulso))
	# aro dourado e as 12 marcas das horas
	draw_arc(c, RAIO, 0, TAU, 64, BRONZE, 2.0, true)
	for h in 12:
		var ang := TAU * h / 12.0
		var d := Vector2(sin(ang), -cos(ang))
		draw_line(c + d * (RAIO - 2), c + d * (RAIO - (8 if h % 3 == 0 else 5)), Color(1, 0.9, 0.6, 0.9), 1.5, true)
	# ponteiro: dá um tique a cada elemento novo
	var ang_p := deg_to_rad(_giro + 30.0 * _tiques)
	draw_line(c, c + Vector2(sin(ang_p), -cos(ang_p)) * RAIO * 0.8, Color(1, 0.95, 0.75, 0.95), 2.5, true)
	draw_circle(c, 3.5, BRONZE)
