class_name Combatente
extends Node2D
## Um lutador na tela de batalha (herói ou inimigo).
## Guarda PV, PM, barra de tempo e estados, e faz as animações.

signal caiu

var id := ""                 # "ren", "encapuzado"...
var ficha: Dictionary = {}   # atributos (ver DadosBatalha)
var e_inimigo := false
var nome := ""
var curto := ""              # nome curto para a fila de turnos
var pv := 1
var pv_max := 1
var pm := 0
var pm_max := 0
var barra := 0.0             # 0 a 100
var vivo := true
var fugiu := false
var defendendo := false:
	set(v):
		defendendo = v
		# pose de defesa (se a folha tiver) enquanto estiver defendendo
		if sprite and vivo and ficha.has("q_defesa"):
			sprite.frame = quadro_descanso()
var estados: Dictionary = {} # "queimadura": turnos restantes
var extra: Dictionary = {}   # dados de truques (contagem da Badalada etc.)

var sprite: Sprite2D
var _base := Vector2.ZERO
var _tempo := 0.0
# pendurado (Sentinela): correntes desenhadas por código, atrás do corpo
var _suporte: Node2D
var _correntes: Array[Sprite2D] = []
var _quadro_correntes := -1


func preparar(p_id: String, p_ficha: Dictionary, inimigo: bool) -> void:
	id = p_id
	ficha = p_ficha
	e_inimigo = inimigo
	nome = ficha.get("nome", id)
	curto = nome.split("-")[0].split(" ")[0]
	pv_max = int(ficha["pv"])
	pm_max = int(ficha.get("pm", 0))
	pv = pv_max
	pm = pm_max
	sprite = Sprite2D.new()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(sprite)
	var tex: Texture2D = load(ficha["folha"])
	sprite.texture = tex
	if inimigo:
		sprite.hframes = int(ficha.get("quadros", 1))
		sprite.frame = int(ficha.get("q_parado", 0))
		sprite.scale = Vector2.ONE * float(ficha.get("escala", 1.6))
		sprite.flip_h = ficha.get("espelhar", false)
		if ficha.has("cor"):
			sprite.self_modulate = ficha["cor"]
		var altura := float(tex.get_height())
		if ficha.get("pendurado", false):
			sprite.centered = false
			sprite.offset = Vector2(-tex.get_width() / float(sprite.hframes) / 2.0, 0)
			sprite.position.y = queda()
			_criar_correntes()
		else:
			sprite.offset = Vector2(0, -altura / 2.0)
	else:
		# herói: folha de batalha olhando para a esquerda, quadros
		# parado, ataque, dano e, se a folha tiver, defesa e técnica
		var q: Vector2 = ficha.get("quadro", DadosBatalha.QUADRO_HEROI)
		var n := maxi(3, roundi(tex.get_width() / q.x))
		ficha["q_parado"] = 0
		ficha["q_ataque"] = 1
		ficha["q_dano"] = 2
		if n >= 4:
			ficha["q_defesa"] = 3
		if n >= 5:
			ficha["q_magia"] = 4
		sprite.hframes = n
		sprite.frame = 0
		sprite.scale = Vector2.ONE * 1.6
		var pes: Vector2 = ficha.get("pes", DadosBatalha.PES_HEROI)
		sprite.offset = Vector2(q.x / 2.0 - pes.x, -q.y / 2.0)


func _ready() -> void:
	_base = position
	_tempo = randf() * 5.0


func _process(delta: float) -> void:
	_tempo += delta
	_atualizar_auras()
	if not vivo or sprite == null:
		return
	# respiração / bater de asas / balanço nas correntes
	if ficha.get("voa", false):
		sprite.position.y = sin(_tempo * 4.0) * 6.0
		if ficha.has("q_voo") and sprite.frame in ficha["q_voo"]:
			var voo: Array = ficha["q_voo"]
			sprite.frame = int(voo[int(_tempo * 9.0) % voo.size()])
		elif ficha.has("q_parado2") and sprite.frame in [int(ficha["q_parado"]), int(ficha["q_parado2"])]:
			sprite.frame = int(ficha["q_parado"]) if int(_tempo * 5.0) % 2 == 0 else int(ficha["q_parado2"])
	elif ficha.get("pendurado", false):
		# balança no pivô lá em cima (as correntes longas fazem um pêndulo lento)
		if not extra.get("golpeando", false):
			rotation_degrees = _balanco(_tempo)
			# respira: alterna os dois quadros de parado
			if ficha.has("q_parado2") and sprite.frame in [int(ficha["q_parado"]), int(ficha["q_parado2"])]:
				sprite.frame = int(ficha["q_parado"]) if int(_tempo * 1.6) % 2 == 0 else int(ficha["q_parado2"])
		if _suporte:
			_suporte.position.x = sprite.position.x   # acompanha o tremor de dano
			if sprite.frame != _quadro_correntes:
				_ajustar_correntes()
	if extra.get("carapaca", false):
		sprite.modulate = Color(0.7, 0.8, 1.0)
	elif extra.get("recuado", false):
		sprite.modulate = Color(1, 1, 1, 0.55)
	elif estados.has("muralha") and not extra.get("piscando", false):
		sprite.modulate = Color(0.8, 1.15, 0.8)
	elif sprite.modulate != Color.WHITE and not extra.get("piscando", false):
		sprite.modulate = Color.WHITE


