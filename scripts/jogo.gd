extends Node
## Autoload "Jogo": fica vivo o jogo inteiro.
## Cuida dos controles, da troca de cenários, do escurecer/clarear da tela,
## dos avisos na tela e das flags da história.

const DURACAO_FADE := 0.35

var proximo_spawn := ""      # nome do Marker2D onde o jogador aparece na próxima cena
var em_transicao := false    # true enquanto a tela está trocando (jogador não anda)
var flags := {}              # marcos da história, ex.: flags["estrada_moinhos_livre"] = true

var _tela_preta: ColorRect
var _aviso: Label
var _tween_aviso: Tween


func _ready() -> void:
	_registrar_controles()
	_criar_tela_preta()
	_criar_aviso()


## Troca para outro cenário com fade. `spawn` é o nome do ponto de chegada.
func trocar_cenario(caminho_cena: String, spawn: String) -> void:
	if em_transicao:
		return
	em_transicao = true
	proximo_spawn = spawn
	var t := create_tween()
	t.tween_property(_tela_preta, "modulate:a", 1.0, DURACAO_FADE)
	await t.finished
	get_tree().change_scene_to_file(caminho_cena)


## Chamado pelo cenário quando termina de carregar: clareia a tela.
func mostrar_cena() -> void:
	var t := create_tween()
	t.tween_property(_tela_preta, "modulate:a", 0.0, DURACAO_FADE)
	await t.finished
	em_transicao = false


## Mostra um texto curto no rodapé da tela por alguns segundos.
func mostrar_aviso(texto: String) -> void:
	_aviso.text = texto
	if _tween_aviso:
		_tween_aviso.kill()
	_aviso.modulate.a = 1.0
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(1.8)
	_tween_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.5)


func _criar_tela_preta() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100
	add_child(camada)
	_tela_preta = ColorRect.new()
	_tela_preta.color = Color.BLACK
	_tela_preta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela_preta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_preta.modulate.a = 0.0
	camada.add_child(_tela_preta)


func _criar_aviso() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 90
	add_child(camada)
	_aviso = Label.new()
	_aviso.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_aviso.offset_bottom = -40
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 28)
	_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.modulate.a = 0.0
	camada.add_child(_aviso)


## Teclado: setas ou WASD para andar, Z/Enter/Espaço para interagir, X/Esc para cancelar.
## Controle: direcional, analógico esquerdo, botões A e B.
func _registrar_controles() -> void:
	var teclas := {
		"mover_esquerda": [KEY_A, KEY_LEFT],
		"mover_direita": [KEY_D, KEY_RIGHT],
		"mover_cima": [KEY_W, KEY_UP],
		"mover_baixo": [KEY_S, KEY_DOWN],
		"interagir": [KEY_Z, KEY_ENTER, KEY_SPACE],
		"cancelar": [KEY_X, KEY_ESCAPE],
	}
	var botoes := {
		"mover_esquerda": JOY_BUTTON_DPAD_LEFT,
		"mover_direita": JOY_BUTTON_DPAD_RIGHT,
		"mover_cima": JOY_BUTTON_DPAD_UP,
		"mover_baixo": JOY_BUTTON_DPAD_DOWN,
		"interagir": JOY_BUTTON_A,
		"cancelar": JOY_BUTTON_B,
	}
	var eixos := {
		"mover_esquerda": [JOY_AXIS_LEFT_X, -1.0],
		"mover_direita": [JOY_AXIS_LEFT_X, 1.0],
		"mover_cima": [JOY_AXIS_LEFT_Y, -1.0],
		"mover_baixo": [JOY_AXIS_LEFT_Y, 1.0],
	}
	for acao: String in teclas:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		for tecla in teclas[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla
			InputMap.action_add_event(acao, ev)
		var bt := InputEventJoypadButton.new()
		bt.button_index = botoes[acao]
		InputMap.action_add_event(acao, bt)
		if eixos.has(acao):
			var mv := InputEventJoypadMotion.new()
			mv.axis = eixos[acao][0]
			mv.axis_value = eixos[acao][1]
			InputMap.action_add_event(acao, mv)
