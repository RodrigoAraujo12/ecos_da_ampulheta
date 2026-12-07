extends Area2D
## Saída de um cenário. Quando o jogador encosta, troca de tela.
## Preencha no Inspetor:
##   cena_destino  – o arquivo .tscn do próximo cenário (vazio = saída ainda sem destino)
##   spawn_destino – o nome do Marker2D (em Spawns) onde o jogador aparece lá
##   requer_flag   – (opcional) a saída só funciona se esta flag da história for true
##   aviso_bloqueado – texto mostrado enquanto a saída estiver bloqueada

@export_file("*.tscn") var cena_destino := ""
@export var spawn_destino := ""
@export var requer_flag := ""
@export var aviso_bloqueado := "Ainda não dá para passar por aqui."
## Brilho no chão e faíscas subindo, para o jogador ver que dá para sair por aqui.
## Desligue em saídas secretas.
@export var mostrar_brilho := true

const COR_LIVRE := Color(1.0, 0.88, 0.45)
const COR_BLOQUEADA := Color(0.95, 0.35, 0.3)

var _brilho: BrilhoSaida
var _estado := ""   # "livre", "bloqueada" ou "" (sem brilho)
var _checar := 0.0


func _ready() -> void:
	body_entered.connect(_ao_entrar)
	if mostrar_brilho:
		_criar_brilho.call_deferred()


func _process(delta: float) -> void:
	if _brilho == null:
		return
	_checar -= delta
	if _checar <= 0.0:
		_checar = 0.5
		_atualizar_estado()


func _estado_atual() -> String:
	if requer_flag != "" and not Jogo.flags.get(requer_flag, false):
		return "bloqueada"
	if cena_destino == "":
		return ""   # saída sem destino e sem bloqueio: nada a mostrar
	return "livre"


func _criar_brilho() -> void:
	var forma := get_node_or_null("Forma") as CollisionShape2D
	if forma == null:
		for f in get_children():
			if f is CollisionShape2D:
				forma = f
				break
	if forma == null or not (forma.shape is RectangleShape2D):
		return
	_brilho = BrilhoSaida.new()
	_brilho.tamanho = (forma.shape as RectangleShape2D).size * forma.global_scale.abs()
	# desenha logo depois do fundo, para ficar embaixo dos personagens
	var fundo := get_tree().current_scene.get_node_or_null("Fundo") if get_tree().current_scene else null
	if fundo and fundo is CanvasItem and fundo.is_ancestor_of(self) == false:
		fundo.add_child(_brilho)
	else:
		add_child(_brilho)
	_brilho.global_position = forma.global_position
	_brilho.global_scale = Vector2.ONE
	_brilho.global_rotation = 0.0
	_atualizar_estado()


func _atualizar_estado() -> void:
	var e := _estado_atual()
	if e == _estado:
		return
	_estado = e
	_brilho.visible = e != ""
	if e != "":
		_brilho.definir(COR_LIVRE if e == "livre" else COR_BLOQUEADA, e == "bloqueada")


func _ao_entrar(corpo: Node2D) -> void:
	if not corpo.is_in_group("jogador"):
		return
	if requer_flag != "" and not Jogo.flags.get(requer_flag, false):
		Jogo.mostrar_aviso(aviso_bloqueado)
		if name.to_lower().begins_with("port"):
			Som.efeito("rangido")
		return
	if cena_destino == "":
		Jogo.mostrar_aviso("Ainda não há nada aqui.")
		return
	if name.to_lower().begins_with("port"):
		Som.efeito("porta_abre")
	Jogo.trocar_cenario(cena_destino, spawn_destino)