func ponto_mira() -> Vector2:
	## onde o cursor e os números aparecem (no meio do corpo)
	if ficha.get("pendurado", false):
		return global_position + Vector2(0, float(ficha.get("mira_y", 190.0)) + queda())
	if sprite and sprite.texture:
		# meio do corpo, conforme a altura do sprite
		var altura := float(sprite.texture.get_height()) / float(sprite.vframes) * sprite.scale.y
		if not e_inimigo:
			altura = float(ficha.get("altura", ficha.get("quadro", DadosBatalha.QUADRO_HEROI).y)) * sprite.scale.y * 0.75
		return global_position + Vector2(0, -clampf(altura * 0.5, 50.0, 170.0))
	return global_position + Vector2(0, -60)


func atributo(nome_attr: String) -> float:
	var v := float(ficha.get(nome_attr, 0))
	if nome_attr == "defesa":
		if extra.get("carapaca", false):
			v *= 3.0
		if extra.get("derretido", false):
			v *= 0.5
		if estados.has("muralha"):
			v *= 1.3
	return v


func mult_velocidade() -> float:
	var m := 1.0
	if estados.has("lento"):
		m *= 0.5
	if estados.has("rapido"):
		m *= 1.5
	if extra.get("furia", false):
		m *= DadosBatalha.CHEFE_FURIA_VELOCIDADE
	return m


# ------------------------------------------------------------------ animações

## Avança até perto do alvo (para um golpe corpo a corpo).
func avancar(alvo: Combatente) -> void:
	if ficha.get("arqueira", false):
		await atirar_flecha(alvo)
		return
	var direcao := 1.0 if e_inimigo else -1.0
	var destino := alvo.global_position + Vector2(-direcao * float(ficha.get("alcance", 130.0)), 0)
	if alvo.ficha.get("pendurado", false):
		destino = alvo.ponto_mira() + Vector2(200, 140)  # embaixo do chefe pendurado
	if ficha.get("pendurado", false):
		destino = global_position + Vector2(60, 0)
	if ficha.has("q_ataque"):
		sprite.frame = int(ficha["q_ataque"])
	var ida := create_tween()
	ida.tween_property(self, "global_position", destino, 0.22).set_trans(Tween.TRANS_QUAD)
	await ida.finished
	if not e_inimigo:
		_corte(alvo.ponto_mira())


## Arqueiros (os Vaerin): atiram uma flecha de onde estão em vez de ir até o alvo.
func atirar_flecha(alvo: Combatente) -> void:
	if ficha.has("q_ataque"):
		sprite.frame = int(ficha["q_ataque"])
	Som.efeito("errou", -4.0)   # zunido da corda
	var origem := ponto_mira() + Vector2(-50 if not e_inimigo else 50, -10)
	var destino := alvo.ponto_mira()
	var flecha := fx("arrow-flight", origem, 3.4)
	flecha.offset.y = 0.0
	var dur := clampf(origem.distance_to(destino) / 1000.0, 0.3, 0.5)
	var t := create_tween()
	t.tween_method(func(f: float) -> void:
		if is_instance_valid(flecha):
			var p := origem.lerp(destino, f) + Vector2(0, -sin(f * PI) * 40.0)
			var dir := p - flecha.global_position
			if dir.length() > 0.5:
				flecha.rotation = dir.angle()
				flecha.flip_v = dir.x < 0.0
			flecha.global_position = p, 0.0, 1.0, dur)
	await t.finished
	if is_instance_valid(flecha):
		flecha.queue_free()
	var imp := fx("arrow-impact", destino, 2.4)
	imp.flip_h = not e_inimigo
	imp.offset.x = -imp.offset.x if imp.flip_h else imp.offset.x


## Volta para o lugar depois do golpe.
func voltar() -> void:
	await get_tree().create_timer(0.12).timeout
	var volta := create_tween()
	volta.tween_property(self, "global_position", _base, 0.25).set_trans(Tween.TRANS_QUAD)
	await volta.finished
	if vivo:
		sprite.frame = quadro_descanso()


## Quadro de quando não está fazendo nada: parado, ou de guarda se defendendo.
func quadro_descanso() -> int:
	if defendendo and ficha.has("q_defesa"):
		return int(ficha["q_defesa"])
	return int(ficha.get("q_parado", 0))


