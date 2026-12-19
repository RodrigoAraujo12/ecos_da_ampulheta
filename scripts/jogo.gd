extends Node
## Autoload "Jogo": fica vivo o jogo inteiro.
## Cuida dos controles, da troca de cenários, do escurecer/clarear da tela,
## dos avisos na tela e das flags da história.

const DURACAO_FADE := 0.35

const ARQUIVO_SAVE := "user://save.json"
const CENA_INICIAL := "res://cenas/cenarios/farol_interior.tscn"
const GRUPO_INICIAL := {
	"ren": {"nivel": 1, "xp": 0, "pv": -1, "pm": -1},
	"lara": {"nivel": 1, "xp": 0, "pv": -1, "pm": -1},
	"tobias": {"nivel": 4, "xp": 0, "pv": -1, "pm": -1},  # entra no Ato I já no nível 4
	"kiro": {"nivel": 5, "xp": 0, "pv": -1, "pm": -1},    # acorda no Domo (Ato I, Parte 2) no nível 5
	"hoela": {"nivel": 8, "xp": 0, "pv": -1, "pm": -1},   # só convidada (luta contra o Abade no Ninho-Mãe)
}
const ITENS_INICIAIS := {"tonico": 3, "eter": 1, "luvas_de_couro": 1}
## O que cada herói começa usando (partes: arma, armadura, capacete, acessorio; "" = nada).
const EQUIP_INICIAL := {
	"ren": {"arma": "chave_de_corda", "armadura": "colete_de_oficina", "capacete": "", "acessorio": ""},
	"lara": {"arma": "arpao_mecanico", "armadura": "jaqueta_de_lona", "capacete": "", "acessorio": ""},
	"tobias": {"arma": "montante_musgoso", "armadura": "armadura_de_musgo", "capacete": "", "acessorio": ""},
	"kiro": {"arma": "braco_canhao", "armadura": "carcaca_k7", "capacete": "", "acessorio": ""},
}
const ARQUIVO_CONFIG := "user://config.cfg"
const CONFIG_PADRAO := {"musica": 80, "efeitos": 80, "brilho": 100, "tela_cheia": false}

var proximo_spawn := ""      # nome do Marker2D onde o jogador aparece na próxima cena
var posicao_ao_carregar := Vector2.INF  # ao carregar um save: onde o jogador aparece
var em_transicao := false    # true enquanto a tela está trocando (jogador não anda)
var flags := {}              # marcos da história, ex.: flags["estrada_moinhos_livre"] = true

# grupo e inventário (pv/pm = -1 significa "cheio")
var grupo := GRUPO_INICIAL.duplicate(true)
var itens := ITENS_INICIAIS.duplicate(true)
var ouro := 0
var equipamento := EQUIP_INICIAL.duplicate(true)   # {heroi: {parte: id do equipamento}}
var cristais_equipados := {}                       # {heroi: [id do cristal ou ""]} (ver DadosBatalha.CRISTAIS)
var ativos: Array = []                             # quem luta ao lado do Ren (até 2 ids; ver equipe_ativa)
var tempo_jogo := 0.0                              # segundos jogados (aparece no menu da tecla I)
## Relógio do dia (0 a 24). Anda com o tempo de jogo; o Clima dos cenários externos segue ele
## (manhã, dia, tarde, noite). Descansar numa fogueira passa direto para a noite.
var hora := 8.0
## Quantos minutos reais dura um dia inteiro do jogo (24 = 1 minuto real por hora).
const MINUTOS_POR_DIA := 24.0
const HORA_INICIAL := 8.0
var menu_aberto := false
var _sem_encontros_ate := 0

## TRAPAÇAS (atalhos de teste, valem só enquanto o jogo está aberto):
## F2 = "rapido" (jogo 2x mais rápido), F3 = "furtivo" (monstros do mapa não veem o Ren),
## F4 = "invencivel" (heróis não tomam dano; PM, Areia e itens infinitos).
var trapacas := {"rapido": false, "furtivo": false, "invencivel": false}
## CONFIGURAÇÕES (F1 ou "Configurações" no título). Gravadas em user://config.cfg.
var config := CONFIG_PADRAO.duplicate()
var config_aberta := false

