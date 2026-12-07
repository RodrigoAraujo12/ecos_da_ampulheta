extends Control
## Vídeo de abertura em CG (estilo das cenas de Chrono Cross). É a primeira cena do jogo (07/12):
## começa com a ampulheta de areia dourada e segue com os 6 planos. Depois vai para o título.
## Toca assets/video/abertura_cg.ogv uma vez. Termina em branco e corta direto para o título.
## Z, Enter, Espaço, X ou Esc pulam para o título.
## O som do vídeo segue o volume de música das configurações (F1).

const VIDEO := "res://assets/video/abertura_cg.ogv"
const CENA_TITULO := "res://cenas/titulo.tscn"
## A música do vídeo é o tema do título ("titulo" no Som). Ela entra junto com o mar,
## 5,84 s depois do começo (depois da ampulheta), para a subida dela cair no corte da Iara.
## No fim (ou ao pular), o título continua a música desse ponto, sem recomeçar.
const ATRASO_MUSICA := 5.837

var _player: VideoStreamPlayer
var _saindo := false
var _tempo := 0.0   # quanto do vídeo já passou (o VideoStreamPlayer não informa a duração do .ogv)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fundo := ColorRect.new()
	fundo.color = Color.BLACK
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	if not ResourceLoader.exists(VIDEO):
		push_warning("Abertura CG: vídeo não encontrado, indo para o título.")
		_ir_para_titulo.call_deferred(false)
		return

	Som.parar_musica(0.5)
	_player = VideoStreamPlayer.new()
	_player.stream = load(VIDEO)
	_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_player.expand = true
	_player.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # o projeto usa "nearest" para a pixel art
	_player.volume_db = Som.volume_musica - Som.BASE_MUSICA   # 100% nas configurações = volume original
	_player.finished.connect(_ir_para_titulo.bind(false))
	add_child(_player)
	Jogo.clarear()
	_player.play()


func _process(delta: float) -> void:
	if _player and _player.is_playing() and not _player.paused:
		_tempo += delta
	if _saindo or Jogo.config_aberta:
		return
	if Input.is_action_just_pressed("interagir") or Input.is_action_just_pressed("cancelar"):
		_ir_para_titulo(true)


## `pulou` = o jogador apertou para pular (escurece); no fim natural o vídeo já termina em branco.
func _ir_para_titulo(pulou: bool) -> void:
	if _saindo:
		return
	_saindo = true
	var pos := 0.0
	if _player:
		pos = maxf(0.0, _tempo - ATRASO_MUSICA)
	Som.musica("titulo", true, pos)
	if pulou:
		if _player:
			var t := create_tween()
			t.tween_property(_player, "volume_db", -40.0, 0.4)
		await Jogo.escurecer()
	get_tree().change_scene_to_file(CENA_TITULO)
