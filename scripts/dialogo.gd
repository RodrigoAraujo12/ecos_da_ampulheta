extends CanvasLayer
## Autoload "Dialogo": caixa de diálogo no estilo Chrono Trigger.
##
## Uso:
##   await Dialogo.falar([
##       {"quem": "Iara", "texto": "Oi!"},
##       {"quem": "Ren", "texto": "Olá."},
##       {"texto": "Uma fala sem nome e sem rosto (narração / sistema)."},
##   ])
##
## O texto aparece letra por letra. Z / Enter / Espaço: completa o texto ou passa
## para a próxima fala. Enquanto o diálogo está aberto, `ativo` fica true e o
## jogador não anda.

const RETRATOS := {
	"Ren": "res://assets/retratos/ren_altair.png",
	"Iara": "res://assets/retratos/lara_voss.png",
	"Lara": "res://assets/retratos/lara_voss.png",
	"Tobias": "res://assets/retratos/tobias.png",
	"Abade Morrow": "res://assets/retratos/abade.png",
	"Criança": "res://assets/retratos/crianca.png",
	"Pescador": "res://assets/retratos/pescador.png",
	"Encapuzado": "res://assets/retratos/encapuzado.png",
	"Vaerin": "res://assets/retratos/vaerin.png",
	"Capitão": "res://assets/retratos/capitao.png",
	"Soldado ferido": "res://assets/retratos/soldado_ferido.png",
	"Soldado": "res://assets/retratos/soldado.png",
	"Guarda": "res://assets/retratos/soldado.png",
	"Camponesa": "res://assets/retratos/camponesa.png",
	"Ferreiro": "res://assets/retratos/ferreiro.png",
	"Monge da Ordem": "res://assets/retratos/monge.png",
	"Kiro": "res://assets/retratos/kiro.png",
	"Hoela": "res://assets/retratos/hoela.png",
	"Criança Vaerin": "res://assets/retratos/vaerin.png",
	"Vaerin cego": "res://assets/retratos/vaerin.png",
	"Barqueiro": "res://assets/retratos/barqueiro.png",
	"Chanceler Dorn": "res://assets/retratos/dorn.png",
	"Dorn": "res://assets/retratos/dorn.png",
	"Ana": "res://assets/retratos/ana.png",
	"Lis": "res://assets/retratos/lis.png",
}
const LETRAS_POR_SEGUNDO := 45.0

signal terminou

var ativo := false
var _quadro_fechou := -100

var _falas: Array = []
var _indice := 0
var _quadro_inicio := 0

var _caixa: PanelContainer
var _moldura_retrato: PanelContainer
var _retrato: TextureRect
var _nome: Label
var _texto: RichTextLabel
var _seta: Label
var _tween_letras: Tween


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_montar_interface()
	_caixa.visible = false


## true enquanto o diálogo está aberto ou acabou de fechar (evita que o mesmo
## aperto de tecla que fechou a última fala abra outra conversa).
func ocupado() -> bool:
	return ativo or Engine.get_process_frames() - _quadro_fechou < 10


## Abre o diálogo e só retorna quando a última fala for fechada.
func falar(falas: Array) -> void:
	if ativo or falas.is_empty():
		return
	_falas = falas
	_indice = 0
	ativo = true
	_quadro_inicio = Engine.get_process_frames()
	_caixa.visible = true
	_mostrar_fala()
	await terminou


func _process(_delta: float) -> void:
	if not ativo or Jogo.config_aberta:
		return
	# ignora o mesmo aperto de tecla que abriu o diálogo
	if Engine.get_process_frames() - _quadro_inicio < 2:
		return
	if Input.is_action_just_pressed("interagir"):
		if _texto.visible_ratio < 1.0:
			_completar_texto()
		else:
			_proxima()
	# seta piscando quando o texto terminou
	_seta.visible = _texto.visible_ratio >= 1.0 and int(Time.get_ticks_msec() / 350) % 2 == 0