var _tela_config: TelaConfig
var _brilho: ColorRect
var _indicador: Label

var _tela_preta: ColorRect
var _clarao: ColorRect
var _aviso: Label
var _tween_aviso: Tween
var _titulo: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS  # continua funcionando com o jogo pausado (batalha)
	_registrar_controles()
	_criar_tela_preta()
	_criar_aviso()
	_criar_titulo()
	_criar_brilho()
	_criar_indicador()
	_carregar_config()


func _process(delta: float) -> void:
	# tempo de jogo: conta em tempo real (sem a trapaça 2x) enquanto há um jogador no mapa ou em luta
	if get_tree().get_first_node_in_group("jogador"):
		tempo_jogo += delta / maxf(Engine.time_scale, 0.01)
		# o relógio do dia só anda no mapa (parado em luta, menu e diálogo)
		if not get_tree().paused and not Dialogo.ocupado():
			hora = fmod(hora + delta * 24.0 / (MINUTOS_POR_DIA * 60.0), 24.0)
	if Input.is_action_just_pressed("menu") and pode_abrir_menu():
		abrir_menu()


## O menu (tecla I) só abre andando no mapa: sem luta, diálogo, troca de tela ou outra janela.
func pode_abrir_menu() -> bool:
	return mapa_livre() and not menu_aberto and not get_tree().paused \
		and get_tree().get_first_node_in_group("jogador") != null


func abrir_menu() -> void:
	menu_aberto = true
	get_tree().paused = true
	var antes := equipe_ativa()
	var tela := TelaMenu.new()
	add_child(tela)
	await tela.fechou
	tela.queue_free()
	get_tree().paused = false
	if equipe_ativa() != antes:
		atualizar_seguidores()   # o grupo mudou (menu > Grupo)
	await get_tree().process_frame
	await get_tree().process_frame
	menu_aberto = false


## LOJA: abre a loja ou o ferreiro `id` (ver DadosBatalha.LOJAS). Pausa o jogo enquanto aberta.
func abrir_loja(id: String) -> void:
	if menu_aberto or not DadosBatalha.LOJAS.has(id):
		return
	menu_aberto = true
	get_tree().paused = true
	var tela := TelaLoja.new()
	tela.loja = id
	add_child(tela)
	await tela.fechou
	tela.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	menu_aberto = false


## Peças que o herói está usando (cria com as iniciais se faltar, ex.: save antigo).
func equipamento_de(id: String) -> Dictionary:
	if not equipamento.has(id):
		equipamento[id] = EQUIP_INICIAL.get(id, {"arma": "", "armadura": "", "capacete": "", "acessorio": ""}).duplicate()
	return equipamento[id]


## Troca a peça de uma parte: a antiga volta para a bolsa e a nova sai dela.
## `novo` = "" tira a peça. Depois ajusta PV/PM se o máximo diminuiu.
func equipar(id: String, parte: String, novo: String) -> void:
	var pecas := equipamento_de(id)
	var antigo: String = pecas.get(parte, "")
	if antigo == novo:
		return
	if antigo != "":
		itens[antigo] = int(itens.get(antigo, 0)) + 1
	if novo != "":
		itens[novo] = int(itens.get(novo, 0)) - 1
		if int(itens[novo]) <= 0:
			itens.erase(novo)
	pecas[parte] = novo
	var d := dados_heroi(id)
	var ficha := DadosBatalha.ficha_heroi(id, int(d.get("nivel", 1)))
	if int(d.get("pv", -1)) > int(ficha["pv"]):
		d["pv"] = -1
	if int(d.get("pm", -1)) > int(ficha["pm"]):
		d["pm"] = -1


