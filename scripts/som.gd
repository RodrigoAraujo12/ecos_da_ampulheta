extends Node
## Autoload "Som": música de fundo e efeitos sonoros.
##
## Música:  Som.musica("vila")      troca com fade (não reinicia se já estiver tocando)
##          Som.parar_musica()
##          Som.guardar_musica() / Som.voltar_musica()   (a batalha usa para retomar de onde parou)
## Efeitos: Som.efeito("golpe")      toca um efeito curto ("golpe" sorteia golpe1..3)
##
## Cada cenário toca a música da tabela MUSICA_DO_CENARIO, ou a do campo `musica` do cenário.
## Créditos e licenças em CREDITOS.md.

const PASTA_MUSICA := "res://assets/audio/musica/"
const PASTA_SFX := "res://assets/audio/sfx/"

## nome -> [arquivo, segundo onde o loop recomeça (fim da introdução)]
const MUSICAS := {
	"titulo": ["tema_abertura.ogg", 0.0],   # "Arrival at the Emerald Shore" (Gemini/Lyria), a mesma do vídeo de abertura
	"vila": ["vila.ogg", 0.0],
	"mundo": ["mundo.ogg", 0.0],
	"floresta": ["floresta.ogg", 0.0],
	"tempo": ["tempo.ogg", 0.0],
	"ninar": ["ninar.ogg", 64.962104],
	"batalha": ["batalha.ogg", 2.526313],
	"chefe": ["chefe.ogg", 10.714292],
	"vilao": ["vilao.ogg", 0.333333],
	"vitoria": ["vitoria.ogg", 2.285729],
	# Parte 2 (Gemini/Lyria, 11/12): "Above the Leaf Line", "Crown of Painted Leaves",
	# "The Pier Above the Clouds", "A Thousand Year Twilight"
	"floresta_ninhos": ["floresta_ninhos.ogg", 28.999887],
	"ninho_mae": ["ninho_mae.ogg", 8.043243],
	"cais": ["cais_entre_horas.ogg", 15.201769],
	"futuro": ["futuro_parado.ogg", 31.505986],
	# Chefes (Gemini/Lyria, 11/12): "Awakening the Colossus", "Talons in the Wind",
	# "Abbot's Pendulum", "The Pendulum Guardian"
	"chefe_guardiao": ["chefe_guardiao.ogg", 14.547166],
	"chefe_hoela": ["chefe_hoela.ogg", 12.942154],
	"chefe_abade": ["chefe_abade.ogg", 8.099274],
	"chefe_sentinela": ["chefe_sentinela.ogg", 20.383696],
}

## Música de cada cenário (nome do arquivo .tscn sem extensão). "" = silêncio.
const MUSICA_DO_CENARIO := {
	"passagem_farol": "mundo",
	"farol_interior": "ninar",
	"farol_topo": "ninar",
	"praca_mare_alta": "vila",
	"vale_cachoeiras": "floresta",
	"vila_arvores": "floresta",
	"ruinas_oeste": "tempo",
	"campos_moinho": "mundo",
	"planalto_real": "mundo",
	"castelo_trono": "vila",
	"catedral_nave": "tempo",
	"serra_rachada": "mundo",
	"caverna_lava": "tempo",
	"torre_interior": "tempo",
	"torre_sino": "tempo",
	"coroas_mare_alta": "vila",
	"coroas_ponte": "mundo",
	"coroas_planalto": "mundo",
	"coroas_nave": "tempo",
	"coroas_sinos": "tempo",
	"coroas_cripta": "tempo",
	"coroas_floresta": "floresta_ninhos",
	"coroas_ninho_mae": "ninho_mae",
	"cais_entre_horas": "cais",
	"futuro_mare_alta": "futuro",
	"futuro_domo": "futuro",
	"futuro_torre": "futuro",
	"futuro_porto": "futuro",
	"futuro_deposito": "futuro",
}

## Volume em dB (0 = original). Ajuste aqui se a música estiver alta ou baixa.
## A tela de configurações (F1) abaixa a partir destes valores.
const BASE_MUSICA := -9.0
const BASE_EFEITOS := -3.0
var volume_musica := BASE_MUSICA
var volume_efeitos := BASE_EFEITOS

const DURACAO_FADE := 0.8
const CANAIS_EFEITO := 8

var tocando := ""
var _player: AudioStreamPlayer
var _tween: Tween
var _canais: Array[AudioStreamPlayer] = []
var _proximo_canal := 0
var _cache := {}
var _guardada := ""
var _guardada_pos := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # continua tocando com o jogo pausado (batalha)
	_player = AudioStreamPlayer.new()
	_player.volume_db = volume_musica
	add_child(_player)
	for i in CANAIS_EFEITO:
		var p := AudioStreamPlayer.new()
		p.volume_db = volume_efeitos
		add_child(p)
		_canais.append(p)


