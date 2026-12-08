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
	return m


# ------------------------------------------------------------------ animações

## Avança até perto do alvo (para um golpe corpo a corpo).
func avancar(alvo: Combatente) -> void:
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


## Efeito visual de cada elemento (folhas de assets/efeitos/, Free Pixel Effects, CC0).
const EFEITO_MAGIA := {
	"Fogo": "fx_fogo", "Luz": "fx_luz", "Terra": "fx_terra",
	"Sombra": "fx_sombra", "Água": "fx_agua", "Vento": "fx_vento",
}
## Folhas antigas (Free Pixel Effects), usadas se a nova não existir.
const EFEITO_MAGIA_ANTIGO := {
	"Fogo": "explosion-fire-64-a", "Luz": "magic-holy-48", "Terra": "explosion-gold-48",
	"Sombra": "magic-arcane-64", "Água": "explosion-frost-64", "Vento": "magic-ice-48",
}
const FAISCA := {
	"Luz": "hit-spark-white-32", "Terra": "hit-spark-48",
	"Fogo": "hit-spark-fire-48", "Sombra": "hit-spark-arcane-32", "Água": "hit-spark-frost-32",
	"Vento": "hit-spark-white-32",
}


## Sprite que voa até o alvo em cada elemento.
const PROJETIL := {
	"Fogo": "magic-fire-48", "Luz": "magic-holy-48", "Terra": "explosion-gold-48",
	"Sombra": "magic-arcane-48", "Água": "magic-ice-48", "Vento": "magic-ice-48",
}


## Lança uma magia que voa até `destino` (reta ou em arco, como granada).
func lancar(destino: Vector2, elemento: String, arco := false) -> void:
	var nome: String = PROJETIL.get(elemento, "magic-arcane-48")
	var origem := ponto_mira() + Vector2(-40 if not e_inimigo else 40, 0)
	var duracao := 0.45 if not arco else 0.6
	var bola := EfeitoVisual.tocar(get_parent(), nome, origem, 3.2, Color.WHITE, 16.0)
	if bola == null:
		return
	bola.laco = 3
	bola.flip_h = not e_inimigo
	# rastro: cópias menores que vão sumindo atrás da bola
	var rastro := func() -> void:
		if is_instance_valid(bola):
			var r := EfeitoVisual.tocar(get_parent(), nome, bola.global_position, 2.2, Color(1, 1, 1, 0.5), 16.0)
			if r:
				r.laco = 3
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
				bola.global_position = origem.lerp(destino, f) + Vector2(0, -sin(f * PI) * 160.0), 0.0, 1.0, duracao)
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
	EfeitoVisual.tocar(get_parent(), "fx_luz", destino, EfeitoVisual.escala_para("fx_luz", 150.0), Color.WHITE, 18.0)
	await get_tree().create_timer(0.3).timeout


## Faísca de golpe físico no ponto de mira.
func faisca(elemento := "", critico := false) -> void:
	var nome: String = FAISCA.get(elemento, "hit-spark-48")
	if critico:
		EfeitoVisual.tocar_ou(get_parent(), "fx_critico", nome, ponto_mira(), 150.0)
	elif elemento == "" or not FAISCA.has(elemento):
		EfeitoVisual.tocar_ou(get_parent(), "fx_golpe", nome, ponto_mira(), 110.0)
	else:
		EfeitoVisual.tocar(get_parent(), nome, ponto_mira(), EfeitoVisual.escala_para(nome, 110.0))


## Efeito de um golpe de técnica no alvo. Com `elemento`, usa a animação do elemento;
## sem ele, a bola de energia da cor.
func efeito_em(pos: Vector2, cor: Color, elemento := "") -> void:
	if EFEITO_MAGIA.has(elemento):
		Som.efeito_elemento(elemento)
		var nome: String = EFEITO_MAGIA[elemento]
		if EfeitoVisual.lado(nome) <= 0.0:
			nome = EFEITO_MAGIA_ANTIGO[elemento]
		EfeitoVisual.tocar(get_parent(), nome, pos, EfeitoVisual.escala_para(nome, 230.0))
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
