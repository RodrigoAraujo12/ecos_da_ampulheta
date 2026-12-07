class_name DadosBatalha
extends RefCounted
## TODOS OS NÚMEROS DA BATALHA FICAM AQUI. Mude à vontade para equilibrar o jogo.
## Valores tirados do documento "Ecos da Ampulheta: mecânicas de batalha".

# ------------------------------------------------------------------ elementos
## Roda: cada elemento vence o PRÓXIMO da lista (o último vence o primeiro).
## Fogo > Vento > Terra > Raio > Água > Fogo.  Luz e Sombra ficam fora da roda:
## são fortes uma contra a outra e neutras contra o resto.
const RODA := ["Fogo", "Vento", "Terra", "Raio", "Água"]

const COR_ELEMENTO := {
	"Fogo": Color("ff7a3d"), "Vento": Color("8fe3a0"), "Terra": Color("c8a060"),
	"Raio": Color("ffe14d"), "Água": Color("4db8ff"), "Luz": Color("fff3b0"),
	"Sombra": Color("9a6bff"), "": Color("8a8a9a"),
}


## true se o elemento `a` vence o elemento `b`.
static func vence(a: String, b: String) -> bool:
	if a == "Luz" and b == "Sombra":
		return true
	if a == "Sombra" and b == "Luz":
		return true
	var i := RODA.find(a)
	var j := RODA.find(b)
	if i < 0 or j < 0:
		return false
	return (i + 1) % RODA.size() == j


## Multiplicador de elemento de um golpe contra um alvo.
static func mult_elemento(elemento_golpe: String, elemento_alvo: String) -> float:
	if elemento_golpe == "" or elemento_alvo == "":
		return 1.0
	if vence(elemento_golpe, elemento_alvo):
		return 1.5
	if elemento_golpe == elemento_alvo and RODA.has(elemento_golpe):
		return 0.5
	return 1.0


# ------------------------------------------------------------------ heróis
## Atributos no nível 1. `arma` = poder da arma (soma na Força para dar o Ataque).
## `cresce` = quanto cada atributo sobe por nível.
const HEROIS := {
	"ren": {
		"nome": "Ren", "elemento": "Luz",
		"pv": 80, "pm": 12, "forca": 10, "magia": 8, "defesa": 8, "resistencia": 7,
		"velocidade": 12, "sorte": 8, "arma": 8, "precisao": 95, "evasao": 5,
		"cresce": {"pv": 9, "pm": 2, "forca": 1.2, "magia": 0.8, "defesa": 1.0, "resistencia": 0.8, "velocidade": 0.15, "sorte": 0.3},
		"tecnicas": ["corte_de_corda", "lampejo"],
		"folha": "res://assets/personagens/ren_pose_batalha.png",
	},
	"lara": {
		"nome": "Iara", "elemento": "Fogo",
		"pv": 70, "pm": 16, "forca": 7, "magia": 12, "defesa": 6, "resistencia": 9,
		"velocidade": 10, "sorte": 7, "arma": 6, "precisao": 92, "evasao": 6,
		"cresce": {"pv": 7, "pm": 3, "forca": 0.8, "magia": 1.4, "defesa": 0.7, "resistencia": 1.0, "velocidade": 0.15, "sorte": 0.3},
		"tecnicas": ["arpao_em_chamas", "granada_de_vapor"],
		"folha": "res://assets/personagens/lara_pose_batalha.png",
	},
	"tobias": {
		"nome": "Tobias", "elemento": "Terra",
		"pv": 110, "pm": 8, "forca": 12, "magia": 4, "defesa": 14, "resistencia": 6,
		"velocidade": 8, "sorte": 5, "arma": 12, "precisao": 92, "evasao": 2,
		"cresce": {"pv": 12, "pm": 1, "forca": 1.0, "magia": 0.4, "defesa": 1.4, "resistencia": 0.8, "velocidade": 0.1, "sorte": 0.3},
		"tecnicas": ["golpe_de_raiz", "juramento", "muralha_de_musgo"],
		"folha": "res://assets/personagens/tobias_pose_batalha.png",
		# quadro maior que o dos outros (guarda, ataque, dano); arte chibi de 07/12
		"quadro": Vector2(317, 158), "pes": Vector2(158.5, 158),
		# a espada é longa: para o golpe mais longe do alvo
		"alcance": 200.0,
	},
}