## Volume das configurações, de 0 a 100 (%). 0 = mudo.
func aplicar_volumes(musica_pct: int, efeitos_pct: int) -> void:
	volume_musica = _pct_para_db(BASE_MUSICA, musica_pct)
	volume_efeitos = _pct_para_db(BASE_EFEITOS, efeitos_pct)
	if _player and (_tween == null or not _tween.is_running()):
		_player.volume_db = volume_musica


func _pct_para_db(base: float, pct: int) -> float:
	if pct <= 0:
		return -80.0
	return base + linear_to_db(float(pct) / 100.0)


## Troca a música com fade. `do_inicio` = começa do 0 mesmo se for a mesma.
func musica(nome: String, do_inicio := false, a_partir_de := 0.0) -> void:
	if nome == tocando and not do_inicio and (_player.playing or (_tween and _tween.is_running())):
		return   # já tocando (ou começando a tocar): não reinicia
	if nome == "":
		parar_musica()
		return
	if not MUSICAS.has(nome):
		push_warning("Som: música desconhecida '%s'" % nome)
		return
	tocando = nome
	var stream := _carregar_musica(nome)
	if _tween:
		_tween.kill()
	_tween = create_tween()
	if _player.playing:
		_tween.tween_property(_player, "volume_db", -40.0, DURACAO_FADE * 0.5)
	_tween.tween_callback(func():
		_player.stream = stream
		_player.volume_db = -40.0
		_player.play(a_partir_de))
	_tween.tween_property(_player, "volume_db", volume_musica, DURACAO_FADE)


func parar_musica(fade := DURACAO_FADE) -> void:
	tocando = ""
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", -40.0, fade)
	_tween.tween_callback(_player.stop)


## Guarda a música atual (e o ponto onde está) para voltar depois, ex.: depois da batalha.
func guardar_musica() -> void:
	if tocando in ["batalha", "chefe", "vitoria"] or tocando.begins_with("chefe_"):
		return   # já está numa batalha: mantém a música do mapa guardada
	_guardada = tocando
	_guardada_pos = _player.get_playback_position() if _player.playing else 0.0


func voltar_musica() -> void:
	if _guardada != "":
		musica(_guardada, true, _guardada_pos)
	_guardada = ""


## Música do cenário que acabou de carregar (chamado pelo cenario.gd).
func musica_do_cenario(caminho_cena: String, forcada := "") -> void:
	var nome := forcada
	if nome == "":
		var chave := caminho_cena.get_file().get_basename()
		if not MUSICA_DO_CENARIO.has(chave):
			return   # cenário fora da tabela: mantém a música que estava
		nome = MUSICA_DO_CENARIO[chave]
	musica(nome)


## Toca um efeito curto. Se existir nome1, nome2..., sorteia um deles.
## `variar` muda um pouco o tom para não soar sempre igual.
func efeito(nome: String, volume := 0.0, variar := 0.08) -> void:
	var stream := _carregar_efeito(nome)
	if stream == null:
		return
	var p := _canais[_proximo_canal]
	_proximo_canal = (_proximo_canal + 1) % _canais.size()
	p.stream = stream
	p.volume_db = volume_efeitos + volume
	p.pitch_scale = randf_range(1.0 - variar, 1.0 + variar)
	p.play()


## Som do impacto de uma magia de cada elemento (magia_fogo, magia_raio...).
## Sem elemento (ou sem som para ele), não toca nada.
const SOM_ELEMENTO := {
	"Fogo": "magia_fogo", "Água": "magia_agua", "Vento": "magia_vento",
	"Terra": "magia_terra", "Luz": "magia_luz", "Sombra": "magia_sombra",
	"Raio": "magia_raio",
}


func efeito_elemento(elemento: String, volume := -2.0) -> void:
	if SOM_ELEMENTO.has(elemento):
		efeito(SOM_ELEMENTO[elemento], volume)


func _carregar_musica(nome: String) -> AudioStream:
	var dados: Array = MUSICAS[nome]
	var stream := load(PASTA_MUSICA + String(dados[0])) as AudioStreamOggVorbis
	stream = stream.duplicate()
	stream.loop = true
	stream.loop_offset = float(dados[1])
	return stream


func _carregar_efeito(nome: String) -> AudioStream:
	if not _cache.has(nome):
		var lista: Array = []
		# <nome>.ogg sozinho vale mais que as variações numeradas (<nome>1, <nome>2...)
		if ResourceLoader.exists(PASTA_SFX + nome + ".ogg"):
			lista.append(load(PASTA_SFX + nome + ".ogg"))
		var i := 1
		while lista.is_empty() and ResourceLoader.exists(PASTA_SFX + "%s%d.ogg" % [nome, i]):
			lista.append(load(PASTA_SFX + "%s%d.ogg" % [nome, i]))
			i += 1
		_cache[nome] = lista
	var l: Array = _cache[nome]
	if l.is_empty():
		push_warning("Som: efeito desconhecido '%s'" % nome)
		return null
	return l.pick_random()
