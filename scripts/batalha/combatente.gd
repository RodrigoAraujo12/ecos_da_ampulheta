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
		rotation_degrees = sin(_tempo * 1.6) * 3.0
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
		return global_position + Vector2(0, 190)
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
		destino = alvo.global_position + Vector2(200, 330)  # embaixo do chefe pendurado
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
	var fogo := fx("enrage-flare", global_position, clampf(altura_corpo() / 70.0, 1.6, 3.0), Color(1, 1, 1, 0.8))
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