## Folha de batalha dos heróis: 3 quadros de 180 x 116 (parado, ataque, dano),
## olhando para a ESQUERDA, com os pés no ponto (96, 116) de cada quadro.
## Um herói com quadro de outro tamanho diz isso na ficha ("quadro" e "pes"), como o Tobias.
const QUADRO_HEROI := Vector2(180, 116)
const PES_HEROI := Vector2(96, 116)

## Técnica do Eco de cada elemento (liberada com o campo todo de uma cor).
const ECO_DO_HEROI := {"ren": "meio_dia_eterno", "lara": "fornalha", "tobias": "bosque_ancestral"}

# ------------------------------------------------------------------ técnicas
## tipo: "fisico" (usa Ataque e Defesa) ou "magico" (usa Poder, Magia e Resistência)
## area: "unico", "linha" (o alvo e quem está atrás dele), "circulo" (o alvo e
##       quem está perto) ou "todos"
## atrasa: quanto tira da barra de tempo do alvo; estado: estado que pode causar
## tipo "suporte": não escolhe alvo; efeito "juramento" (golpes de um alvo só vão para
##       quem usou) ou "muralha" (+30% Defesa no grupo). turnos = quanto dura.
## nivel: nível mínimo para aparecer no menu
## visual (magias): "projetil" (voa reto até o alvo), "arco" (vai em parábola, como granada),
##       "raio" (cai do céu); sem visual = explode no alvo. Ecos têm efeito grande próprio.
const TECNICAS := {
	"corte_de_corda": {"nome": "Corte de Corda", "pm": 2, "tipo": "fisico", "mult": 1.3,
		"area": "unico", "elemento": "Luz", "atrasa": 15,
		"descricao": "Golpe de Luz que atrasa o alvo."},
	"lampejo": {"nome": "Lampejo", "pm": 3, "tipo": "magico", "poder": 13, "nivel": 3,
		"area": "unico", "elemento": "Luz", "visual": "raio",
		"descricao": "Um raio de luz cai do céu sobre o alvo."},
	"arpao_em_chamas": {"nome": "Arpão em Chamas", "pm": 3, "tipo": "magico", "poder": 14,
		"area": "linha", "elemento": "Fogo", "visual": "projetil",
		"descricao": "Fogo no alvo e em quem estiver atrás dele."},
	"granada_de_vapor": {"nome": "Granada de Vapor", "pm": 5, "tipo": "magico", "poder": 11,
		"area": "circulo", "elemento": "Fogo", "estado": "queimadura", "visual": "arco",
		"descricao": "Fogo em área e Queimadura."},
	"golpe_de_raiz": {"nome": "Golpe de Raiz", "pm": 3, "tipo": "fisico", "mult": 1.2,
		"area": "unico", "elemento": "Terra", "atrasa": 20,
		"descricao": "Raízes prendem o alvo e atrasam a barra dele."},
	"juramento": {"nome": "Juramento", "pm": 2, "tipo": "suporte", "efeito": "juramento", "turnos": 2,
		"descricao": "Por 2 turnos, golpes de um alvo só nos aliados vão para o Tobias."},
	"muralha_de_musgo": {"nome": "Muralha de Musgo", "pm": 5, "tipo": "suporte", "efeito": "muralha",
		"turnos": 3, "nivel": 6,
		"descricao": "+30% de Defesa no grupo por 3 turnos."},
	# Ecos (custam 0 PM, só aparecem com o campo todo do elemento do herói)
	"meio_dia_eterno": {"nome": "ECO: Meio-dia Eterno", "pm": 0, "tipo": "magico", "poder": 26,
		"area": "todos", "elemento": "Luz", "areia": 100, "eco": true,
		"descricao": "Luz em todos os inimigos e +1 carga de Areia."},
	"fornalha": {"nome": "ECO: Fornalha", "pm": 0, "tipo": "magico", "poder": 24,
		"area": "todos", "elemento": "Fogo", "estado": "queimadura", "eco": true,
		"descricao": "Fogo em todos e Queimadura."},
	"bosque_ancestral": {"nome": "ECO: Bosque Ancestral", "pm": 0, "tipo": "magico", "poder": 22,
		"area": "todos", "elemento": "Terra", "cura_grupo": 0.2, "eco": true,
		"descricao": "Terra em todos os inimigos e cura 20% do PV do grupo."},
}