## Cristais equipados do herói, com uma vaga por posição (o nível define quantas; "" = vazia).
func cristais_de(id: String, nivel := -1) -> Array:
	if nivel < 0:
		nivel = int(dados_heroi(id).get("nivel", 1))
	var lista: Array = cristais_equipados.get(id, [])
	while lista.size() < DadosBatalha.vagas_cristal(nivel):
		lista.append("")
	cristais_equipados[id] = lista
	return lista


## Põe um cristal numa vaga: o que estava lá volta para a bolsa e o novo sai dela. "" esvazia.
func equipar_cristal(id: String, vaga: int, novo: String) -> void:
	var lista := cristais_de(id)
	if vaga < 0 or vaga >= lista.size():
		return
	var antigo: String = lista[vaga]
	if antigo == novo:
		return
	if antigo != "":
		itens[antigo] = int(itens.get(antigo, 0)) + 1
	if novo != "":
		itens[novo] = int(itens.get(novo, 0)) - 1
		if int(itens[novo]) <= 0:
			itens.erase(novo)
	lista[vaga] = novo


func _input(event: InputEvent) -> void:
	var tecla := event as InputEventKey
	if tecla == null or not tecla.pressed or tecla.echo:
		return
	match tecla.physical_keycode:
		KEY_F1:
			get_viewport().set_input_as_handled()
			if _tela_config:
				_tela_config._fechar()
			else:
				abrir_configuracoes()
		KEY_F2:
			alternar_trapaca("rapido")
		KEY_F3:
			alternar_trapaca("furtivo")
		KEY_F4:
			alternar_trapaca("invencivel")
		KEY_F5:
			get_viewport().set_input_as_handled()
			abrir_teste()


## Menu de teste (F5): pula para um ponto da história. Ver TelaTeste.
func abrir_teste() -> void:
	# não abre em luta (o jogo fica pausado), diálogo ou outra janela
	if config_aberta or menu_aberto or get_tree().paused or Dialogo.ocupado():
		return
	config_aberta = true
	get_tree().paused = true
	var tela := TelaTeste.new()
	add_child(tela)
	var escolha: int = await tela.fechou
	tela.queue_free()
	get_tree().paused = false
	await get_tree().process_frame
	await get_tree().process_frame
	config_aberta = false
	if escolha >= 0:
		TelaTeste.aplicar(escolha)


# ======================================================================= trapaças

const NOMES_TRAPACA := {
	"rapido": "Velocidade 2x",
	"furtivo": "Monstros não veem o Ren",
	"invencivel": "Sem dano e recursos infinitos",
}


func alternar_trapaca(nome: String) -> void:
	trapacas[nome] = not trapacas[nome]
	_aplicar_trapacas()
	Som.efeito("confirmar" if trapacas[nome] else "cursor", -4.0, 0.0)
	mostrar_aviso("%s: %s" % [NOMES_TRAPACA[nome], "ligado" if trapacas[nome] else "desligado"])


func _aplicar_trapacas() -> void:
	Engine.time_scale = 2.0 if trapacas["rapido"] else 1.0
	var partes := []
	if trapacas["rapido"]:
		partes.append("2x")
	if trapacas["furtivo"]:
		partes.append("FURTIVO")
	if trapacas["invencivel"]:
		partes.append("INVENCÍVEL")
	_indicador.text = "  ·  ".join(partes)


## true se os monstros do mapa podem andar (não há tela trocando nem diálogo).
func mapa_livre() -> bool:
	return not em_transicao and not Dialogo.ocupado() and not config_aberta and not menu_aberto


# ======================================================================= configurações

func abrir_configuracoes() -> void:
	if config_aberta:
		return
	config_aberta = true
	var estava_pausado := get_tree().paused
	get_tree().paused = true
	var tela := TelaConfig.new()
	_tela_config = tela
	add_child(tela)
	await tela.fechou
	_tela_config = null
	tela.queue_free()
	salvar_config()
	get_tree().paused = estava_pausado
	# espera a tecla que fechou a tela ser solta, para ela não valer no jogo
	await get_tree().process_frame
	await get_tree().process_frame
	config_aberta = false


