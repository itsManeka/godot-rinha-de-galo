class_name Campanha
extends RefCounted

## Regras puras da campanha sobre o dado (`CampanhaDef`) e o progresso do jogador (lista dos `id` de luta vencidos).
## A ordem e linear: a proxima luta e a primeira ainda nao vencida; um bairro abre quando o chefe do anterior cai.

## Proxima luta a vencer; null quando todas as lutas disponiveis foram vencidas.
static func proxima_luta(campanha: CampanhaDef, vencidas: PackedStringArray) -> LutaDef:
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			if not vencidas.has(luta.id):
				return luta
	return null


## Bairro da luta dada; null se a luta nao pertence a campanha.
static func bairro_da_luta(campanha: CampanhaDef, luta: LutaDef) -> BairroDef:
	if luta == null:
		return null
	for bairro: BairroDef in campanha.bairros:
		for candidata: LutaDef in bairro.lutas:
			if candidata.id == luta.id:
				return bairro
	return null


static func luta_por_id(campanha: CampanhaDef, id_luta: String) -> LutaDef:
	for bairro: BairroDef in campanha.bairros:
		for luta: LutaDef in bairro.lutas:
			if luta.id == id_luta:
				return luta
	return null


## Lutas vencidas e total de lutas do bairro: Vector2i(vencidas, total).
static func progresso_do_bairro(bairro: BairroDef, vencidas: PackedStringArray) -> Vector2i:
	var feitas: int = 0
	for luta: LutaDef in bairro.lutas:
		if vencidas.has(luta.id):
			feitas += 1
	return Vector2i(feitas, bairro.lutas.size())


## O bairro esta aberto: e o primeiro, ou todas as lutas dos anteriores foram vencidas.
static func bairro_aberto(campanha: CampanhaDef, bairro: BairroDef, vencidas: PackedStringArray) -> bool:
	for anterior: BairroDef in campanha.bairros:
		if anterior.id == bairro.id:
			return true
		var p: Vector2i = progresso_do_bairro(anterior, vencidas)
		if p.x < p.y:
			return false
	return false


static func concluida(campanha: CampanhaDef, vencidas: PackedStringArray) -> bool:
	return proxima_luta(campanha, vencidas) == null


## Progresso valido a partir do bloco `campanha` do save: {vencidas: PackedStringArray, fama: int, prologo_visto: bool,
## protagonista: String ("" sem escolha, "m" ou "f")}.
## Campo ausente ou invalido cai no padrao; `id` desconhecido e descartado; a fama nunca e negativa.
static func progresso_de_dicionario(bruto: Variant, campanha: CampanhaDef) -> Dictionary:
	var vencidas: PackedStringArray = []
	var fama: int = 0
	var prologo_visto: bool = false
	var protagonista: String = ""
	if typeof(bruto) == TYPE_DICTIONARY:
		var d: Dictionary = bruto
		var lista: Variant = d.get("vencidas")
		if typeof(lista) == TYPE_ARRAY:
			for item: Variant in lista as Array:
				if typeof(item) != TYPE_STRING:
					continue
				var id_luta: String = item
				if luta_por_id(campanha, id_luta) != null and not vencidas.has(id_luta):
					vencidas.append(id_luta)
		var fama_lida: Variant = d.get("fama")
		if typeof(fama_lida) == TYPE_INT or typeof(fama_lida) == TYPE_FLOAT:
			fama = maxi(int(fama_lida), 0)
		if typeof(d.get("prologo_visto")) == TYPE_BOOL:
			prologo_visto = d["prologo_visto"]
		if typeof(d.get("protagonista")) == TYPE_STRING and PROTAGONISTAS.has(d["protagonista"]):
			protagonista = d["protagonista"]
	return {"vencidas": vencidas, "fama": fama, "prologo_visto": prologo_visto, "protagonista": protagonista}


static func progresso_para_dicionario(
	vencidas: PackedStringArray, fama: int, prologo_visto: bool, protagonista: String = ""
) -> Dictionary:
	return {"vencidas": Array(vencidas), "fama": fama, "prologo_visto": prologo_visto, "protagonista": protagonista}


## Linha especial das falas que troca o lugar ao fundo (`@fundo:rua_noite`); nunca aparece como texto.
const DIRETIVA_FUNDO: String = "@fundo:"
## Escolhas validas de protagonista no save ("" = ainda nao escolheu).
const PROTAGONISTAS: PackedStringArray = ["m", "f"]


## Separa `Quem: texto` em {quem, texto}; sem `Quem:` e narracao (quem vazio). A diretiva de fundo vem com quem e
## texto vazios e a chave `fundo`.
static func fala(bruta: String) -> Dictionary:
	if bruta.begins_with(DIRETIVA_FUNDO):
		return {"quem": "", "texto": "", "fundo": bruta.trim_prefix(DIRETIVA_FUNDO).strip_edges()}
	var corte: int = bruta.find(": ")
	# Nome curto e em maiusculas antes dos dois pontos: evita cortar uma narracao que tenha ": " no meio
	if corte > 0 and corte <= 24 and bruta.substr(0, corte) == bruta.substr(0, corte).to_upper():
		return {"quem": bruta.substr(0, corte), "texto": bruta.substr(corte + 2)}
	return {"quem": "", "texto": bruta}