## Pose de "lançar" uma técnica (sem sair do lugar).
func animar_tecnica(cor: Color) -> void:
	extra["piscando"] = true
	if ficha.has("q_magia"):
		sprite.frame = int(ficha["q_magia"])
	var t := create_tween()
	t.tween_property(sprite, "modulate", cor.lightened(0.3), 0.15)
	t.tween_property(sprite, "position:y", -14.0, 0.15)
	t.tween_property(sprite, "position:y", 0.0, 0.12)
	t.tween_property(sprite, "modulate", Color.WHITE, 0.15)
	await t.finished
	if ficha.has("q_magia"):
		await get_tree().create_timer(0.15).timeout
		if vivo:
			sprite.frame = quadro_descanso()
	extra["piscando"] = false


## Efeitos de batalha do pacote PVFX Foundry (CC0, assets/efeitos/pvfx/).
## Impacto de cada elemento no alvo; o dos Ecos é a versão grande.
const IMPACTO := {
	"Fogo": "fireball-impact", "Luz": "holy-smite", "Terra": "earth-spike",
	"Vento": "air-burst", "Água": "water-splash", "Raio": "lightning-strike",
	"Sombra": "shadow-burst",
}
const IMPACTO_ECO := {
	"Fogo": "big-explosion", "Luz": "holy-nova", "Terra": "rockfall",
	"Vento": "wind-blade", "Água": "tidal-wave", "Raio": "thunderclap",
	"Sombra": "shadow-burst",
}
## Efeitos que nascem do chão (raio, pilar de luz, espinhos): ficam nos pés do alvo.
const NO_CHAO := ["holy-smite", "earth-spike", "lightning-strike", "rockfall", "big-explosion", "water-splash", "tidal-wave"]
## Bola que voa até o alvo.
const PROJETIL := {
	"Fogo": "fireball-flight", "Luz": "holy-lance-flight", "Terra": "thorn-shot-flight",
	"Sombra": "shadow-bolt-flight", "Água": "water-bolt-flight", "Raio": "lightning-bolt-flight",
	"Vento": "arcane-bolt-flight",
}
## Círculo de conjuração em volta de quem lança.
const CONJURO := {
	"Fogo": "fire-cast", "Luz": "holy-cast", "Terra": "nature-cast", "Vento": "nature-cast",
	"Água": "water-cast", "Raio": "lightning-cast", "Sombra": "shadow-cast",
}
## Som de quem lança, por elemento (sem elemento: o "magia" de sempre).
const SOM_CONJURO := {
	"Fogo": "conjuro_fogo", "Água": "conjuro_agua", "Vento": "conjuro_vento", "Terra": "conjuro_terra",
	"Raio": "conjuro_raio", "Luz": "conjuro_luz", "Sombra": "conjuro_sombra",
}
## Aura de cada estado: [efeito, onde ("pe", "meio" ou "cabeca"), transparência].
const AURA := {
	"queimadura": ["burning-aura", "pe", 0.9],
	"lento": ["slowed", "pe", 0.85],
	"rapido": ["haste", "pe", 0.8],
	"analisado": ["target-mark", "meio", 0.8],
	"marcado": ["target-mark", "meio", 0.9],
	"juramento": ["blessed", "pe", 0.85],
	"muralha": ["shield-bubble", "pe", 0.55],
	"atordoado": ["stun-stars", "cabeca", 1.0],
	"gelo": ["frost-armor", "pe", 0.8],
}
var _auras := {}


## Altura do corpo na tela (para o tamanho das auras e do que cai em cima).
func altura_corpo() -> float:
	return maxf(60.0, (global_position.y - ponto_mira().y) * 2.0)


## Pés de quem está nesse ponto de mira (para efeitos que nascem do chão).
func _pe_de(pos: Vector2) -> Vector2:
	for c in get_parent().get_children():
		if c is Combatente and c.ponto_mira().distance_to(pos) < 2.0:
			if c.ficha.get("pendurado", false):
				return pos + Vector2(0, 110)
			return c.global_position + Vector2(0, 6)
	return pos + Vector2(0, 70)


## Toca um efeito do pacote no mundo da batalha, por cima de todos.
func fx(nome: String, pos: Vector2, escala := 2.5, cor := Color.WHITE, luz := false) -> Pvfx:
	var e := Pvfx.new()
	e.efeito = nome
	e.fase_aleatoria = false
	e.luz = luz
	e.scale = Vector2.ONE * escala
	e.modulate = cor
	e.z_index = 45
	get_parent().add_child(e)
	e.global_position = pos
	return e


## Círculo de conjuração em quem lança a técnica.
func conjurar(elemento: String) -> void:
	Som.efeito(SOM_CONJURO.get(elemento, "magia"), -2.0)
	fx(CONJURO.get(elemento, "arcane-cast"), ponto_mira() + Vector2(0, 10), 2.6)