func aplicar_config() -> void:
	Som.aplicar_volumes(int(config["musica"]), int(config["efeitos"]))
	var b := float(config["brilho"]) / 100.0
	_brilho.visible = not is_equal_approx(b, 1.0)
	(_brilho.material as ShaderMaterial).set_shader_parameter("brilho", b)
	if DisplayServer.get_name() != "headless":
		var modo := DisplayServer.WINDOW_MODE_FULLSCREEN if config["tela_cheia"] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != modo:
			DisplayServer.window_set_mode(modo)


func salvar_config() -> void:
	var cf := ConfigFile.new()
	for chave in config:
		cf.set_value("config", chave, config[chave])
	cf.save(ARQUIVO_CONFIG)


func _carregar_config() -> void:
	var cf := ConfigFile.new()
	if cf.load(ARQUIVO_CONFIG) == OK:
		for chave in CONFIG_PADRAO:
			config[chave] = cf.get_value("config", chave, CONFIG_PADRAO[chave])
	aplicar_config()


## NOVO JOGO: zera a história, o grupo e os itens e começa no Farol.
func novo_jogo() -> void:
	flags = {}
	grupo = GRUPO_INICIAL.duplicate(true)
	itens = ITENS_INICIAIS.duplicate(true)
	ouro = 0
	equipamento = EQUIP_INICIAL.duplicate(true)
	cristais_equipados = {}
	ativos = []
	tempo_jogo = 0.0
	hora = HORA_INICIAL
	posicao_ao_carregar = Vector2.INF
	trocar_cenario(CENA_INICIAL, "inicio")


## true se existe um jogo salvo.
func tem_save() -> bool:
	return FileAccess.file_exists(ARQUIVO_SAVE)


## SALVAR: grava o cenário, a posição do jogador, as flags, o grupo, os itens e o ouro
## em user://save.json (no Windows: %APPDATA%\Godot\app_userdata\EcosDaAmpulheta).
## Retorna true se deu certo.
func salvar() -> bool:
	var cena := get_tree().current_scene
	if cena == null or cena.scene_file_path == "":
		return false
	var jogador := get_tree().get_first_node_in_group("jogador") as Node2D
	var dados := {
		"versao": 1,
		"cena": cena.scene_file_path,
		"lugar": str(cena.get("nome_cenario")) if cena.get("nome_cenario") else "",
		"posicao": [jogador.global_position.x, jogador.global_position.y] if jogador else [],
		"flags": flags,
		"grupo": grupo,
		"itens": itens,
		"ouro": ouro,
		"equipamento": equipamento,
		"cristais": cristais_equipados,
		"ativos": ativos,
		"tempo": int(tempo_jogo),
		"hora": hora,
		"quando": Time.get_datetime_string_from_system(false, true),
	}
	var arquivo := FileAccess.open(ARQUIVO_SAVE, FileAccess.WRITE)
	if arquivo == null:
		return false
	arquivo.store_string(JSON.stringify(dados, "\t"))
	return true


## Lê o save sem carregar (para mostrar o lugar e a data na tela de título).
func ler_save() -> Dictionary:
	if not tem_save():
		return {}
	var dados = JSON.parse_string(FileAccess.get_file_as_string(ARQUIVO_SAVE))
	return dados if dados is Dictionary else {}


