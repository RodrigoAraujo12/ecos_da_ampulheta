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
		"tecnicas": ["corte_de_corda"],
		"folha": "res://assets/personagens/ren_pose_batalha.png",
	},
	"lara": {
		"nome": "Lara", "elemento": "Fogo",
		"pv": 70, "pm": 16, "forca": 7, "magia": 12, "defesa": 6, "resistencia": 9,
		"velocidade": 10, "sorte": 7, "arma": 6, "precisao": 92, "evasao": 6,
		"cresce": {"pv": 7, "pm": 3, "forca": 0.8, "magia": 1.4, "defesa": 0.7, "resistencia": 1.0, "velocidade": 0.15, "sorte": 0.3},
		"tecnicas": ["arpao_em_chamas", "granada_de_vapor"],
		"folha": "res://assets/personagens/lara_pose_batalha.png",
	},
}

## Folha de batalha dos heróis: 3 quadros de 180 x 116 (parado, ataque, dano),
## olhando para a ESQUERDA, com os pés no ponto (96, 116) de cada quadro.
const QUADRO_HEROI := Vector2(180, 116)
const PES_HEROI := Vector2(96, 116)

## Técnica do Eco de cada elemento (liberada com o campo todo de uma cor).
const ECO_DO_HEROI := {"ren": "meio_dia_eterno", "lara": "fornalha"}

# ------------------------------------------------------------------ técnicas
## tipo: "fisico" (usa Ataque e Defesa) ou "magico" (usa Poder, Magia e Resistência)
## area: "unico", "linha" (o alvo e quem está atrás dele), "circulo" (o alvo e
##       quem está perto) ou "todos"
## atrasa: quanto tira da barra de tempo do alvo; estado: estado que pode causar
const TECNICAS := {
	"corte_de_corda": {"nome": "Corte de Corda", "pm": 2, "tipo": "fisico", "mult": 1.3,
		"area": "unico", "elemento": "Luz", "atrasa": 15,
		"descricao": "Golpe de Luz que atrasa o alvo."},
	"arpao_em_chamas": {"nome": "Arpão em Chamas", "pm": 3, "tipo": "magico", "poder": 14,
		"area": "linha", "elemento": "Fogo",
		"descricao": "Fogo no alvo e em quem estiver atrás dele."},
	"granada_de_vapor": {"nome": "Granada de Vapor", "pm": 5, "tipo": "magico", "poder": 11,
		"area": "circulo", "elemento": "Fogo", "estado": "queimadura",
		"descricao": "Fogo em área e Queimadura."},
	# Ecos (custam 0 PM, só aparecem com o campo todo do elemento do herói)
	"meio_dia_eterno": {"nome": "ECO: Meio-dia Eterno", "pm": 0, "tipo": "magico", "poder": 26,
		"area": "todos", "elemento": "Luz", "areia": 100, "eco": true,
		"descricao": "Luz em todos os inimigos e +1 carga de Areia."},
	"fornalha": {"nome": "ECO: Fornalha", "pm": 0, "tipo": "magico", "poder": 24,
		"area": "todos", "elemento": "Fogo", "estado": "queimadura", "eco": true,
		"descricao": "Fogo em todos e Queimadura."},
}

# ------------------------------------------------------------------ inimigos
## folha: imagem de batalha (quadros lado a lado, olhando para a direita)
## quadros: quantos quadros a folha tem; q_parado / q_ataque / q_dano: qual quadro usar
## truque: comportamento especial (ver batalha.gd)
const INIMIGOS := {
	"encapuzado": {
		"nome": "Encapuzado", "elemento": "Sombra",
		"pv": 60, "pm": 0, "forca": 6, "magia": 4, "defesa": 6, "resistencia": 5,
		"velocidade": 9, "sorte": 3, "arma": 3, "precisao": 90, "evasao": 5,
		"xp": 12, "ouro": 15, "pt": 2,
		"folha": "res://assets/monstros/encapuzado_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"gaivota": {
		"nome": "Gaivota-Ladra", "elemento": "Vento",
		"pv": 40, "pm": 0, "forca": 5, "magia": 2, "defesa": 3, "resistencia": 4,
		"velocidade": 14, "sorte": 6, "arma": 2, "precisao": 92, "evasao": 12,
		"xp": 8, "ouro": 10, "pt": 1, "truque": "ladra",
		"folha": "res://assets/monstros/gaivota_ladra_batalha.png", "quadros": 4,
		"q_parado": 0, "q_parado2": 1, "q_ataque": 2, "q_dano": 3, "escala": 1.6,
		"voa": true,
	},
	"caranguejo": {
		"nome": "Caranguejo-Relógio", "elemento": "Água",
		"pv": 55, "pm": 0, "forca": 7, "magia": 2, "defesa": 14, "resistencia": 6,
		"velocidade": 7, "sorte": 3, "arma": 3, "precisao": 90, "evasao": 3,
		"xp": 10, "ouro": 12, "pt": 2, "truque": "carapaca",
		"folha": "res://assets/monstros/caranguejo_relogio_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"sentinela": {
		"nome": "Sentinela da Torre", "elemento": "Luz", "chefe": true,
		"pv": 320, "pm": 0, "forca": 7, "magia": 6, "defesa": 12, "resistencia": 10,
		"velocidade": 8, "sorte": 4, "arma": 4, "precisao": 95, "evasao": 0,
		"xp": 80, "ouro": 100, "pt": 10, "truque": "badalada",
		"folha": "res://assets/monstros/sentinela_torre_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_badalada": 2, "q_dano": 3, "escala": 1.5,
		"pendurado": true,
	},
}

# ------------------------------------------------------------------ itens
const ITENS := {
	"tonico": {"nome": "Tônico", "cura_pv": 60, "descricao": "Cura 60 PV."},
	"eter": {"nome": "Éter", "cura_pm": 20, "descricao": "Recupera 20 PM."},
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