## Feixe de laser de quem lança até `destino` (máquinas do futuro).
func laser(destino: Vector2, segundos := 0.55) -> void:
	var origem := ponto_mira() + Vector2(50 if e_inimigo else -50, -10)
	# feixe violeta (arcane-beam): a coroa de impacto fica ~150 px depois do apoio
	var b := fx("arcane-beam", origem, 1.0)
	var dist := origem.distance_to(destino)
	b.scale = Vector2(dist / 132.0, 2.2)
	b.rotation = (destino - origem).angle()
	b.duracao = segundos
	fx("laser-impact-violeta", destino, 2.4)


## Efeitos que têm direção (saem de quem ataca).
const DIRECIONAIS := ["sonic-boom", "lightning-whip", "wind-blade", "air-burst", "hammer-smash"]


## Lista de efeitos próprios de uma técnica ou de um golpe: [[nome, escala, "chao" ou "meio"], ...].
func fx_lista(lista: Array, alvo: Combatente) -> void:
	for item in lista:
		var onde: Vector2 = alvo.ponto_mira()
		if item.size() > 2 and item[2] == "chao":
			onde = _pe_de(alvo.ponto_mira())
		if item[0] in ["sonic-boom", "lightning-whip"]:
			# saem de quem ataca: a ponta do efeito cai no alvo
			var q: Array = Pvfx.DADOS[item[0]]
			onde.x += (1.0 if not e_inimigo else -1.0) * (float(q[0]) - float(q[7])) * float(item[1]) * 0.8
		var e := fx(item[0], onde, float(item[1]))
		if item[0] in DIRECIONAIS and not e_inimigo:
			# a folha vai para a direita; os heróis atacam para a esquerda
			e.flip_h = true
			e.offset.x = -e.offset.x
		if item.size() > 3:
			e.modulate = item[3]


## Círculo de magia no chão, embaixo de quem lança (Ecos, Hora Marcada).
## Com `elemento`, o círculo vem na cor dele (Fogo laranja, Água azul...).
func circulo_magico(elemento := "") -> void:
	var cor: Color = DadosBatalha.COR_ELEMENTO.get(elemento, Color.WHITE)
	var nome := "magic-circle-cinza" if DadosBatalha.COR_ELEMENTO.has(elemento) else "magic-circle"
	var c := fx(nome, global_position + Vector2(0, 8), clampf(altura_corpo() / 45.0, 2.4, 4.0), cor.lightened(0.15))
	c.z_index = 1


## Aviso de golpe grande: anel no chão de cada alvo e "!" vermelho em cima de quem vai atacar.
func avisar_golpe(alvos: Array) -> void:
	for a in alvos:
		fx("aoe-circle-warn", a.global_position + Vector2(0, 6), 2.6).z_index = 1
	var topo := ponto_mira() + Vector2(0, -150) if ficha.get("pendurado", false) else global_position + Vector2(0, -altura_corpo() - 30)
	var ex := fx("danger-exclamation", topo, 2.6)
	ex.z_index = 60
	var base_fogo := ponto_mira() + Vector2(0, 130) if ficha.get("pendurado", false) else global_position
	var fogo := fx("enrage-flare", base_fogo, clampf(altura_corpo() / 70.0, 1.6, 3.0), Color(1, 1, 1, 0.8))
	fogo.z_index = 1
	fogo.duracao = 2.0   # em laço: some sozinho


## Estados com efeito em volta do corpo (queimadura, lentidão, escudo...).
func _atualizar_auras() -> void:
	for chave in AURA:
		var quer: bool
		if chave == "atordoado":
			quer = vivo and extra.get("atordoado", false)
		elif chave == "gelo":
			quer = vivo and int(extra.get("gelo", 0)) > 0
		else:
			quer = vivo and estados.has(chave)
		if chave == "analisado" and estados.has("marcado"):
			quer = false
		var tem: bool = _auras.has(chave) and is_instance_valid(_auras[chave])
		if quer and not tem:
			var d: Array = AURA[chave]
			var e := Pvfx.new()
			e.efeito = d[0]
			e.modulate = Color(1, 1, 1, d[2])
			e.z_index = 2
			add_child(e)
			var alt := altura_corpo()
			var q: Array = Pvfx.DADOS[d[0]]
			match d[1]:
				"pe" when ficha.get("pendurado", false):
					e.position = ponto_mira() - global_position + Vector2(0, 90)
					e.scale = Vector2.ONE * 3.0
				"pe":
					e.position = Vector2(0, 4)
					e.scale = Vector2.ONE * clampf(alt * 1.05 / float(q[1]), 1.6, 4.0)
				"meio":
					e.position = ponto_mira() - global_position
					e.scale = Vector2.ONE * clampf(alt * 0.8 / float(q[1]), 1.6, 3.5)
				"cabeca":
					e.position = Vector2(0, -alt - 10)
					e.scale = Vector2.ONE * 2.4
			_auras[chave] = e
		elif tem and not quer:
			_auras[chave].queue_free()
			_auras.erase(chave)