## CARREGAR: restaura tudo e abre o cenário salvo. Retorna false se não há save válido.
func carregar() -> bool:
	var dados := ler_save()
	if dados.is_empty() or not ResourceLoader.exists(str(dados.get("cena", ""))):
		return false
	flags = dados.get("flags", {})
	# o JSON devolve números como float: volta para int
	grupo = {}
	var grupo_salvo: Dictionary = dados.get("grupo", GRUPO_INICIAL)
	for id in grupo_salvo:
		grupo[id] = {}
		for chave in grupo_salvo[id]:
			grupo[id][chave] = int(grupo_salvo[id][chave])
	itens = {}
	var itens_salvos: Dictionary = dados.get("itens", ITENS_INICIAIS)
	for id in itens_salvos:
		itens[id] = int(itens_salvos[id])
	ouro = int(dados.get("ouro", 0))
	# save antigo (antes do menu de 07/12) não tem equipamento: começa com o inicial
	equipamento = EQUIP_INICIAL.duplicate(true)
	var equip_salvo = dados.get("equipamento", {})
	if equip_salvo is Dictionary:
		for id in equip_salvo:
			equipamento[id] = {}
			for parte in equip_salvo[id]:
				equipamento[id][parte] = str(equip_salvo[id][parte])
	cristais_equipados = {}
	var cristais_salvos = dados.get("cristais", {})
	if cristais_salvos is Dictionary:
		for id in cristais_salvos:
			cristais_equipados[id] = []
			for c in cristais_salvos[id]:
				cristais_equipados[id].append(str(c))
	ativos = []
	for id in dados.get("ativos", []):
		ativos.append(str(id))
	tempo_jogo = float(dados.get("tempo", 0))
	hora = float(dados.get("hora", HORA_INICIAL))
	var p = dados.get("posicao", [])
	posicao_ao_carregar = Vector2(p[0], p[1]) if p is Array and p.size() == 2 else Vector2.INF
	trocar_cenario(dados["cena"], "")
	return true


## Troca para outro cenário com fade. `spawn` é o nome do ponto de chegada.
func trocar_cenario(caminho_cena: String, spawn: String) -> void:
	if em_transicao:
		return
	em_transicao = true
	proximo_spawn = spawn
	var t := create_tween()
	t.tween_property(_tela_preta, "modulate:a", 1.0, DURACAO_FADE)
	await t.finished
	get_tree().change_scene_to_file(caminho_cena)


## Chamado pelo cenário quando termina de carregar: clareia a tela.
func mostrar_cena() -> void:
	var t := create_tween()
	t.tween_property(_tela_preta, "modulate:a", 0.0, DURACAO_FADE)
	await t.finished
	em_transicao = false


## Mostra um texto curto no rodapé da tela por alguns segundos.
func mostrar_aviso(texto: String) -> void:
	_aviso.text = texto
	if _tween_aviso:
		_tween_aviso.kill()
	_aviso.modulate.a = 1.0
	_tween_aviso = create_tween()
	_tween_aviso.tween_interval(1.8)
	_tween_aviso.tween_property(_aviso, "modulate:a", 0.0, 0.5)


## BATALHA: troca para a tela de batalha e só retorna quando ela acaba.
## `inimigos`: lista de ids de dados_batalha.gd, ex.: ["encapuzado", "gaivota"].
## `opcoes`: "convidados" (heróis que lutam sem estar na equipe, ex.: ["lara"]),
##           "sem_fuga" (não deixa fugir), "historia" (barras começam em 0).
## Retorna "vitoria", "derrota" ou "fuga". Na derrota o cenário recomeça.
## Uso: var resultado = await Jogo.batalha(["caranguejo"])
func batalha(inimigos: Array, opcoes := {}) -> String:
	em_transicao = true
	# foto do cenário sem os personagens, para o fundo da batalha
	var mundo := get_tree().current_scene.get_node_or_null("Mundo") as CanvasItem
	var frente := get_tree().current_scene.get_node_or_null("Frente") as CanvasItem
	if mundo:
		mundo.visible = false
	if frente:
		frente.visible = false
	await RenderingServer.frame_post_draw
	var foto := ImageTexture.create_from_image(get_viewport().get_texture().get_image())
	if mundo:
		mundo.visible = true
	if frente:
		frente.visible = true
	Som.guardar_musica()
	Som.efeito("sacar")
	for i in 2:
		await piscar(Color.WHITE, 0.12)
	get_tree().paused = true
	var b := Batalha.new()
	get_tree().root.add_child(b)
	b.iniciar(inimigos, opcoes, foto)
	await clarear()
	var resultado: String = await b.terminou
	b.queue_free()
	get_tree().paused = false
	_sem_encontros_ate = Time.get_ticks_msec() + 1500
	if resultado == "derrota":
		for id in grupo.keys():
			grupo[id]["pv"] = -1
			grupo[id]["pm"] = -1
		em_transicao = false
		var cena := get_tree().current_scene.scene_file_path
		trocar_cenario(cena, proximo_spawn if proximo_spawn != "" else "inicio")
		return resultado
	Som.voltar_musica()
	await clarear()
	em_transicao = false
	return resultado


