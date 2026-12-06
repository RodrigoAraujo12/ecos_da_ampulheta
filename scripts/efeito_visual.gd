class_name EfeitoVisual
extends Sprite2D
## Efeito animado de uma vez só (faísca de golpe, explosão, magia), tirado das
## folhas de assets/efeitos/ (Free Pixel Effects, CC0). Some sozinho no fim.
##
## Uso: EfeitoVisual.tocar(pai, "hit-spark-48", posicao, 2.5)
## Os quadros são quadrados numa fileira: quantidade = largura / altura.

const PASTA := "res://assets/efeitos/"
const FPS_PADRAO := 14.0

var _quadros := 1
## Se > 0, repete só os primeiros `laco` quadros até alguém apagar o efeito
## (usado nas magias que voam: a "bola" do começo da animação).
var laco := 0
var _tempo := 0.0
var _fps := FPS_PADRAO


static func tocar(pai: Node, nome: String, pos: Vector2, escala := 2.0, cor := Color.WHITE, fps := FPS_PADRAO) -> EfeitoVisual:
	var caminho := PASTA + nome + ".png"
	if not ResourceLoader.exists(caminho):
		push_warning("EfeitoVisual: não achei %s" % caminho)
		return null
	var e := EfeitoVisual.new()
	e.texture = load(caminho)
	e._quadros = maxi(1, int(e.texture.get_width() / e.texture.get_height()))
	e.hframes = e._quadros
	e._fps = fps
	e.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	e.scale = Vector2.ONE * escala
	e.modulate = cor
	e.z_index = 45
	e.process_mode = Node.PROCESS_MODE_ALWAYS
	pai.add_child(e)
	e.global_position = pos
	return e


func _process(delta: float) -> void:
	_tempo += delta
	var q := int(_tempo * _fps)
	if laco > 0:
		frame = q % laco
		return
	if q >= _quadros:
		queue_free()
		return
	frame = q