## Lança uma magia que voa até `destino` (reta ou em arco, como granada).
func lancar(destino: Vector2, elemento: String, arco := false, nome := "") -> void:
	if nome == "":
		nome = PROJETIL.get(elemento, "arcane-bolt-flight")
	var origem := ponto_mira() + Vector2(-40 if not e_inimigo else 40, 0)
	var duracao := 0.45 if not arco else 0.6
	var bola := fx(nome, origem, 2.8)
	bola.offset = Vector2.ZERO
	var apontar := func(dir: Vector2) -> void:
		if is_instance_valid(bola):
			bola.rotation = dir.angle()
			bola.flip_v = dir.x < 0.0
	apontar.call(destino - origem)
	# rastro: cópias que vão sumindo atrás da bola
	var rastro := func() -> void:
		if is_instance_valid(bola):
			var r := fx(nome, bola.global_position, 2.2, Color(1, 1, 1, 0.45))
			r.offset = Vector2.ZERO
			r.rotation = bola.rotation
			r.flip_v = bola.flip_v
			r.z_index = 44
			var tr := r.create_tween()
			tr.tween_property(r, "modulate:a", 0.0, 0.2)
			tr.tween_callback(r.queue_free)
	var ticker := create_tween().set_loops(int(duracao / 0.05))
	ticker.tween_callback(rastro)
	ticker.tween_interval(0.05)
	var t := create_tween()
	if arco:
		t.tween_method(func(f: float) -> void:
			if is_instance_valid(bola):
				var p := origem.lerp(destino, f) + Vector2(0, -sin(f * PI) * 160.0)
				apontar.call(p - bola.global_position)
				bola.global_position = p, 0.0, 1.0, duracao)
	else:
		t.tween_property(bola, "global_position", destino, duracao)
	await t.finished
	ticker.kill()
	if is_instance_valid(bola):
		bola.queue_free()


## Raio de luz caindo do céu em `destino`.
func raio_de_luz(destino: Vector2, largura := 34.0) -> void:
	var feixe := Line2D.new()
	feixe.points = PackedVector2Array([destino + Vector2(0, -760), destino + Vector2(0, 20)])
	feixe.width = 0.0
	feixe.default_color = Color(1.0, 0.95, 0.6, 0.85)
	feixe.z_index = 44
	var miolo := Line2D.new()
	miolo.points = feixe.points
	miolo.width = 0.0
	miolo.default_color = Color(1, 1, 1, 0.95)
	miolo.z_index = 45
	var mat := CanvasItemMaterial.new()
	mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	feixe.material = mat
	get_parent().add_child(feixe)
	get_parent().add_child(miolo)
	var t := create_tween().set_parallel()
	t.tween_property(feixe, "width", largura, 0.12)
	t.tween_property(miolo, "width", largura * 0.35, 0.12)
	t.chain().tween_interval(0.18)
	t.chain().tween_property(feixe, "width", 0.0, 0.25)
	t.parallel().tween_property(miolo, "width", 0.0, 0.25)
	t.chain().tween_callback(feixe.queue_free)
	t.chain().tween_callback(miolo.queue_free)
	fx("holy-nova", destino, 1.8 if largura < 50.0 else 2.6)
	await get_tree().create_timer(0.3).timeout


## Faísca de golpe físico no ponto de mira.
func faisca(elemento := "", critico := false) -> void:
	if critico:
		fx("crit-hit", ponto_mira(), 2.6)
	elif elemento == "" or not IMPACTO.has(elemento):
		fx("hit-spark", ponto_mira(), 2.4)
	else:
		fx("hit-spark", ponto_mira(), 2.0)
		fx("magic-hit", ponto_mira(), 3.0, DadosBatalha.COR_ELEMENTO.get(elemento, Color.WHITE).lightened(0.2))


## Efeito de um golpe de técnica no alvo. Com `elemento`, usa a animação do elemento
## (`grande`: a versão dos Ecos); sem ele, a bola de energia da cor.
func efeito_em(pos: Vector2, cor: Color, elemento := "", grande := false) -> void:
	if IMPACTO.has(elemento):
		Som.efeito_elemento(elemento)
		var nome: String = (IMPACTO_ECO if grande else IMPACTO)[elemento]
		var onde := _pe_de(pos) if nome in NO_CHAO else pos
		var escala := 2.6 if not grande else 3.2
		if nome == "air-burst" or nome == "wind-blade":
			# o vento sai do lado de quem lança
			var e := fx(nome, pos + Vector2(60 if not e_inimigo else -60, 0), escala)
			e.flip_h = not e_inimigo
			e.offset.x = -e.offset.x if e.flip_h else e.offset.x
		else:
			fx(nome, onde, escala)
		await get_tree().create_timer(0.35).timeout
		return
	var bola := Polygon2D.new()
	var pontos := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pontos.append(Vector2(cos(a), sin(a)) * 34.0)
	bola.polygon = pontos
	bola.color = cor
	bola.global_position = pos
	bola.scale = Vector2.ONE * 0.2
	get_parent().add_child(bola)
	var t := create_tween().set_parallel()
	t.tween_property(bola, "scale", Vector2.ONE * 1.6, 0.3)
	t.tween_property(bola, "modulate:a", 0.0, 0.35)
	await t.finished
	bola.queue_free()