## true quando um inimigo do mapa pode começar uma batalha agora.
func pode_encontrar() -> bool:
	return mapa_livre() and not trapacas["furtivo"] and Time.get_ticks_msec() > _sem_encontros_ate


## Quem pode entrar para a equipe, na ordem em que aparecem (o Ren é sempre o líder).
const MEMBROS := ["lara", "tobias", "kiro"]


## Heróis que entram na batalha: o grupo ativo (no máximo 3, ver equipe_ativa) e os
## convidados. Convidado que não cabe toma o lugar do último da fila, menos a Rainha Hoela,
## que entra como 4ª (pedido do usuário, 13/12: na luta dela ficam 4).
func grupo_em_batalha(convidados: Array = []) -> Array:
	var ids := equipe_ativa()
	for c in convidados:
		if ids.has(c):
			continue
		if c != "hoela" and ids.size() >= DadosBatalha.MAX_GRUPO:
			for i in range(ids.size() - 1, 0, -1):
				if not convidados.has(ids[i]):
					ids.remove_at(i)
					break
		ids.append(c)
	return ids


## Membros que podem lutar agora (estão na equipe e não estão fora por causa da história).
func membros_disponiveis() -> Array:
	return MEMBROS.filter(func(id): return na_equipe(id))


## Quem já entrou para a equipe alguma vez (mesmo que esteja fora agora).
func membros_conhecidos() -> Array:
	return MEMBROS.filter(func(id): return flags.get(id + "_na_equipe", false))


## O grupo que luta: o Ren e mais 2 (DadosBatalha.MAX_GRUPO). A escolha do jogador fica em
## `ativos`; se alguém dele não está disponível (a história tirou), o próximo da reserva entra
## no lugar e fica. Quem sai assim volta depois pela reserva (menu I > Grupo).
func equipe_ativa() -> Array:
	var disp := membros_disponiveis()
	var vagas := DadosBatalha.MAX_GRUPO - 1
	var lista := []
	for id in ativos:
		if disp.has(id) and not lista.has(id) and lista.size() < vagas:
			lista.append(id)
	for id in disp:
		if not lista.has(id) and lista.size() < vagas:
			lista.append(id)
	var novo := lista.duplicate()
	for id in ativos:
		if not novo.has(id) and novo.size() < vagas:
			novo.append(id)
	ativos = novo
	return ["ren"] + lista


## Membros disponíveis que não estão no grupo ativo.
func reserva() -> Array:
	var ativa := equipe_ativa()
	return membros_disponiveis().filter(func(id): return not ativa.has(id))


## Troca quem está numa vaga do grupo (1 ou 2; a 0 é do Ren) por alguém da reserva.
func trocar_membro(vaga: int, novo: String) -> void:
	var ativa := equipe_ativa()
	var lista: Array = ativa.slice(1)
	var i := vaga - 1
	if i < 0 or not membros_disponiveis().has(novo):
		return
	if lista.has(novo):
		lista.erase(novo)
	if i < lista.size():
		lista[i] = novo
	else:
		lista.append(novo)
	ativos = lista
	equipe_ativa()


