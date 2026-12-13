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
		# quadro mais alto que o padrão: a chave erguida da pose de técnica passa da cabeça
		"quadro": Vector2(180, 140), "pes": Vector2(96, 140), "altura": 116,
	},
	"lara": {
		"nome": "Iara", "elemento": "Fogo",
		"pv": 70, "pm": 16, "forca": 7, "magia": 12, "defesa": 6, "resistencia": 9,
		"velocidade": 10, "sorte": 7, "arma": 6, "precisao": 92, "evasao": 6,
		"cresce": {"pv": 7, "pm": 3, "forca": 0.8, "magia": 1.4, "defesa": 0.7, "resistencia": 1.0, "velocidade": 0.15, "sorte": 0.3},
		"tecnicas": ["arpao_em_chamas", "granada_de_vapor"],
		"folha": "res://assets/personagens/lara_pose_batalha.png",
	},
	"kiro": {
		"nome": "Kiro", "elemento": "Raio",
		"pv": 75, "pm": 14, "forca": 8, "magia": 10, "defesa": 9, "resistencia": 8,
		"velocidade": 13, "sorte": 6, "arma": 7, "precisao": 96, "evasao": 6,
		"cresce": {"pv": 8, "pm": 2, "forca": 0.8, "magia": 1.1, "defesa": 0.8, "resistencia": 0.9, "velocidade": 0.2, "sorte": 0.3},
		"tecnicas": ["analise", "descarga", "corda_extra"],
		"fx_golpe": [["laser-impact", 2.2, "meio"]],   # soco do braço-canhão
		"fx_defesa": "energy-shield",
		"folha": "res://assets/personagens/kiro_pose_batalha.png",
	},
	"hoela": {
		"nome": "Rainha Hoela", "elemento": "Vento",
		"pv": 70, "pm": 20, "forca": 9, "magia": 11, "defesa": 9, "resistencia": 11,
		"velocidade": 12, "sorte": 7, "arma": 6, "precisao": 96, "evasao": 10,
		"cresce": {"pv": 7, "pm": 2, "forca": 0.8, "magia": 1.2, "defesa": 0.8, "resistencia": 1.0, "velocidade": 0.2, "sorte": 0.3},
		"tecnicas": ["vendaval", "pena_curativa"],
		"folha": "res://assets/personagens/hoela_pose_batalha.png",
	},
	"tobias": {
		"nome": "Tobias", "elemento": "Terra",
		"pv": 110, "pm": 8, "forca": 12, "magia": 4, "defesa": 14, "resistencia": 6,
		"velocidade": 8, "sorte": 5, "arma": 12, "precisao": 92, "evasao": 2,
		"cresce": {"pv": 12, "pm": 1, "forca": 1.0, "magia": 0.4, "defesa": 1.4, "resistencia": 0.8, "velocidade": 0.1, "sorte": 0.3},
		"tecnicas": ["golpe_de_raiz", "juramento", "muralha_de_musgo"],
		"fx_golpe": [["hammer-smash", 2.6, "meio"], ["shockwave-ring", 2.2, "chao"]],   # arma pesada
		"folha": "res://assets/personagens/tobias_pose_batalha.png",
		# quadro maior que o dos outros (guarda, ataque, dano, defesa, técnica);
		# 200 de altura por causa da espada erguida na pose de técnica
		"quadro": Vector2(317, 200), "pes": Vector2(158.5, 200), "altura": 158,
		# a espada é longa: para o golpe mais longe do alvo
		"alcance": 200.0,
	},
}

## Folha de batalha dos heróis: quadros de 180 x 116 (parado, ataque, dano e, se
## houver, defesa e técnica; o número de quadros sai da largura da folha),
## olhando para a ESQUERDA, com os pés no ponto (96, 116) de cada quadro.
## Um herói com quadro de outro tamanho diz isso na ficha ("quadro" e "pes"), como o Tobias.
const QUADRO_HEROI := Vector2(180, 116)
const PES_HEROI := Vector2(96, 116)

## Técnica do Eco de cada elemento (liberada com o campo todo de uma cor).
const ECO_DO_HEROI := {"ren": "meio_dia_eterno", "lara": "fornalha", "tobias": "bosque_ancestral", "kiro": "tempestade_de_arquivo"}

