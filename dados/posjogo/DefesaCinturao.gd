class_name DefesaCinturao
extends RefCounted

## Defesa do cinturao: os sete chefes voltam, um por vez, com o truque original e mais um. Cada coroa ganha enfeita a
## granja. Regras puras; o progresso mora no bloco `posjogo` do save (`PosJogo`).

## Um por chefe, na ordem de `PosJogo.COROAS`. `origem` e a luta da campanha de onde vem a raca e o dono; `truque` e o
## truque composto (`TruqueChefe`); `regra` e a regra do ringue da revanche (pode trazer o truque novo sozinha).
const CHEFES: Array[Dictionary] = [
	{
		"id": "rei", "origem": "sarjeta_rei", "curto": "Rei", "nivel": 4, "truque": "cerco", "nome": "Cerco do beco",
		"aviso": "NOVO: O BECO ENCOLHE!", "antes": "Fantasia que cai", "novo": "O ringue encolhe sem parar.",
		"ringue": "giz", "regra": "torre", "fundo": "beco", "forca": 1.1, "velocidade": 1.0, "resistencia": 1.05,
		"chegada": "REI DOS MENDIGOS: Voltei. O beco é meu e hoje ele é pequeno.",
		"saida": "REI DOS MENDIGOS: Leva a coroa. É papelão. Cuida dela.",
	},
	{
		"id": "lenora", "origem": "granja_lenora", "curto": "Lenora", "nivel": 3, "truque": "fantasma_duas_vidas",
		"nome": "Segunda vida", "aviso": "NOVO: O PRATA VOLTA UMA VEZ!", "antes": "Só sólido ao atacar",
		"novo": "Na primeira queda, o Prata volta.", "ringue": "terreiro", "regra": "mato", "fundo": "granja_noite",
		"forca": 1.0, "velocidade": 1.0, "resistencia": 1.0,
		"chegada": "DONA LENORA: O Prata não aceita perder. Pergunte a ele.",
		"saida": "DONA LENORA: Ele diz que a coroa fica melhor na sua granja.",
	},
	{
		"id": "wendel", "origem": "vila_wendel", "curto": "Wendel", "nivel": 3, "truque": "ficha_cronometrada",
		"nome": "Ficha com tempo", "aviso": "NOVO: SÓ 45 SEGUNDOS!", "antes": "Padrão fixo e um continue",
		"novo": "A ficha só vale 45 segundos.", "ringue": "", "regra": "", "fundo": "vila",
		"forca": 1.45, "velocidade": 1.2, "resistencia": 1.5,
		"chegada": "WENDEL: Ficha nova. Agora ela tem relógio. Inflação.",
		"saida": "WENDEL: Zerou o jogo. Toma a coroa antes que eu chore.",
	},
	{
		"id": "viniboy", "origem": "centrao_viniboy", "curto": "Viniboy", "nivel": 4, "truque": "lag_previsao",
		"nome": "Chat vidente", "aviso": "NOVO: O CHAT LÊ SEU GOLPE!", "antes": "Lag e torcida contra",
		"novo": "Repetiu o golpe, ele sai da frente.", "ringue": "praca", "regra": "torcida", "fundo": "centrao",
		"forca": 1.0, "velocidade": 1.0, "resistencia": 1.0,
		"chegada": "VINIBOY: Galera, o chat agora avisa todos os seus golpes.",
		"saida": "VINIBOY: Cortem essa parte. Pode levar a coroa.",
	},
	{
		"id": "wilk", "origem": "estrada_wilk", "curto": "Wilk", "nivel": 3, "truque": "sem_cabeca",
		"nome": "Apagão", "aviso": "NOVO: APAGÃO TOTAL!", "antes": "Tontura escondida",
		"novo": "Quase não sobra luz no ringue.", "ringue": "encruzilhada", "regra": "breu", "fundo": "estrada",
		"forca": 1.08, "velocidade": 1.0, "resistencia": 1.08,
		"chegada": "WILK: Queimou o lampião. Sobrou um toco de vela. Boa sorte.",
		"saida": "WILK: Toma a coroa. Caiu do caminhão, como tudo.",
	},
	{
		"id": "maneka", "origem": "baixada_maneka", "curto": "Maneka", "nivel": 4, "truque": "notas_diarias",
		"nome": "Patch diário", "aviso": "NOVO: PATCH A CADA 6 SEGUNDOS!", "antes": "Notas mudam a regra",
		"novo": "Uma nota nova a cada 6 segundos.", "ringue": "palco", "regra": "amplificadores", "fundo": "baixada",
		"forca": 1.0, "velocidade": 1.0, "resistencia": 1.0,
		"chegada": "MANEKA: Lancei a versão 2.0. Não li o que mudou.",
		"saida": "MANEKA: Bug reportado: você. Pode levar a coroa.",
	},
	{
		"id": "laerte", "origem": "arena_laerte", "curto": "Laerte", "nivel": 4, "truque": "quina",
		"nome": "Cofre tremendo", "aviso": "NOVO: O COFRE TREME!", "antes": "Melhor de três e vira",
		"novo": "O chão dá trancos no meio do round.", "ringue": "arena", "regra": "amplificadores", "fundo": "arena",
		"forca": 1.15, "velocidade": 1.05, "resistencia": 1.15,
		"chegada": "LAERTE: O cinturão volta para o cofre. Com você dentro.",
		"saida": "LAERTE: Justo. A coroa é sua. O cofre eu guardo.",
	},
]