func animar_dano(valor: int, critico := false, cor := Color.WHITE) -> void:
	numero(str(valor) + ("!" if critico else ""), cor if valor > 0 else Color("9fffb0"), critico)
	if ficha.has("q_dano") and not (defendendo and ficha.has("q_defesa")):
		sprite.frame = int(ficha["q_dano"])
	extra["piscando"] = true
	sprite.modulate = Color(1.6, 0.5, 0.5)
	var t := create_tween()
	for i in 3:
		t.tween_property(sprite, "position:x", 8.0, 0.04)
		t.tween_property(sprite, "position:x", -8.0, 0.04)
	t.tween_property(sprite, "position:x", 0.0, 0.04)
	await t.finished
	sprite.modulate = Color.WHITE
	extra["piscando"] = false
	if vivo:
		sprite.frame = quadro_descanso()


func animar_queda() -> void:
	if e_inimigo and ficha.get("pendurado", false):
		await _queda_pendurado()
		caiu.emit()
		return
	var t := create_tween().set_parallel()
	if e_inimigo:
		if ficha.get("mecanico", false):
			fx("mech-explosion", global_position + Vector2(0, 6), clampf(altura_corpo() / 55.0, 2.2, 5.0))
			Som.efeito("explosao", -2.0)
		else:
			fx("death-poof", ponto_mira(), clampf(altura_corpo() / 40.0, 2.5, 5.0))
		for i in 3:
			t.chain().tween_property(self, "modulate:a", 0.2, 0.07)
			t.chain().tween_property(self, "modulate:a", 1.0, 0.07)
		t.chain().tween_property(self, "modulate:a", 0.0, 0.35)
	else:
		sprite.frame = int(ficha.get("q_dano", 0))
		t.tween_property(sprite, "rotation_degrees", 80.0, 0.3)
		t.tween_property(sprite, "modulate", Color(0.6, 0.6, 0.7), 0.3)
	await t.finished
	caiu.emit()


## Inimigo que recua: voa para trás e volta no turno seguinte dele.
func recuar(sim: bool) -> void:
	extra["recuado"] = sim
	var destino := _base + (Vector2(-90, -30) if sim else Vector2.ZERO)
	var t := create_tween()
	t.tween_property(self, "position", destino, 0.3).set_trans(Tween.TRANS_QUAD)
	await t.finished


func animar_levantar() -> void:
	sprite.rotation_degrees = 0.0
	sprite.frame = int(ficha.get("q_parado", 0))
	sprite.modulate = Color.WHITE


## Número que sobe e some (dano, cura, "Errou").
func numero(texto: String, cor := Color.WHITE, grande := false) -> void:
	var l := Label.new()
	l.text = texto
	l.add_theme_font_size_override("font_size", 40 if grande else 32)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	l.z_index = 50
	get_parent().add_child(l)
	l.global_position = ponto_mira() + Vector2(-20, -20)
	var t := l.create_tween().set_parallel()
	t.tween_property(l, "global_position:y", l.global_position.y - 60.0, 0.8)
	t.tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.6)
	t.chain().tween_callback(l.queue_free)


## Risco branco de golpe (os heróis ainda não têm pose de ataque).
func _corte(pos: Vector2) -> void:
	var linha := Line2D.new()
	linha.width = 10.0
	linha.default_color = Color(1, 1, 1, 0.95)
	linha.add_point(pos + Vector2(-50, -50))
	linha.add_point(pos + Vector2(50, 50))
	linha.z_index = 40
	get_parent().add_child(linha)
	var t := linha.create_tween()
	t.tween_property(linha, "modulate:a", 0.0, 0.25)
	t.tween_callback(linha.queue_free)



# ------------------------------------------------------------------ pendurado (Sentinela)
# Técnicas do vídeo de referência (19/12): pose de antecipação antes do golpe,
# rastro que mostra o alcance, pausa curta no impacto, clarão e faíscas, tranco na tela.

func queda() -> float:
	return float(ficha.get("queda", 0.0))


## Ângulo do balanço parado (pêndulo lento nas correntes longas).
func _balanco(t: float) -> float:
	return sin(t * 1.3) * 2.0