## Recria os seguidores do mapa depois de mudar o grupo.
func atualizar_seguidores() -> void:
	var cena := get_tree().current_scene
	if cena and cena.has_method("refazer_equipe"):
		cena.refazer_equipe()


## true se o herói está na equipe agora. `flags["fora_da_equipe"]` (lista de ids) tira alguém
## por um tempo, sem perder a flag de quem entrou (ex.: o Ren sozinho na prisão).
func na_equipe(id: String) -> bool:
	if id == "ren":
		return true
	if (flags.get("fora_da_equipe", []) as Array).has(id):
		return false
	return flags.get(id + "_na_equipe", false)


## Nível, XP, PV e PM guardados de um herói (cria com os valores iniciais se faltar,
## por exemplo num save antigo, de antes do herói existir).
func dados_heroi(id: String) -> Dictionary:
	if not grupo.has(id):
		grupo[id] = GRUPO_INICIAL.get(id, {"nivel": 1, "xp": 0, "pv": -1, "pm": -1}).duplicate()
	return grupo[id]


## Nome do período da hora atual: "manha", "dia", "tarde" ou "noite".
func periodo_do_dia() -> String:
	if hora >= 5.0 and hora < 8.0:
		return "manha"
	if hora >= 8.0 and hora < 16.0:
		return "dia"
	if hora >= 16.0 and hora < 19.0:
		return "tarde"
	return "noite"


func escurecer() -> void:
	var t := create_tween()
	t.tween_property(_tela_preta, "modulate:a", 1.0, DURACAO_FADE)
	await t.finished


func clarear() -> void:
	var t := create_tween()
	t.tween_property(_tela_preta, "modulate:a", 0.0, DURACAO_FADE)
	await t.finished


## BATALHA PROVISÓRIA (antiga, não é mais usada): enquanto o sistema de batalha não existe, encostar num
## inimigo pisca a tela, mostra o nome da luta e conta como vitória.
## Quando a batalha de verdade ficar pronta, só esta função muda.
## Uso: await Jogo.batalha_provisoria("Encapuzados da Ordem")
func batalha_provisoria(nome: String) -> void:
	em_transicao = true
	for i in 2:
		await piscar(Color.WHITE, 0.12)
	mostrar_aviso("Batalha: %s\n(sistema de batalha em construção: vitória automática)" % nome)
	await get_tree().create_timer(2.0).timeout
	em_transicao = false


## Cobre a tela com uma cor e some em seguida (relâmpago, Fenda, golpe...).
func piscar(cor: Color, duracao := 0.25) -> void:
	_clarao.color = cor
	var t := create_tween()
	t.tween_property(_clarao, "modulate:a", 1.0, duracao * 0.4)
	t.tween_property(_clarao, "modulate:a", 0.0, duracao * 0.6)
	await t.finished


## Texto grande no meio da tela (ex.: "Fim do Prólogo").
func mostrar_titulo(texto: String, segundos := 3.0) -> void:
	_titulo.text = texto
	var t := create_tween()
	t.tween_property(_titulo, "modulate:a", 1.0, 0.6)
	t.tween_interval(segundos)
	t.tween_property(_titulo, "modulate:a", 0.0, 0.8)
	await t.finished


func _criar_titulo() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 95
	add_child(camada)
	_titulo = Label.new()
	_titulo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titulo.add_theme_font_size_override("font_size", 56)
	_titulo.add_theme_color_override("font_color", Color("ffd85c"))
	_titulo.add_theme_color_override("font_outline_color", Color.BLACK)
	_titulo.add_theme_constant_override("outline_size", 12)
	_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titulo.modulate.a = 0.0
	camada.add_child(_titulo)


## Brilho: um retângulo por cima de tudo que multiplica as cores da tela.
func _criar_brilho() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 127
	add_child(camada)
	_brilho = ColorRect.new()
	_brilho.set_anchors_preset(Control.PRESET_FULL_RECT)
	_brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, filter_nearest;