static func chefe(id: String) -> Dictionary:
	for dados: Dictionary in CHEFES:
		if str(dados["id"]) == id:
			return dados
	return {}


## O chefe da vez (o primeiro sem coroa); "" quando as sete ja foram ganhas.
static func da_vez(coroas: PackedStringArray) -> String:
	for id: String in PosJogo.COROAS:
		if not coroas.has(id):
			return id
	return ""


## Pode lutar: o da vez e os ja vencidos (revanche).
static func disponivel(id: String, coroas: PackedStringArray) -> bool:
	return coroas.has(id) or da_vez(coroas) == id


## A luta da revanche do chefe `id`; null se o id ou a luta de origem nao existem.
static func luta(id: String) -> LutaPosJogo:
	var dados: Dictionary = chefe(id)
	if dados.is_empty():
		return null
	var origem: LutaDef = Campanha.luta_por_id(CampanhaDef.padrao(), str(dados["origem"]))
	if origem == null:
		return null
	var nova: LutaPosJogo = LutaPosJogo.copia_de(origem)
	nova.id = "defesa_" + id
	nova.modo = LutaPosJogo.MODO_DEFESA
	nova.chave = id
	nova.nivel_ia = int(dados["nivel"])
	nova.truque = str(dados["truque"])
	nova.truque_nome = str(dados["nome"])
	nova.aviso = str(dados["aviso"])
	nova.ringue = str(dados["ringue"])
	nova.regra_ringue = str(dados["regra"])
	nova.fundo = str(dados["fundo"])
	nova.fator_forca = float(dados["forca"])
	nova.fator_velocidade = float(dados["velocidade"])
	nova.fator_resistencia = float(dados["resistencia"])
	nova.cache = origem.cache + 100.0
	nova.fama = 0
	nova.chefe = true
	nova.tutorial = false
	nova.premio_raca = ""
	nova.premio_ovo = ""
	nova.segue_na_derrota = false
	nova.galo_obrigatorio = ""
	nova.rival_com_dom = true
	nova.rival_com_canto = true
	nova.finta_a_cada = 0.0
	nova.dica = str(dados["novo"])
	nova.falas_antes = PackedStringArray([str(dados["chegada"])])
	nova.falas_depois = PackedStringArray([str(dados["saida"])])
	nova.falas_prorrogacao = PackedStringArray()
	return nova