func _mostrar_fala() -> void:
	var fala: Dictionary = _falas[_indice]
	var quem: String = fala.get("quem", "")
	_nome.text = quem
	_nome.visible = quem != ""
	var caminho: String = RETRATOS.get(quem, "")
	if caminho != "" and ResourceLoader.exists(caminho):
		_retrato.texture = load(caminho)
		_moldura_retrato.visible = true
	else:
		_moldura_retrato.visible = false
	_texto.text = fala.get("texto", "")
	_texto.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if quem != "" else HORIZONTAL_ALIGNMENT_CENTER
	_texto.visible_ratio = 0.0
	if _tween_letras:
		_tween_letras.kill()
	var duracao := maxf(0.05, _texto.get_total_character_count() / LETRAS_POR_SEGUNDO)
	_tween_letras = create_tween()
	_tween_letras.tween_property(_texto, "visible_ratio", 1.0, duracao)


func _completar_texto() -> void:
	if _tween_letras:
		_tween_letras.kill()
	_texto.visible_ratio = 1.0


func _proxima() -> void:
	Som.efeito("dialogo", -8.0, 0.0)
	_indice += 1
	if _indice < _falas.size():
		_mostrar_fala()
	else:
		_caixa.visible = false
		ativo = false
		_quadro_fechou = Engine.get_process_frames()
		terminou.emit()


# ---------------------------------------------------------------- interface

func _estilo_janela() -> StyleBoxFlat:
	# "vidro escuro" (escolha do usuário, 08/12): preto transparente com borda dourada fina
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.02, 0.03, 0.06, 0.74)
	s.border_color = Color(1.0, 0.85, 0.45, 0.55)
	s.set_border_width_all(1)
	s.set_corner_radius_all(14)
	s.set_content_margin_all(18)
	return s


func _montar_interface() -> void:
	_caixa = PanelContainer.new()
	_caixa.add_theme_stylebox_override("panel", _estilo_janela())
	_caixa.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_caixa.offset_left = 40
	_caixa.offset_right = -40
	_caixa.offset_top = -230
	_caixa.offset_bottom = -24
	_caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_caixa)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 22)
	_caixa.add_child(linha)

	_moldura_retrato = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.02, 0.03, 0.06, 0.85)
	s.border_color = Color(1.0, 0.85, 0.45, 0.7)
	s.set_border_width_all(3)
	s.set_content_margin_all(3)
	_moldura_retrato.add_theme_stylebox_override("panel", s)
	_moldura_retrato.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(_moldura_retrato)

	_retrato = TextureRect.new()
	_retrato.custom_minimum_size = Vector2(160, 160)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_moldura_retrato.add_child(_retrato)

	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 6)
	linha.add_child(coluna)

	_nome = Label.new()
	_nome.add_theme_font_size_override("font_size", 28)
	_nome.add_theme_color_override("font_color", Color("ffd85c"))
	_nome.add_theme_color_override("font_outline_color", Color.BLACK)
	_nome.add_theme_constant_override("outline_size", 6)
	coluna.add_child(_nome)

	_texto = RichTextLabel.new()
	_texto.bbcode_enabled = false
	_texto.fit_content = false
	_texto.scroll_active = false
	_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_texto.add_theme_font_size_override("normal_font_size", 27)
	_texto.add_theme_color_override("default_color", Color.WHITE)
	_texto.add_theme_color_override("font_outline_color", Color("0a0f2a"))
	_texto.add_theme_constant_override("outline_size", 6)
	_texto.add_theme_constant_override("line_separation", 6)
	coluna.add_child(_texto)

	_seta = Label.new()
	_seta.text = "▼"
	_seta.add_theme_font_size_override("font_size", 22)
	_seta.add_theme_color_override("font_color", Color("ffd85c"))
	# o PanelContainer estica o Label na caixa toda; o alinhamento põe a seta no canto
	_seta.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_seta.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_seta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caixa.add_child(_seta)
