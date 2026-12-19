extends Sprite2D
## Toca em loop os quadros de uma folha de sprites (como a fogueira).
## Serve para bandeiras, árvores e tufos de grama gerados como 4 a 8 quadros lado a lado.
## Ajuste hframes/vframes no Inspector conforme a folha.

## Quadros por segundo.
@export var fps := 6.0
## Vai e volta (1-2-3-4-3-2) em vez de 1-2-3-4-1. Bom quando o último quadro não emenda no primeiro.
@export var vai_e_volta := true
## Cada cópia começa num quadro diferente, para várias iguais não balançarem juntas.
@export var fase_aleatoria := true
## Variação de velocidade entre cópias (0.15 = até 15% mais rápida ou mais lenta).
@export_range(0.0, 0.5, 0.05) var variar_velocidade := 0.15

var _t := 0.0
var _vel := 1.0


func _ready() -> void:
	if fase_aleatoria:
		_t = randf() * 100.0
	_vel = 1.0 + randf_range(-variar_velocidade, variar_velocidade)


func _process(delta: float) -> void:
	var n := hframes * vframes
	if n <= 1:
		return
	_t += delta * fps * _vel
	var passo := int(_t)
	if vai_e_volta and n > 2:
		var ciclo := 2 * n - 2
		var k := passo % ciclo
		frame = k if k < n else ciclo - k
	else:
		frame = passo % n