func _criar_correntes() -> void:
	if not ficha.has("correntes") or not ficha.has("corrente") or not ResourceLoader.exists(ficha["corrente"]):
		return
	var elo: Texture2D = load(ficha["corrente"])
	_suporte = Node2D.new()
	add_child(_suporte)
	move_child(_suporte, 0)   # atrás do corpo
	var maximo := 0
	for lista in ficha["correntes"]:
		maximo = maxi(maximo, (lista as Array).size())
	for i in maximo:
		var s := Sprite2D.new()
		s.texture = elo
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		s.region_enabled = true
		s.centered = false
		s.scale = sprite.scale
		_suporte.add_child(s)
		_correntes.append(s)
	_ajustar_correntes()


## Põe cada corrente no ponto onde ela encosta no quadro atual, do pivô (fora da tela) até o corpo.
## Cada ponto é um x (a corrente termina na linha "corrente_linha" + 4) ou [x, y do anel]
## (a corrente entra 2 linhas no anel).
func _ajustar_correntes() -> void:
	_quadro_correntes = sprite.frame
	var listas: Array = ficha["correntes"]
	var lista: Array = listas[mini(sprite.frame, listas.size() - 1)]
	var elo := _correntes[0].texture
	var alto := float(elo.get_height())
	var largura := float(elo.get_width())
	var esc := sprite.scale.x
	var meia := float(sprite.texture.get_width()) / float(sprite.hframes) / 2.0
	for i in _correntes.size():
		var s := _correntes[i]
		s.visible = i < lista.size()
		if not s.visible:
			continue
		var x: float
		var fim: float
		if lista[i] is Array:
			x = float(lista[i][0])
			fim = float(lista[i][1]) + 2.0
		else:
			x = float(lista[i])
			fim = float(ficha.get("corrente_linha", 8)) + 4.0
		# elos inteiros até passar bem do topo da tela, mesmo balançando
		var n := int(ceil((queda() + fim * esc + 160.0) / (alto * esc)))
		s.region_rect = Rect2(0, 0, largura, n * alto)
		s.position = Vector2((x - meia - largura / 2.0) * esc, queda() + (fim - n * alto) * esc)


## Um ponto da folha (em pixels do quadro) na tela, já com o balanço.
func ponto_folha(p: Vector2) -> Vector2:
	var meia := float(sprite.texture.get_width()) / float(sprite.hframes) / 2.0
	return to_global(sprite.position + (p - Vector2(meia, 0)) * sprite.scale)


func ponta_lamina() -> Vector2:
	if ficha.has("q_antecipa") and sprite.frame == int(ficha["q_antecipa"]) and ficha.has("ponta_lamina_antes"):
		return ponto_folha(ficha["ponta_lamina_antes"])
	return ponto_folha(ficha.get("ponta_lamina", Vector2(200, 140)))


## Recua o corpo (antecipação): dá tempo de ver o golpe vindo.
func antecipar_pendulo(graus: float, segundos: float, quadro := -1) -> void:
	extra["golpeando"] = true
	if quadro >= 0:
		sprite.frame = quadro
	var t := create_tween()
	t.tween_property(self, "rotation_degrees", graus, segundos).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	# treme um pouco no fim da puxada, como quem segura o peso
	t.tween_property(sprite, "position:x", 3.0, 0.04)
	t.tween_property(sprite, "position:x", -3.0, 0.04)
	t.tween_property(sprite, "position:x", 0.0, 0.04)
	await t.finished


## Balanço rápido na direção dos heróis.
func balancar_pendulo(graus: float, segundos: float, quadro := -1) -> void:
	if quadro >= 0:
		sprite.frame = quadro
	var t := create_tween()
	t.tween_property(self, "rotation_degrees", graus, segundos).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await t.finished


## Volta a balançar sozinho, com o vaivém de um pêndulo que perde força.
func soltar_pendulo() -> void:
	var dur := 0.9
	var t := create_tween()
	t.tween_property(self, "rotation_degrees", _balanco(_tempo + dur), dur).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await t.finished
	extra["golpeando"] = false
	if vivo:
		sprite.frame = quadro_descanso()


## Brilho na ponta da lâmina antes do golpe.
func brilho_lamina() -> void:
	var p := ponta_lamina()
	fx("hit-spark", p, 1.4, Color(1.0, 0.95, 0.7))
	var estrela := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 8:
		var r := 22.0 if i % 2 == 0 else 4.0
		var a := TAU * i / 8.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	estrela.polygon = pts
	estrela.color = Color(1, 1, 0.85)
	estrela.z_index = 46
	get_parent().add_child(estrela)
	estrela.global_position = p
	estrela.scale = Vector2.ONE * 0.2
	var t := estrela.create_tween().set_parallel()
	t.tween_property(estrela, "scale", Vector2.ONE * 1.3, 0.12)
	t.tween_property(estrela, "rotation", 0.8, 0.3)
	t.chain().tween_property(estrela, "modulate:a", 0.0, 0.15)
	t.chain().tween_callback(estrela.queue_free)


