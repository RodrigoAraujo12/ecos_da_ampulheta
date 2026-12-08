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


## Lado do quadro (em pixels) de uma folha de efeito; 0 se não existir.
static func lado(nome: String) -> float:
	var caminho := PASTA + nome + ".png"
	if not ResourceLoader.exists(caminho):
		return 0.0
	return float((load(caminho) as Texture2D).get_height())


## Tamanho na tela de um efeito: as folhas novas (fx_*, 208 px, desenhadas com
## folga em volta) ficam maiores que as antigas, que ocupam o quadro todo.
static func escala_para(nome: String, tamanho_tela: float) -> float:
	var px := maxf(lado(nome), 1.0)
	if nome.begins_with("fx_"):
		tamanho_tela *= 1.3
	return tamanho_tela / px


## Toca a folha nova (`novo`) se ela existir; senão, a antiga. `tamanho_tela` é o
## tamanho aproximado em pixels na tela.
static func tocar_ou(pai: Node, novo: String, antigo: String, pos: Vector2, tamanho_tela: float, cor := Color.WHITE) -> EfeitoVisual:
	var nome := novo if lado(novo) > 0.0 else antigo
	return tocar(pai, nome, pos, escala_para(nome, tamanho_tela), cor)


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
