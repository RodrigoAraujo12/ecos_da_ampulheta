class_name Cinema
extends CanvasLayer
## Cutscene em CG antes de um chefe (mesmo estilo da abertura).
## Os vídeos ficam em assets/video/chefes/<id>.ogv (1280x720, theora).
## Antes da luta: <chefe>.ogv (ex.: sentinela.ogv). Depois da vitória: <chefe>_fim.ogv (ex.: sentinela_fim.ogv).
## Uso, logo antes da luta:
##     await Cinema.tocar("sentinela")
##     var resultado := await Jogo.batalha(["sentinela"], {...})
## Se o vídeo ainda não existir, não faz nada e o jogo segue direto para a luta.
## Z, X, Enter ou Esc pulam. O som segue o volume de música das configurações (F1).
## Camada 70: por cima do mapa e da batalha (40), abaixo do diálogo (80).

const PASTA := "res://assets/video/chefes/"

signal acabou

var _player: VideoStreamPlayer
var _fundo: ColorRect
var _saindo := false


## Já existe vídeo para este chefe?
static func existe(id: String) -> bool:
	return id != "" and ResourceLoader.exists(PASTA + id + ".ogv")


## Toca o vídeo do chefe e espera acabar (ou o jogador pular).
## `musica_depois`: a música que volta quando o vídeo acaba ("" = silêncio, a batalha põe a dela).
static func tocar(id: String, musica_depois := "") -> void:
	if not existe(id):
		return
	var caminho := PASTA + id + ".ogv"
	var arvore := Engine.get_main_loop() as SceneTree
	var c := Cinema.new()
	arvore.root.add_child(c)
	var estava_em_transicao: bool = Jogo.em_transicao
	Jogo.em_transicao = true   # o jogador não anda durante o vídeo
	c._comecar(load(caminho))
	await c.acabou
	Jogo.em_transicao = estava_em_transicao
	if musica_depois != "":
		Som.musica(musica_depois)


func _init() -> void:
	layer = 70
	process_mode = Node.PROCESS_MODE_ALWAYS   # funciona também com a batalha pausando a árvore


func _comecar(stream: VideoStream) -> void:
	Som.parar_musica(0.4)
	_fundo = ColorRect.new()
	_fundo.color = Color.BLACK
	_fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fundo.modulate.a = 0.0
	add_child(_fundo)
	_player = VideoStreamPlayer.new()
	_player.stream = stream
	_player.set_anchors_preset(Control.PRESET_FULL_RECT)
	_player.expand = true
	_player.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR   # o projeto usa "nearest" para a pixel art
	_player.volume_db = Som.volume_musica - Som.BASE_MUSICA     # 100% nas configurações = volume original
	_player.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_player.modulate.a = 0.0
	_player.finished.connect(_sair.bind(false))
	add_child(_player)
	var t := create_tween()
	t.tween_property(_fundo, "modulate:a", 1.0, 0.25)
	t.tween_callback(_player.play)
	t.tween_property(_player, "modulate:a", 1.0, 0.2)


func _process(_delta: float) -> void:
	if _saindo or _player == null or not _player.is_playing() or Jogo.config_aberta:
		return
	if Input.is_action_just_pressed("interagir") or Input.is_action_just_pressed("cancelar"):
		_sair(true)


## O vídeo termina em branco (o nome do chefe e um clarão); ao pular, abaixa o som e corta.
func _sair(pulou: bool) -> void:
	if _saindo:
		return
	_saindo = true
	var t := create_tween().set_parallel()
	if pulou:
		t.tween_property(_player, "volume_db", -40.0, 0.25)
	t.tween_property(_player, "modulate:a", 0.0, 0.25)
	t.tween_property(_fundo, "modulate:a", 0.0, 0.35).set_delay(0.1)
	await t.finished
	_player.stop()
	acabou.emit()
	queue_free()