## O que a Análise do Kiro conta sobre o truque de cada inimigo.
const DICA_TRUQUE := {
	"ladra": "Rouba Tônicos. Derrote antes que fuja.",
	"carapaca": "Fecha a carapaça e triplica a Defesa por um turno.",
	"badalada": "Conta até a Badalada. Golpes perto do 12 travam o ponteiro.",
	"recua": "Recua depois de levar dano. Só magia alcança.",
	"armadura": "Armadura grossa. Fogo derrete as juntas.",
	"balanco": "Mergulha a cada 2 turnos. Defenda no MERGULHO.",
	"vidro": "Vidro: 3 golpes físicos o estilhaçam.",
	"varredura": "Varredura em todos a cada 3 turnos.",
	"hora_marcada": "Marca um herói e conta até o golpe.",
	"gelo": "Crosta de gelo segura 2 golpes físicos. Fogo derrete.",
	"contra": "Contra-ataca golpes físicos. Luz e magia são seguras.",
	"imitacao": "Copia a última técnica que levou.",
	"guardiao": "Varredura em todos a cada 3 turnos. Luz no olho roxo o atordoa.",
	"voo": "Voa: só técnicas alcançam. 3 técnicas seguidas ou Raio fazem ela pousar por 2 turnos.",
	"olho": "Envelhecer deixa um herói Lento. Chama Ocos. A Luz do Ren faz o Olho piscar e ele perde a vez.",
	"bando": "Vem em bando. Quando um cai, os outros ficam mais rápidos.",
	"investida": "Carrega 1 turno e dá uma investida forte. Atrasar cancela.",
}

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
		"area": "unico", "elemento": "Luz", "atrasa": 15, "fx": [["holy-sword-fall", 3.2, "chao"]], "fx_troca": true,
		"descricao": "Golpe de Luz que atrasa o alvo."},
	"lampejo": {"nome": "Lampejo", "pm": 3, "tipo": "magico", "poder": 13, "nivel": 3,
		"area": "unico", "elemento": "Luz", "visual": "raio",
		"descricao": "Um raio de luz cai do céu sobre o alvo."},
	"arpao_em_chamas": {"nome": "Arpão em Chamas", "pm": 3, "tipo": "magico", "poder": 14,
		"area": "linha", "elemento": "Fogo", "visual": "projetil", "fx": [["fire-pillar", 2.4, "chao"]],
		"descricao": "Fogo no alvo e em quem estiver atrás dele."},
	"granada_de_vapor": {"nome": "Granada de Vapor", "pm": 5, "tipo": "magico", "poder": 11,
		"area": "circulo", "elemento": "Fogo", "estado": "queimadura", "visual": "arco",
		"fx": [["big-explosion", 3.2, "chao"], ["fire-nova", 3.4, "chao"]], "fx_troca": true, "som": "explosao",
		"descricao": "Fogo em área e Queimadura."},
	"golpe_de_raiz": {"nome": "Golpe de Raiz", "pm": 3, "tipo": "fisico", "mult": 1.2,
		"area": "unico", "elemento": "Terra", "atrasa": 20, "fx": [["hammer-smash", 3.0, "meio"], ["ground-slam", 2.8, "chao"]],
		"descricao": "Raízes prendem o alvo e atrasam a barra dele."},
	"vendaval": {"nome": "Vendaval", "pm": 5, "tipo": "magico", "poder": 12, "area": "todos", "elemento": "Vento",
		"descricao": "Asas abertas: vento cortante em todos os inimigos."},
	"pena_curativa": {"nome": "Pena Curativa", "pm": 6, "tipo": "suporte", "efeito": "pena",
		"descricao": "Penas brancas caem sobre o grupo: recupera 30% do PV de todos."},
	"juramento": {"nome": "Juramento", "pm": 2, "tipo": "suporte", "efeito": "juramento", "turnos": 2,
		"descricao": "Por 2 turnos, golpes de um alvo só nos aliados vão para o Tobias."},
	"muralha_de_musgo": {"nome": "Muralha de Musgo", "pm": 5, "tipo": "suporte", "efeito": "muralha",
		"turnos": 3, "nivel": 6,
		"descricao": "+30% de Defesa no grupo por 3 turnos."},
	"analise": {"nome": "Análise", "pm": 1, "tipo": "suporte", "efeito": "analise", "alvo": "inimigo", "turnos": 3,
		"descricao": "Mostra PV, elemento e truque de um inimigo. Ele leva +10% de dano por 3 turnos."},
	"descarga": {"nome": "Descarga", "pm": 3, "tipo": "magico", "poder": 13,
		"area": "unico", "elemento": "Raio", "visual": "projetil", "atrasa": 10,
		"projetil": "plasma-bolt-flight", "fx": [["plasma-impact", 2.6, "meio"]], "fx_troca": true,
		"descricao": "Raio do braço-canhão. Atrasa um pouco o alvo."},
	"corda_extra": {"nome": "Corda Extra", "pm": 4, "tipo": "suporte", "efeito": "corda", "alvo": "aliado", "nivel": 7,
		"descricao": "Dá corda num aliado: a barra de tempo dele anda 40."},
	# Técnicas de cristal (qualquer herói usa, se tiver o cristal equipado; ver CRISTAIS)
	"brasa": {"nome": "Brasa", "pm": 3, "tipo": "magico", "poder": 11, "cristal": true,
		"area": "unico", "elemento": "Fogo", "visual": "projetil", "fx": [["fire-nova", 2.4, "chao"]],
		"descricao": "Uma bola de fogo no alvo."},
	"mare": {"nome": "Maré", "pm": 3, "tipo": "magico", "poder": 10, "cristal": true,
		"area": "unico", "elemento": "Água", "atrasa": 10, "fx": [["tidal-wave", 3.2, "chao"], ["water-bolt-impact", 2.4, "meio"]], "fx_troca": true,
		"descricao": "Onda de água que atrasa um pouco o alvo."},
	"brisa": {"nome": "Brisa Cortante", "pm": 3, "tipo": "magico", "poder": 9, "cristal": true,
		"area": "linha", "elemento": "Vento", "fx": [["sonic-boom", 2.6, "meio"]], "fx_troca": true,
		"descricao": "Vento no alvo e em quem estiver atrás dele."},
	"estilhaco": {"nome": "Estilhaço", "pm": 3, "tipo": "fisico", "mult": 1.25, "cristal": true,
		"area": "unico", "elemento": "Terra", "fx": [["rock-shatter", 3.0, "meio"], ["shockwave-ring", 2.4, "chao"]], "fx_troca": true,
		"descricao": "Golpe que arremessa lascas de pedra."},
	"centelha": {"nome": "Centelha", "pm": 3, "tipo": "magico", "poder": 10, "cristal": true,
		"area": "unico", "elemento": "Luz", "visual": "raio",
		"descricao": "Um fio de luz cai sobre o alvo."},
	"faisca": {"nome": "Faísca", "pm": 3, "tipo": "magico", "poder": 10, "cristal": true,
		"area": "unico", "elemento": "Raio", "visual": "raio", "fx": [["lightning-whip", 2.6, "meio"]], "fx_troca": true,
		"descricao": "Um estalo elétrico no alvo."},
	"penumbra": {"nome": "Penumbra", "pm": 3, "tipo": "magico", "poder": 11, "cristal": true,
		"area": "unico", "elemento": "Sombra", "fx": [["hex-sigil", 3.0, "meio"]],
		"descricao": "Sombra fria que envolve o alvo."},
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
	"tempestade_de_arquivo": {"nome": "ECO: Tempestade de Arquivo", "pm": 0, "tipo": "magico", "poder": 23,
		"area": "todos", "elemento": "Raio", "atrasa": 35, "eco": true,
		"descricao": "Raio em todos os inimigos; atrasa muito a barra deles."},
}

