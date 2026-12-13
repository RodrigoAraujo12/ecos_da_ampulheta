extends Sprite2D
## Gira o sprite sem parar em volta do próprio centro (ex.: pás do moinho).

@export var velocidade := -0.7 ## radianos por segundo (negativo = anti-horário)

func _process(delta: float) -> void:
	rotation = wrapf(rotation + velocidade * delta, -PI, PI)