uniform float brilho = 1.0;
void fragment() {
	vec3 c = texture(tela, SCREEN_UV).rgb * brilho;
	COLOR = vec4(c, 1.0);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_brilho.material = mat
	_brilho.visible = false
	camada.add_child(_brilho)


## Mostra no canto da tela quais trapaças estão ligadas.
func _criar_indicador() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 96
	add_child(camada)
	_indicador = Label.new()
	_indicador.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_indicador.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_indicador.offset_right = -14
	_indicador.offset_top = 8
	_indicador.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_indicador.add_theme_font_size_override("font_size", 16)
	_indicador.add_theme_color_override("font_color", Color("ffd85c"))
	_indicador.add_theme_color_override("font_outline_color", Color.BLACK)
	_indicador.add_theme_constant_override("outline_size", 6)
	_indicador.mouse_filter = Control.MOUSE_FILTER_IGNORE
	camada.add_child(_indicador)


func _criar_tela_preta() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 100
	add_child(camada)
	_tela_preta = ColorRect.new()
	_tela_preta.color = Color.BLACK
	_tela_preta.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela_preta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tela_preta.modulate.a = 0.0
	camada.add_child(_tela_preta)
	_clarao = ColorRect.new()
	_clarao.set_anchors_preset(Control.PRESET_FULL_RECT)
	_clarao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clarao.modulate.a = 0.0
	camada.add_child(_clarao)


func _criar_aviso() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 90
	add_child(camada)
	_aviso = Label.new()
	_aviso.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_aviso.offset_bottom = -40
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.add_theme_font_size_override("font_size", 28)
	_aviso.add_theme_color_override("font_outline_color", Color.BLACK)
	_aviso.add_theme_constant_override("outline_size", 8)
	_aviso.modulate.a = 0.0
	camada.add_child(_aviso)


## Teclado: setas ou WASD para andar, Z/Enter/Espaço para interagir, X/Esc para cancelar.
## Controle: direcional, analógico esquerdo, botões A e B.
func _registrar_controles() -> void:
	var teclas := {
		"mover_esquerda": [KEY_A, KEY_LEFT],
		"mover_direita": [KEY_D, KEY_RIGHT],
		"mover_cima": [KEY_W, KEY_UP],
		"mover_baixo": [KEY_S, KEY_DOWN],
		"interagir": [KEY_Z, KEY_ENTER, KEY_SPACE],
		"cancelar": [KEY_X, KEY_ESCAPE],
		"menu": [KEY_I, KEY_TAB],
	}
	var botoes := {
		"mover_esquerda": JOY_BUTTON_DPAD_LEFT,
		"mover_direita": JOY_BUTTON_DPAD_RIGHT,
		"mover_cima": JOY_BUTTON_DPAD_UP,
		"mover_baixo": JOY_BUTTON_DPAD_DOWN,
		"interagir": JOY_BUTTON_A,
		"cancelar": JOY_BUTTON_B,
		"menu": JOY_BUTTON_Y,
	}
	var eixos := {
		"mover_esquerda": [JOY_AXIS_LEFT_X, -1.0],
		"mover_direita": [JOY_AXIS_LEFT_X, 1.0],
		"mover_cima": [JOY_AXIS_LEFT_Y, -1.0],
		"mover_baixo": [JOY_AXIS_LEFT_Y, 1.0],
	}
	for acao: String in teclas:
		if not InputMap.has_action(acao):
			InputMap.add_action(acao)
		for tecla in teclas[acao]:
			var ev := InputEventKey.new()
			ev.physical_keycode = tecla
			InputMap.action_add_event(acao, ev)
		var bt := InputEventJoypadButton.new()
		bt.button_index = botoes[acao]
		InputMap.action_add_event(acao, bt)
		if eixos.has(acao):
			var mv := InputEventJoypadMotion.new()
			mv.axis = eixos[acao][0]
			mv.axis_value = eixos[acao][1]
			InputMap.action_add_event(acao, mv)