# ------------------------------------------------------------------ inimigos
## folha: imagem de batalha (quadros lado a lado, olhando para a direita)
## itens: o que ele pode deixar ao cair, com a chance (1.0 = sempre), ex.: {"tonico": 0.3}
## quadros: quantos quadros a folha tem; q_parado / q_ataque / q_dano: qual quadro usar
## truque: comportamento especial (ver batalha.gd)
const INIMIGOS := {
	"encapuzado": {
		"nome": "Encapuzado", "elemento": "Sombra",
		"pv": 80, "pm": 0, "forca": 6, "magia": 4, "defesa": 6, "resistencia": 5,
		"velocidade": 9, "sorte": 3, "arma": 3, "precisao": 90, "evasao": 5,
		"xp": 12, "ouro": 15, "pt": 2, "itens": {"tonico": 0.3, "retalho_sombrio": 0.6, "cristal_penumbra": 0.2},
		"folha": "res://assets/monstros/encapuzado_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_magia": 3, "escala": 1.6,
	},
	# Ato I, Parte 2 — prisão de Vellmor (folha provisória até a arte do guarda chegar)
	"guarda_vellmor": {
		"nome": "Guarda de Vellmor", "elemento": "Terra",
		"pv": 80, "pm": 0, "forca": 8, "magia": 2, "defesa": 9, "resistencia": 4,
		"velocidade": 8, "sorte": 3, "arma": 5, "precisao": 90, "evasao": 3,
		"xp": 14, "ouro": 18, "pt": 2, "itens": {"tonico": 0.3, "placa_enferrujada": 0.4},
		"folha": "res://assets/monstros/guarda_vellmor_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_magia": 3, "escala": 1.6,
	},
	# ---------------- Futuro Parado (Ato I, Parte 2)
	"drone_congelado": {
		"nome": "Drone Congelado", "elemento": "Raio",
		"pv": 55, "pm": 0, "forca": 9, "magia": 6, "defesa": 8, "resistencia": 6,
		"velocidade": 12, "sorte": 4, "arma": 4, "precisao": 94, "evasao": 8,
		"xp": 16, "ouro": 16, "pt": 2, "itens": {"tonico": 0.2, "caco_de_gelo": 0.6, "cristal_faisca": 0.08}, "truque": "gelo",
		"folha": "res://assets/monstros/drone_congelado_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.5, "voa": true, "mecanico": true,
	},
	"gota_suspensa": {
		"nome": "Gota Suspensa", "elemento": "Água",
		"pv": 45, "pm": 0, "forca": 11, "magia": 4, "defesa": 10, "resistencia": 4,
		"velocidade": 9, "sorte": 4, "arma": 5, "precisao": 96, "evasao": 4,
		"xp": 14, "ouro": 12, "pt": 2, "itens": {"eter": 0.15, "gota_cristalizada": 0.6, "cristal_mare": 0.1}, "truque": "contra",
		"folha": "res://assets/monstros/gota_suspensa_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.5, "voa": true,
	},
	"eco_cinzento": {
		"nome": "Eco Cinzento", "elemento": "Sombra",
		"pv": 95, "pm": 0, "forca": 10, "magia": 9, "defesa": 8, "resistencia": 8,
		"velocidade": 11, "sorte": 5, "arma": 6, "precisao": 95, "evasao": 6,
		"xp": 26, "ouro": 22, "pt": 3, "itens": {"eter": 0.3, "tonico": 0.3, "placa_de_arquivo": 0.4, "cristal_penumbra": 0.15}, "truque": "imitacao",
		# feito por código: a folha de batalha do Ren, espelhada e cinza
		"folha": "res://assets/personagens/ren_pose_batalha.png", "quadros": 5,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_magia": 4, "escala": 1.6,
		"espelhar": true, "cor": Color(0.42, 0.42, 0.5, 0.85),
	},
	"guardiao_domo": {
		"nome": "Guardião do Domo", "elemento": "Raio", "chefe": true,
		"pv": 540, "pm": 0, "forca": 14, "magia": 12, "defesa": 14, "resistencia": 10,
		"velocidade": 9, "sorte": 4, "arma": 6, "precisao": 95, "evasao": 0,
		"xp": 190, "ouro": 150, "pt": 14, "itens": {"eter": 1.0, "tonico": 1.0, "placa_de_arquivo": 1.0, "cristal_faisca": 1.0}, "truque": "guardiao",
		"folha": "res://assets/monstros/guardiao_domo_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_magia": 3, "escala": 2.8, "mecanico": true,
	},
	"gaivota": {
		"nome": "Gaivota-Ladra", "elemento": "Vento",
		"pv": 55, "pm": 0, "forca": 5, "magia": 2, "defesa": 3, "resistencia": 4,
		"velocidade": 14, "sorte": 6, "arma": 2, "precisao": 92, "evasao": 12,
		"xp": 8, "ouro": 10, "pt": 1, "itens": {"tonico": 0.2, "pena_de_gaivota": 0.7, "cristal_brisa": 0.15}, "truque": "ladra",
		"folha": "res://assets/monstros/gaivota_ladra_batalha.png", "quadros": 4,
		"q_parado": 0, "q_parado2": 1, "q_ataque": 2, "q_dano": 3, "escala": 1.6,
		"voa": true,
	},
	"caranguejo": {
		"nome": "Caranguejo-Relógio", "elemento": "Água",
		"pv": 75, "pm": 0, "forca": 7, "magia": 2, "defesa": 14, "resistencia": 6,
		"velocidade": 7, "sorte": 3, "arma": 3, "precisao": 90, "evasao": 3,
		"xp": 10, "ouro": 12, "pt": 2, "itens": {"eter": 0.15, "tonico": 0.2, "engrenagem_miuda": 0.5, "casca_de_caranguejo": 0.4, "cristal_mare": 0.15}, "truque": "carapaca",
		"folha": "res://assets/monstros/caranguejo_relogio_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"sentinela": {
		"nome": "Sentinela da Torre", "elemento": "Luz", "chefe": true,
		"pv": 580, "pm": 0, "forca": 10, "magia": 9, "defesa": 12, "resistencia": 10,
		"velocidade": 8, "sorte": 4, "arma": 4, "precisao": 95, "evasao": 0,
		"xp": 80, "ouro": 100, "pt": 10, "itens": {"tonico": 1.0, "eter": 1.0, "oculos_de_aviador": 1.0, "nucleo_de_bronze": 1.0, "cristal_centelha": 1.0}, "truque": "badalada",
		"folha": "res://assets/monstros/sentinela_torre_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_badalada": 2, "q_dano": 3, "escala": 1.5,
		"pendurado": true,
	},
	# ---------------- Era das Coroas (Ato I, Parte 1)
	"espinho_pardal": {
		"nome": "Espinho-Pardal", "elemento": "Vento",
		"pv": 40, "pm": 0, "forca": 9, "magia": 4, "defesa": 5, "resistencia": 5,
		"velocidade": 14, "sorte": 6, "arma": 4, "precisao": 94, "evasao": 10,
		"xp": 12, "ouro": 10, "pt": 1, "itens": {"tonico": 0.15, "pena_de_pardal": 0.6, "cristal_brisa": 0.06}, "truque": "bando",
		"folha": "res://assets/monstros/espinho_pardal_batalha.png", "quadros": 6,
		"q_parado": 0, "q_voo": [0, 1, 2, 3], "q_ataque": 4, "q_dano": 5, "escala": 1.1, "voa": true,
	},
	"javali_musgo": {
		"nome": "Javali de Musgo", "elemento": "Terra",
		"pv": 115, "pm": 0, "forca": 13, "magia": 3, "defesa": 11, "resistencia": 5,
		"velocidade": 8, "sorte": 4, "arma": 6, "precisao": 92, "evasao": 2,
		"xp": 24, "ouro": 20, "pt": 3, "itens": {"tonico": 0.25, "presa_de_javali": 0.6}, "truque": "investida",
		"folha": "res://assets/monstros/javali_musgo_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.5,
	},
	"rainha_hoela": {
		"nome": "Rainha Hoela", "elemento": "Vento", "chefe": true,
		"pv": 580, "pm": 0, "forca": 14, "magia": 15, "defesa": 10, "resistencia": 12,
		"velocidade": 12, "sorte": 6, "arma": 6, "precisao": 96, "evasao": 8,
		"xp": 190, "ouro": 0, "pt": 14, "itens": {"pena_da_rainha": 1.0}, "truque": "voo",
		"folha": "res://assets/monstros/hoela_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_pousada": 3, "escala": 2.2,
	},
	"abade_olho": {
		"nome": "Abade Morrow", "elemento": "Sombra", "chefe": true,
		"pv": 490, "pm": 0, "forca": 11, "magia": 16, "defesa": 10, "resistencia": 13,
		"velocidade": 11, "sorte": 5, "arma": 5, "precisao": 95, "evasao": 4,
		"xp": 220, "ouro": 150, "pt": 16, "itens": {"rosario_partido": 1.0, "eter": 1.0}, "truque": "olho",
		"folha": "res://assets/monstros/abade_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_magia": 3, "escala": 1.6,
	},
	"vaerin": {
		"nome": "Batedor Vaerin", "elemento": "Vento",
		"pv": 75, "pm": 0, "forca": 8, "magia": 5, "defesa": 6, "resistencia": 6,
		"velocidade": 13, "sorte": 6, "arma": 4, "precisao": 94, "evasao": 10,
		"xp": 14, "ouro": 14, "pt": 2, "itens": {"tonico": 0.25, "pena_de_coruja": 0.6, "cristal_brisa": 0.12}, "truque": "recua",
		"folha": "res://assets/monstros/vaerin_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
		"arqueira": true,   # ataca com flecha, de longe (o quadro de ataque é ele com o arco)
	},
	"oco": {
		"nome": "Cavaleiro Oco", "elemento": "Terra",
		"pv": 120, "pm": 0, "forca": 10, "magia": 2, "defesa": 24, "resistencia": 8,
		"velocidade": 7, "sorte": 3, "arma": 6, "precisao": 90, "evasao": 0,
		"xp": 22, "ouro": 20, "pt": 3, "itens": {"eter": 0.2, "tonico": 0.2, "luvas_de_couro": 0.15, "placa_enferrujada": 0.5, "cristal_estilhaco": 0.15}, "truque": "armadura",
		"folha": "res://assets/monstros/oco_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"morcego": {
		"nome": "Morcego-Pêndulo", "elemento": "Sombra",
		"pv": 45, "pm": 0, "forca": 8, "magia": 3, "defesa": 4, "resistencia": 5,
		"velocidade": 12, "sorte": 5, "arma": 4, "precisao": 95, "evasao": 8,
		"xp": 9, "ouro": 8, "pt": 1, "itens": {"tonico": 0.2, "asa_de_morcego": 0.5, "osso_pequeno": 0.4, "cristal_penumbra": 0.1}, "truque": "balanco",
		"folha": "res://assets/monstros/morcego_batalha.png", "quadros": 6,
		"q_parado": 0, "q_ataque": 4, "q_dano": 5, "escala": 1.6, "voa": true,
		"q_voo": [0, 1, 2, 3],  # bate as asas parado no ar
	},
	"gargula": {
		"nome": "Gárgula de Vitral", "elemento": "Luz",
		"pv": 95, "pm": 0, "forca": 9, "magia": 6, "defesa": 40, "resistencia": 12,
		"velocidade": 8, "sorte": 3, "arma": 4, "precisao": 92, "evasao": 0,
		"xp": 16, "ouro": 18, "pt": 2, "itens": {"eter": 0.2, "caco_de_vitral": 0.5, "lasca_de_pedra": 0.4, "cristal_centelha": 0.12}, "truque": "vidro",
		"folha": "res://assets/monstros/gargula_batalha.png", "quadros": 3,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "escala": 1.6,
	},
	"pendulo": {
		"nome": "Pêndulo Colossal", "elemento": "Terra", "chefe": true,
		"pv": 410, "pm": 0, "forca": 11, "magia": 7, "defesa": 14, "resistencia": 10,
		"velocidade": 7, "sorte": 3, "arma": 5, "precisao": 95, "evasao": 0,
		"xp": 60, "ouro": 40, "pt": 6, "itens": {"tonico": 1.0, "pingente_de_areia": 1.0, "peso_de_chumbo": 1.0, "cristal_estilhaco": 1.0}, "truque": "varredura",
		"folha": "res://assets/monstros/pendulo_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_destruido": 3, "escala": 1.5,
	},
	"abade": {
		"nome": "Abade Morrow", "elemento": "Sombra", "chefe": true,
		"pv": 370, "pm": 0, "forca": 9, "magia": 14, "defesa": 9, "resistencia": 12,
		"velocidade": 10, "sorte": 5, "arma": 4, "precisao": 95, "evasao": 4,
		"xp": 150, "ouro": 120, "pt": 12, "itens": {"eter": 1.0, "tonico": 1.0, "elmo_de_bronze": 1.0, "rosario_de_engrenagens": 1.0, "cristal_brasa": 1.0}, "truque": "hora_marcada",
		"folha": "res://assets/monstros/abade_batalha.png", "quadros": 4,
		"q_parado": 0, "q_ataque": 1, "q_dano": 2, "q_magia": 3, "escala": 1.6,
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
	"fragmento_torre": {"nome": "Fragmento da Torre",
		"descricao": "Cristal roxo da Torre do Relógio. Bate no mesmo ritmo do coração do Ren."},
	"caco_guardiao": {"nome": "Caco do Guardião",
		"descricao": "Lasca roxa tirada do olho do Guardião do Domo."},
	"olho_do_ninho": {"nome": "Olho do Ninho",
		"descricao": "Esfera de vidro verde dos Vaerin. A Rainha Hoela confiou ao grupo."},
}

# ------------------------------------------------------------------ equipamentos
## Cada herói usa até 4 peças (menu da tecla I > Equipamento).
const PARTES_EQUIP := ["arma", "armadura", "capacete", "acessorio"]
const NOME_PARTE := {"arma": "Arma", "armadura": "Armadura", "capacete": "Capacete", "acessorio": "Acessório"}
## nome; parte (uma de PARTES_EQUIP); quem pode usar ([] = todos);
## bonus: soma nos atributos da ficha ("arma" = poder de ataque, que soma com a Força);
## descricao: aparece no menu. Para criar um equipamento novo, é só acrescentar aqui
## e dar ao jogador (baú, `itens` de um inimigo ou Jogo.itens["id"] += 1).
const EQUIPAMENTOS := {
	# --- armas (uma por herói)
	"chave_de_corda": {"nome": "Chave de Corda", "parte": "arma", "quem": ["ren"],
		"bonus": {"arma": 2}, "descricao": "A chave gigante da oficina da mãe. Ataque +2."},
	"arpao_mecanico": {"nome": "Arpão Mecânico", "parte": "arma", "quem": ["lara"],
		"bonus": {"arma": 2}, "descricao": "O arpão de corrente da Iara. Ataque +2."},
	"montante_musgoso": {"nome": "Montante Musgoso", "parte": "arma", "quem": ["tobias"],
		"bonus": {"arma": 2}, "descricao": "Espada longa coberta de musgo. Ataque +2."},
	# --- armaduras
	"braco_canhao": {"nome": "Braço-Canhão K-7", "parte": "arma", "quem": ["kiro"],
		"bonus": {"arma": 2, "magia": 1}, "descricao": "O braço do Kiro vira canhão de faíscas. Ataque +2, Magia +1."},
	"carcaca_k7": {"nome": "Carcaça K-7", "parte": "armadura", "quem": ["kiro"],
		"bonus": {"defesa": 2, "resistencia": 1}, "descricao": "Placas brancas e azuis, riscadas de mil anos. Defesa +2, Resist. +1."},
	"colete_de_oficina": {"nome": "Colete de Oficina", "parte": "armadura", "quem": ["ren", "lara"],
		"bonus": {"defesa": 2}, "descricao": "Couro grosso com bolsos de ferramenta. Defesa +2."},
	"jaqueta_de_lona": {"nome": "Jaqueta de Lona", "parte": "armadura", "quem": ["ren", "lara"],
		"bonus": {"defesa": 1, "resistencia": 1}, "descricao": "Leve e resistente ao fogo. Defesa +1, Resist. +1."},
	"armadura_de_musgo": {"nome": "Armadura de Musgo", "parte": "armadura", "quem": ["tobias"],
		"bonus": {"defesa": 3}, "descricao": "A armadura viva do Tobias. Defesa +3."},
	# --- capacetes
	"oculos_de_aviador": {"nome": "Óculos de Aviador", "parte": "capacete", "quem": [],
		"bonus": {"precisao": 5, "resistencia": 1}, "descricao": "Lentes de latão. Precisão +5, Resist. +1."},
	"elmo_de_bronze": {"nome": "Elmo de Bronze", "parte": "capacete", "quem": ["tobias"],
		"bonus": {"defesa": 3, "resistencia": 1}, "descricao": "Elmo dos guardas da Catedral. Defesa +3, Resist. +1."},
	# --- acessórios
	"luvas_de_couro": {"nome": "Luvas de Couro", "parte": "acessorio", "quem": [],
		"bonus": {"forca": 2}, "descricao": "Firmam o golpe. Força +2."},
	"pingente_de_areia": {"nome": "Pingente de Areia", "parte": "acessorio", "quem": [],
		"bonus": {"velocidade": 1, "sorte": 3}, "descricao": "Uma ampulheta minúscula. Veloc. +1, Sorte +3."},
	"pena_da_rainha": {"nome": "Pena da Rainha", "parte": "acessorio", "quem": [],
		"bonus": {"evasao": 5}, "descricao": "Pena branca da Rainha Hoela, leve como o vento. Evasão +5."},
	"rosario_partido": {"nome": "Rosário Partido", "parte": "acessorio", "quem": [],
		"bonus": {"resistencia": 3}, "descricao": "O rosário de engrenagens do Abade, rachado ao meio. Resistência +3."},
}

# ------------------------------------------------------------------ cristais
## Cristais de técnica (pedido do usuário, 08/12): cada um ensina uma técnica de um elemento
## a quem o equipar (menu da tecla I > Cristais). Caem de monstros e de baús (depois, lojas).
## Ficam na bolsa como os outros itens; equipado, sai da bolsa (como o equipamento).
## O nível do herói define quantos ele pode equipar: ver vagas_cristal().
const CRISTAIS := {
	"cristal_brasa": {"nome": "Cristal de Brasa", "tecnica": "brasa"},
	"cristal_mare": {"nome": "Cristal de Maré", "tecnica": "mare"},
	"cristal_brisa": {"nome": "Cristal de Brisa", "tecnica": "brisa"},
	"cristal_estilhaco": {"nome": "Cristal de Estilhaço", "tecnica": "estilhaco"},
	"cristal_centelha": {"nome": "Cristal de Centelha", "tecnica": "centelha"},
	"cristal_penumbra": {"nome": "Cristal de Penumbra", "tecnica": "penumbra"},
	"cristal_faisca": {"nome": "Cristal de Faísca", "tecnica": "faisca"},
}
## Bônus de combo: técnica do mesmo elemento da última técnica de OUTRO aliado.
const BONUS_COMBO := 0.15


## Quantos cristais o herói pode equipar: 1 no nível 1, +1 nos níveis 3, 6 e 9 (máx. 4).
static func vagas_cristal(nivel: int) -> int:
	return mini(1 + nivel / 3, 4)


static func descricao_cristal(id: String) -> String:
	var tec: Dictionary = TECNICAS[CRISTAIS[id]["tecnica"]]
	return "%s (%s, %d PM): %s" % [tec["nome"], tec.get("elemento", ""), int(tec["pm"]), tec["descricao"]]


# ------------------------------------------------------------------ materiais
## O que os monstros deixam ao cair (pena, osso, casca...). Ainda não têm uso:
## ficam guardados na bolsa (menu da tecla I > Itens > Materiais) para lojas,
## trocas ou forja no futuro. Cada monstro diz o que deixa no campo "itens" de INIMIGOS.
const MATERIAIS := {
	"retalho_sombrio": {"nome": "Retalho Sombrio", "descricao": "Pedaço do manto de um Encapuzado. Frio ao toque."},
	"pena_de_gaivota": {"nome": "Pena de Gaivota", "descricao": "Pena branca, com cheiro de maresia."},
	"engrenagem_miuda": {"nome": "Engrenagem Miúda", "descricao": "Caiu do casco de um Caranguejo-Relógio. Ainda gira."},
	"casca_de_caranguejo": {"nome": "Casca de Caranguejo", "descricao": "Dura como latão."},
	"nucleo_de_bronze": {"nome": "Núcleo de Bronze", "descricao": "O coração mecânico da Sentinela. Ainda morno."},
	"pena_de_pardal": {"nome": "Pena de Pardal", "descricao": "Pena dura como um espinho de madeira."},
	"presa_de_javali": {"nome": "Presa de Javali", "descricao": "Presa de pedra coberta de musgo."},
	"pena_de_coruja": {"nome": "Pena de Coruja", "descricao": "Pena macia e silenciosa de um Batedor Vaerin."},
	"placa_enferrujada": {"nome": "Placa Enferrujada", "descricao": "Pedaço de armadura de um Cavaleiro Oco."},
	"asa_de_morcego": {"nome": "Asa de Morcego", "descricao": "Fina como papel."},
	"osso_pequeno": {"nome": "Osso Pequeno", "descricao": "Ossinho leve, roído pelo tempo."},
	"caco_de_vitral": {"nome": "Caco de Vitral", "descricao": "Vidro colorido de uma Gárgula. Brilha contra a luz."},
	"lasca_de_pedra": {"nome": "Lasca de Pedra", "descricao": "Pedra de catedral, lisa de um lado."},
	"peso_de_chumbo": {"nome": "Peso de Chumbo", "descricao": "Contrapeso do Pêndulo Colossal. Pesado demais para o tamanho."},
	"caco_de_gelo": {"nome": "Caco de Gelo", "descricao": "Gelo de mil anos. Não derrete na mão."},
	"gota_cristalizada": {"nome": "Gota Cristalizada", "descricao": "Uma gota de chuva que parou no ar e virou vidro."},
	"placa_de_arquivo": {"nome": "Placa de Arquivo", "descricao": "Placa de memória do Futuro Parado. Ainda guarda vozes."},
	"rosario_de_engrenagens": {"nome": "Rosário de Engrenagens", "descricao": "Contas de latão do Abade Morrow."},
}

## Nome de qualquer coisa do inventário (consumível, equipamento, material ou item-chave).
static func nome_item(id: String) -> String:
	for tabela in [ITENS, EQUIPAMENTOS, CRISTAIS, MATERIAIS, ITENS_CHAVE]:
		if tabela.has(id):
			return tabela[id]["nome"]
	return id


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
## Atributos do herói no nível, já com os bônus do equipamento.
## `equip`: {parte: id}; se não vier, usa o que ele está usando agora (Jogo.equipamento).
static func ficha_heroi(id: String, nivel: int, equip = null) -> Dictionary:
	var base: Dictionary = HEROIS[id].duplicate(true)
	var cresce: Dictionary = base["cresce"]
	for chave in cresce.keys():
		base[chave] = int(round(float(base[chave]) + float(cresce[chave]) * (nivel - 1)))
	var pecas: Dictionary = equip if equip is Dictionary else Jogo.equipamento_de(id)
	for parte in pecas:
		var peca: Dictionary = EQUIPAMENTOS.get(pecas[parte], {})
		var bonus: Dictionary = peca.get("bonus", {})
		for chave in bonus:
			base[chave] = int(base.get(chave, 0)) + int(bonus[chave])
	base["velocidade"] = mini(int(base["velocidade"]), 16)
	base["nivel"] = nivel
	# técnicas dos cristais equipados vêm depois das próprias
	var tecs: Array = base["tecnicas"]
	for cid in Jogo.cristais_de(id, nivel):
		if cid != "" and CRISTAIS.has(cid) and not tecs.has(CRISTAIS[cid]["tecnica"]):
			tecs.append(CRISTAIS[cid]["tecnica"])
	return base