# ------------------------------------------------------------------ inimigos
## folha: imagem de batalha (quadros lado a lado, olhando para a direita)
## itens: o que ele pode deixar ao cair, com a chance (1.0 = sempre), ex.: {"tonico": 0.3}
## quadros: quantos quadros a folha tem; q_parado / q_ataque / q_dano: qual quadro usar
## truque: comportamento especial (ver batalha.gd)
const INIMIGOS := {
	"encapuzado": {
		"nome": "Encapuzado", "elemento": "Sombra",
		"pv": 60, "pm": 0, "forca": 6, "magia": 4, "defesa": 6, "resistencia": 5,
		"velocidade": 9, "sorte": 3, "arma": 3, "precisao": 90, "evasao": 5,
		"xp": 12, "ouro": 15, "pt": 2, "itens": {"tonico": 0.3},
		"folha": "res://assets/monstros/encapuzado_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"gaivota": {
		"nome": "Gaivota-Ladra", "elemento": "Vento",
		"pv": 40, "pm": 0, "forca": 5, "magia": 2, "defesa": 3, "resistencia": 4,
		"velocidade": 14, "sorte": 6, "arma": 2, "precisao": 92, "evasao": 12,
		"xp": 8, "ouro": 10, "pt": 1, "itens": {"tonico": 0.2}, "truque": "ladra",
		"folha": "res://assets/monstros/gaivota_ladra_batalha.png", "quadros": 4,
		"q_parado": 0, "q_parado2": 1, "q_ataque": 2, "q_dano": 3, "escala": 1.6,
		"voa": true,
	},
	"caranguejo": {
		"nome": "Caranguejo-Relógio", "elemento": "Água",
		"pv": 55, "pm": 0, "forca": 7, "magia": 2, "defesa": 14, "resistencia": 6,
		"velocidade": 7, "sorte": 3, "arma": 3, "precisao": 90, "evasao": 3,
		"xp": 10, "ouro": 12, "pt": 2, "itens": {"eter": 0.15, "tonico": 0.2}, "truque": "carapaca",
		"folha": "res://assets/monstros/caranguejo_relogio_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"sentinela": {
		"nome": "Sentinela da Torre", "elemento": "Luz", "chefe": true,
		"pv": 320, "pm": 0, "forca": 7, "magia": 6, "defesa": 12, "resistencia": 10,
		"velocidade": 8, "sorte": 4, "arma": 4, "precisao": 95, "evasao": 0,
		"xp": 80, "ouro": 100, "pt": 10, "itens": {"tonico": 1.0, "eter": 1.0}, "truque": "badalada",
		"folha": "res://assets/monstros/sentinela_torre_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_badalada": 2, "q_dano": 3, "escala": 1.5,
		"pendurado": true,
	},
	# ---------------- Era das Coroas (Ato I, Parte 1)
	"vaerin": {
		"nome": "Batedor Vaerin", "elemento": "Vento",
		"pv": 55, "pm": 0, "forca": 8, "magia": 5, "defesa": 6, "resistencia": 6,
		"velocidade": 13, "sorte": 6, "arma": 4, "precisao": 94, "evasao": 10,
		"xp": 14, "ouro": 14, "pt": 2, "itens": {"tonico": 0.25}, "truque": "recua",
		"folha": "res://assets/monstros/vaerin_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"oco": {
		"nome": "Cavaleiro Oco", "elemento": "Terra",
		"pv": 90, "pm": 0, "forca": 10, "magia": 2, "defesa": 24, "resistencia": 8,
		"velocidade": 7, "sorte": 3, "arma": 6, "precisao": 90, "evasao": 0,
		"xp": 22, "ouro": 20, "pt": 3, "itens": {"eter": 0.2, "tonico": 0.2}, "truque": "armadura",
		"folha": "res://assets/monstros/oco_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"morcego": {
		"nome": "Morcego-Pêndulo", "elemento": "Sombra",
		"pv": 35, "pm": 0, "forca": 8, "magia": 3, "defesa": 4, "resistencia": 5,
		"velocidade": 12, "sorte": 5, "arma": 4, "precisao": 95, "evasao": 8,
		"xp": 9, "ouro": 8, "pt": 1, "itens": {"tonico": 0.2}, "truque": "balanco",
		"folha": "res://assets/monstros/morcego_batalha.png", "quadros": 6,
		"q_parado": 0, "q_ataque": 4, "q_dano": 5, "escala": 1.6, "voa": true,
		"q_voo": [0, 1, 2, 3],  # bate as asas parado no ar
	},
	"gargula": {
		"nome": "Gárgula de Vitral", "elemento": "Luz",
		"pv": 70, "pm": 0, "forca": 9, "magia": 6, "defesa": 40, "resistencia": 12,
		"velocidade": 8, "sorte": 3, "arma": 4, "precisao": 92, "evasao": 0,
		"xp": 16, "ouro": 18, "pt": 2, "itens": {"eter": 0.2}, "truque": "vidro",
		"folha": "res://assets/monstros/gargula_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"pendulo": {
		"nome": "Pêndulo Colossal", "elemento": "Terra", "chefe": true,
		"pv": 220, "pm": 0, "forca": 8, "magia": 4, "defesa": 14, "resistencia": 10,
		"velocidade": 7, "sorte": 3, "arma": 5, "precisao": 95, "evasao": 0,
		"xp": 60, "ouro": 40, "pt": 6, "itens": {"tonico": 1.0}, "truque": "varredura",
		"folha": "res://assets/monstros/pendulo_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_destruido": 3, "escala": 1.5,
	},
	"abade": {
		"nome": "Abade Morrow", "elemento": "Sombra", "chefe": true,
		"pv": 190, "pm": 0, "forca": 7, "magia": 11, "defesa": 9, "resistencia": 12,
		"velocidade": 10, "sorte": 5, "arma": 4, "precisao": 95, "evasao": 4,
		"xp": 150, "ouro": 120, "pt": 12, "itens": {"eter": 1.0, "tonico": 1.0}, "truque": "hora_marcada",
		"folha": "res://assets/monstros/abade_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
}

# ------------------------------------------------------------------ itens
const ITENS := {
	"tonico": {"nome": "Tônico", "cura_pv": 60, "descricao": "Cura 60 PV."},
	"eter": {"nome": "Éter", "cura_pm": 20, "descricao": "Recupera 20 PM."},
}
## Itens-chave (não aparecem no menu de batalha)
const ITENS_CHAVE := {
	"engrenagem_partida": {"nome": "Engrenagem Partida",
		"descricao": "Engrenagem do Pêndulo Colossal. Libera Areia > Atrasar."},
}

# ------------------------------------------------------------------ tela de vitória
## "Curar sem consumíveis": quanto do PV que falta volta de graça (1.0 = tudo).
## O PM não volta assim; para o PM, use Éter.
const CURA_SEM_CONSUMIVEIS := 1.0
## "Usar consumíveis": só usa um Tônico em quem perdeu pelo menos isto de PV,
## e um Éter em quem gastou pelo menos isto de PM.
const MINIMO_PARA_TONICO := 25
const MINIMO_PARA_ETER := 10
## Nomes curtos dos atributos na tela de vitória (na ordem em que aparecem).
const NOME_ATRIBUTO := {
	"pv": "PV", "pm": "PM", "forca": "Força", "magia": "Magia", "defesa": "Defesa",
	"resistencia": "Resist.", "velocidade": "Veloc.", "sorte": "Sorte",
}

# ------------------------------------------------------------------ Barra de Areia
const AREIA_MAX := 300        # 3 cargas de 100
const AREIA_POR_ACERTO := 8
const AREIA_FRAQUEZA := 15
const AREIA_CRITICO := 10


## XP para passar do nível n para o n+1.
static func xp_para_subir(nivel: int) -> int:
	return 20 * nivel * nivel


## Atributos de um herói num nível.
static func ficha_heroi(id: String, nivel: int) -> Dictionary:
	var base: Dictionary = HEROIS[id].duplicate(true)
	var cresce: Dictionary = base["cresce"]
	for chave in cresce.keys():
		base[chave] = int(round(float(base[chave]) + float(cresce[chave]) * (nivel - 1)))
	base["velocidade"] = mini(int(base["velocidade"]), 16)
	base["nivel"] = nivel
	return base