## Meia-lua de luz que sai da lâmina e voa até o alvo, deixando rastro (mostra o alcance do golpe).
func onda_lamina(destino: Vector2) -> void:
	var origem := ponta_lamina()
	var lua := _meia_lua()
	get_parent().add_child(lua)
	lua.global_position = origem
	lua.rotation = (destino - origem).angle()
	lua.scale = Vector2.ONE * 0.7
	var rastro := func() -> void:
		if is_instance_valid(lua):
			var c := _meia_lua()
			c.color.a = 0.45
			get_parent().add_child(c)
			c.global_transform = lua.global_transform
			var tr := c.create_tween()
			tr.tween_property(c, "modulate:a", 0.0, 0.18)
			tr.tween_callback(c.queue_free)
	var dur := clampf(origem.distance_to(destino) / 1900.0, 0.18, 0.4)
	var ticker := create_tween().set_loops(int(dur / 0.03) + 1)
	ticker.tween_callback(rastro)
	ticker.tween_interval(0.03)
	var t := create_tween().set_parallel()
	t.tween_property(lua, "global_position", destino, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(lua, "scale", Vector2.ONE * 1.25, dur)
	await t.finished
	ticker.kill()
	lua.queue_free()


func _meia_lua() -> Polygon2D:
	var p := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 13:
		var a := lerpf(-1.25, 1.25, i / 12.0)
		pts.append(Vector2(cos(a), sin(a)) * 46.0)
	for i in 13:
		var a := lerpf(1.1, -1.1, i / 12.0)
		pts.append(Vector2(cos(a) * 30.0 - 6.0, sin(a) * 38.0))
	p.polygon = pts
	p.color = Color(1.0, 0.93, 0.62, 0.95)
	p.z_index = 44
	return p


## Clarão branco no alvo no instante do impacto.
func clarao(segundos := 0.08) -> void:
	if sprite == null:
		return
	extra["piscando"] = true
	sprite.modulate = Color(3.0, 3.0, 3.0)
	await get_tree().create_timer(segundos).timeout
	sprite.modulate = Color.WHITE
	extra["piscando"] = false


## O olho roxo junta luz antes do raio.
func carregar_olho(segundos := 0.5) -> void:
	extra["golpeando"] = true
	if ficha.has("q_olho"):
		sprite.frame = int(ficha["q_olho"])
	var olho := ponto_folha(ficha.get("olho", Vector2(108, 65)))
	var bola := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 16:
		var a := TAU * i / 16.0
		pts.append(Vector2(cos(a), sin(a)) * 18.0)
	bola.polygon = pts
	bola.color = Color(1.0, 0.85, 1.0, 0.9)
	bola.z_index = 46
	get_parent().add_child(bola)
	bola.global_position = olho
	bola.scale = Vector2.ONE * 0.1
	fx("holy-cast", olho, 1.8, Color(1, 0.8, 1))
	var t := create_tween().set_parallel()
	t.tween_property(bola, "scale", Vector2.ONE * 1.4, segundos).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
	# o corpo vibra enquanto carrega
	var v := create_tween().set_loops(int(segundos / 0.06))
	v.tween_property(sprite, "position:x", 2.5, 0.03)
	v.tween_property(sprite, "position:x", -2.5, 0.03)
	await t.finished
	v.kill()
	sprite.position.x = 0.0
	var fim := bola.create_tween()
	fim.tween_property(bola, "modulate:a", 0.0, 0.15)
	fim.tween_callback(bola.queue_free)


## Badalada: ondas de som saindo do sino.
func ondas_sino() -> void:
	var centro := ponto_mira()
	fx("boss-roar-wave", centro, 3.2, Color(1, 0.9, 0.5))
	for i in 3:
		var o := fx("shockwave-ring", centro + Vector2(0, 60), 3.0 + i * 1.2, Color(1, 0.88, 0.45, 0.9 - i * 0.2))
		o.z_index = 1
		await get_tree().create_timer(0.12).timeout


## Derrotada: as correntes arrebentam e o sino despenca.
func _queda_pendurado() -> void:
	extra["golpeando"] = true
	Som.efeito("explosao", -2.0)
	for s in _correntes:
		if s.visible:
			fx("hit-spark", s.global_position + Vector2(0, queda() * 0.9), 2.2)
	if _suporte:
		var c := _suporte.create_tween()
		c.tween_property(_suporte, "modulate:a", 0.0, 0.25)
	var t := create_tween().set_parallel()
	t.tween_property(sprite, "position:y", sprite.position.y + 90.0, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	t.tween_property(self, "rotation_degrees", -6.0, 0.4)
	await t.finished
	fx("ground-slam", ponto_mira() + Vector2(0, 170), 3.4)
	fx("death-poof", ponto_mira() + Vector2(0, 60), 4.0)
	var f := create_tween()
	for i in 3:
		f.tween_property(self, "modulate:a", 0.2, 0.07)
		f.tween_property(self, "modulate:a", 1.0, 0.07)
	f.tween_property(self, "modulate:a", 0.0, 0.35)
	await f.finished
