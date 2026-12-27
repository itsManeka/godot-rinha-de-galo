class_name GranjaRegras
extends RefCounted

## Regras puras da granja (a base do jogador, ADR 0013). O estado e um dicionario simples, que vai para o bloco
## `granja` do save: {niveis: {id: int}, milho: float, coletado_em: int (unix s), trabalhando: int}.
## Nenhuma funcao le o relogio: quem chama passa `agora`. Nenhuma altera o estado recebido: devolve um novo.
##
## Producao: os galos postos no milharal produzem milho em tempo real, inclusive com o jogo fechado, ate `TETO_OFFLINE`
## por coleta e ate a capacidade do paiol. Relogio que anda para tras conta zero.

const TETO_OFFLINE: int = 8 * 3600
const SEGUNDOS_POR_HORA: float = 3600.0

## Motivos de `motivo_para_nao_melhorar` (vazio = pode).
const MOTIVO_MAXIMO: String = "Nível máximo."
const MOTIVO_FAMA: String = "Falta fama: %d."
const MOTIVO_DINHEIRO: String = "Falta dinheiro."
const MOTIVO_MILHO: String = "Falta milho."
const MOTIVO_CLASSE: String = "Nível %d só numa fase à frente."


static func estado_inicial(catalogo: Array[EstruturaDef], agora: int) -> Dictionary:
	var niveis: Dictionary = {}
	for def: EstruturaDef in catalogo:
		niveis[def.id] = def.nivel_inicial
	return {
		"niveis": niveis, "milho": 0.0, "coletado_em": agora, "trabalhando": 0, TutorialGranja.CHAVE_VISTO: false,
		"lotes": LotesRegras.inicial(), "enfeites": [], "reliquias": [],
	}


## Estado valido a partir do bloco do save. Ausente ou invalido = estado inicial; nivel fora da tabela e ajustado; o
## instante de coleta nunca fica no futuro.
static func de_dicionario(bruto: Variant, catalogo: Array[EstruturaDef], agora: int) -> Dictionary:
	var estado: Dictionary = estado_inicial(catalogo, agora)
	if typeof(bruto) != TYPE_DICTIONARY:
		return estado
	var d: Dictionary = bruto
	var niveis_lidos: Variant = d.get("niveis")
	if typeof(niveis_lidos) == TYPE_DICTIONARY:
		var niveis: Dictionary = estado["niveis"]
		for def: EstruturaDef in catalogo:
			var lido: Variant = (niveis_lidos as Dictionary).get(def.id)
			if typeof(lido) == TYPE_INT or typeof(lido) == TYPE_FLOAT:
				# Nunca abaixo do nivel inicial: o save nao desconstroi o que a granja ja tem de saida
				niveis[def.id] = clampi(int(lido), def.nivel_inicial, def.nivel_maximo())
	var milho: Variant = d.get("milho")
	if typeof(milho) == TYPE_INT or typeof(milho) == TYPE_FLOAT:
		estado["milho"] = clampf(float(milho), 0.0, capacidade_milho(estado, catalogo))
	var coletado: Variant = d.get("coletado_em")
	if typeof(coletado) == TYPE_INT or typeof(coletado) == TYPE_FLOAT:
		estado["coletado_em"] = clampi(int(coletado), 0, agora)
	# Campo opcional (save antigo nao tem): ausente = tutorial ainda nao visto
	var visto: Variant = d.get(TutorialGranja.CHAVE_VISTO)
	if typeof(visto) == TYPE_BOOL:
		estado[TutorialGranja.CHAVE_VISTO] = visto
	var trabalhando: Variant = d.get("trabalhando")
	if typeof(trabalhando) == TYPE_INT or typeof(trabalhando) == TYPE_FLOAT:
		estado["trabalhando"] = clampi(int(trabalhando), 0, vagas_de_trabalho(estado, catalogo))
	var chocadeira: Variant = d.get("chocadeira")
	if typeof(chocadeira) == TYPE_DICTIONARY:
		var ovo: Variant = (chocadeira as Dictionary).get("ovo")
		var pronto: Variant = (chocadeira as Dictionary).get("pronto_em")
		if typeof(ovo) == TYPE_STRING and Ovos.valido(ovo) and (typeof(pronto) == TYPE_INT or typeof(pronto) == TYPE_FLOAT):
			# Nunca mais longe que o ovo mais demorado: relogio adulterado nao prende o ovo
			estado["chocadeira"] = {"ovo": ovo, "pronto_em": clampi(int(pronto), 0, agora + Ovos.segundos(ovo))}
	# M3: lotes de mato (carimbo de tempo por lote), bugigangas e reliquias. Ausentes no save antigo = iniciais.
	estado["lotes"] = LotesRegras.de_dicionario(d.get("lotes"), agora)
	estado["enfeites"] = LotesRegras.enfeites_de(d.get("enfeites"))
	estado["reliquias"] = LotesRegras.reliquias_de(d.get("reliquias"))
	return estado


# --- Chocadeira: um ovo por vez, em tempo real. Estado: `chocadeira` = {ovo: id, pronto_em: unix s}; ausente = vazia.

## Id do ovo na chocadeira ("" = vazia).
static func chocando(estado: Dictionary) -> String:
	var chocadeira: Variant = estado.get("chocadeira")
	if typeof(chocadeira) != TYPE_DICTIONARY:
		return ""
	return str((chocadeira as Dictionary).get("ovo", ""))


static func por_para_chocar(estado: Dictionary, ovo: String, segundos: int, agora: int) -> Dictionary:
	var novo: Dictionary = estado.duplicate(true)
	novo["chocadeira"] = {"ovo": ovo, "pronto_em": agora + maxi(segundos, 0)}
	return novo


## Segundos que faltam para o ovo chocar (0 = pronto ou chocadeira vazia).
static func segundos_para_chocar(estado: Dictionary, agora: int) -> int:
	if chocando(estado) == "":
		return 0
	return maxi(int((estado["chocadeira"] as Dictionary).get("pronto_em", 0)) - agora, 0)


static func ovo_pronto(estado: Dictionary, agora: int) -> bool:
	return chocando(estado) != "" and segundos_para_chocar(estado, agora) == 0


## Faz o ovo que ainda demora mais que `segundos` ficar pronto daqui a `segundos`; o resto fica como esta.
static func encurtar_chocadeira(estado: Dictionary, segundos: int, agora: int) -> Dictionary:
	if segundos_para_chocar(estado, agora) <= segundos:
		return estado
	var novo: Dictionary = estado.duplicate(true)
	(novo["chocadeira"] as Dictionary)["pronto_em"] = agora + segundos
	return novo


static func esvaziar_chocadeira(estado: Dictionary) -> Dictionary:
	var novo: Dictionary = estado.duplicate(true)
	novo.erase("chocadeira")
	return novo


static func nivel(estado: Dictionary, id: String) -> int:
	return int((estado["niveis"] as Dictionary).get(id, 0))


static func _def(catalogo: Array[EstruturaDef], id: String) -> EstruturaDef:
	for def: EstruturaDef in catalogo:
		if def.id == id:
			return def
	return null


static func _valor(estado: Dictionary, catalogo: Array[EstruturaDef], id: String) -> float:
	var def: EstruturaDef = _def(catalogo, id)
	return def.valor(nivel(estado, id)) if def != null else 0.0


## Quantos galos cabem no plantel.
static func capacidade_plantel(estado: Dictionary, catalogo: Array[EstruturaDef]) -> int:
	return int(_valor(estado, catalogo, EstruturaDef.POLEIRO))


static func capacidade_milho(estado: Dictionary, catalogo: Array[EstruturaDef]) -> float:
	return _valor(estado, catalogo, EstruturaDef.PAIOL)


## Desconto da banca, de 0 a 1.
static func desconto_banca(estado: Dictionary, catalogo: Array[EstruturaDef]) -> float:
	return clampf(_valor(estado, catalogo, EstruturaDef.BANCA) / 100.0, 0.0, 1.0)


static func preco_com_desconto(preco: float, estado: Dictionary, catalogo: Array[EstruturaDef]) -> float:
	return roundf(preco * (1.0 - desconto_banca(estado, catalogo)))


static func vagas_de_trabalho(estado: Dictionary, catalogo: Array[EstruturaDef]) -> int:
	var def: EstruturaDef = _def(catalogo, EstruturaDef.MILHARAL)
	return def.vagas_no_nivel(nivel(estado, EstruturaDef.MILHARAL)) if def != null else 0


## Chave opcional do estado: quanto os Dons de quem esta no milharal somam, em "galos" (ex.: Colheita = +0,25). Nao vai
## para a leitura do save: quem tem o plantel (`Dados`) recalcula.
const CHAVE_BONUS_MILHO: String = "bonus_milho"


## Milho por hora com os galos que estao trabalhando (mais o que os Dons deles somam).
static func producao_por_hora(estado: Dictionary, catalogo: Array[EstruturaDef]) -> float:
	var galos: int = int(estado["trabalhando"])
	if galos <= 0:
		return 0.0
	return _valor(estado, catalogo, EstruturaDef.MILHARAL) * (float(galos) + float(estado.get(CHAVE_BONUS_MILHO, 0.0)))


## Teto de galos no milharal: vagas do nivel, um galo sempre livre para lutar e nenhum contado duas vezes (quem esta num
## lote de mato nao trabalha no milharal ao mesmo tempo).
static func teto_no_milharal(
	estado: Dictionary, catalogo: Array[EstruturaDef], tamanho_plantel: int, nos_lotes: int
) -> int:
	var livres: int = mini(tamanho_plantel - 1, tamanho_plantel - nos_lotes)
	return mini(vagas_de_trabalho(estado, catalogo), maxi(livres, 0))


## Milho produzido desde a ultima coleta e ainda nao guardado (ja limitado pelo teto offline e pelo espaco do paiol).
static func milho_pendente(estado: Dictionary, catalogo: Array[EstruturaDef], agora: int) -> float:
	var passou: int = clampi(agora - int(estado["coletado_em"]), 0, TETO_OFFLINE)
	var produzido: float = producao_por_hora(estado, catalogo) * float(passou) / SEGUNDOS_POR_HORA
	var espaco: float = maxf(capacidade_milho(estado, catalogo) - float(estado["milho"]), 0.0)
	return minf(produzido, espaco)


## Guarda o milho pendente e marca o instante da coleta.
static func coletar(estado: Dictionary, catalogo: Array[EstruturaDef], agora: int) -> Dictionary:
	var novo: Dictionary = estado.duplicate(true)
	novo["milho"] = float(estado["milho"]) + milho_pendente(estado, catalogo, agora)
	novo["coletado_em"] = agora
	return novo


## Poe `quantos` galos no milharal: limitado pelas vagas do nivel e pelo plantel (um galo sempre fica para lutar).
## Coleta antes de mudar, para a producao ja feita valer pela taxa antiga.
static func definir_trabalhando(
	estado: Dictionary, catalogo: Array[EstruturaDef], quantos: int, tamanho_plantel: int, agora: int, nos_lotes: int = 0
) -> Dictionary:
	var novo: Dictionary = coletar(estado, catalogo, agora)
	var teto: int = teto_no_milharal(novo, catalogo, tamanho_plantel, nos_lotes)
	novo["trabalhando"] = clampi(quantos, 0, teto)
	return novo


## Nivel maximo das estruturas por fase da historia (game design 7.2): indice = numero da fase (1 a 7).
const TETO_POR_FASE: PackedInt32Array = [1, 1, 1, 2, 2, 3, 4, 5]


static func teto_da_fase(fase: int) -> int:
	return TETO_POR_FASE[clampi(fase, 0, TETO_POR_FASE.size() - 1)]


## Por que a estrutura nao pode subir de nivel agora; vazio = pode.
static func motivo_para_nao_melhorar(
	estado: Dictionary, def: EstruturaDef, dinheiro: float, fama: int, teto: int = 99
) -> String:
	var custo: Dictionary = def.custo_do_nivel(nivel(estado, def.id) + 1)
	if custo.is_empty():
		return MOTIVO_MAXIMO
	if nivel(estado, def.id) + 1 > teto:
		return MOTIVO_CLASSE % (nivel(estado, def.id) + 1)
	if fama < int(custo["fama"]):
		return MOTIVO_FAMA % int(custo["fama"])
	if dinheiro < float(custo["dinheiro"]):
		return MOTIVO_DINHEIRO
	if float(estado["milho"]) < float(custo["milho"]):
		return MOTIVO_MILHO
	return ""


## Sobe a estrutura um nivel e desconta o milho. Devolve {estado, dinheiro} (dinheiro = quanto cobrar do jogador);
## se nao pode, devolve o estado igual e dinheiro 0. Quem chama confere antes com `motivo_para_nao_melhorar`.
static func melhorar(estado: Dictionary, def: EstruturaDef, dinheiro: float, fama: int) -> Dictionary:
	if motivo_para_nao_melhorar(estado, def, dinheiro, fama) != "":
		return {"estado": estado, "dinheiro": 0.0}
	var custo: Dictionary = def.custo_do_nivel(nivel(estado, def.id) + 1)
	var novo: Dictionary = estado.duplicate(true)
	(novo["niveis"] as Dictionary)[def.id] = nivel(estado, def.id) + 1
	novo["milho"] = float(estado["milho"]) - float(custo["milho"])
	return {"estado": novo, "dinheiro": float(custo["dinheiro"])}


## Tira `quanto` de milho guardado (ex.: dividir o milho com um Galo). Devolve um estado novo; sem milho bastante, devolve
## o estado igual. Quem chama confere antes com `MOTIVO_MILHO`.
static func gasta_milho(estado: Dictionary, quanto: float) -> Dictionary:
	if float(estado["milho"]) < quanto:
		return estado
	var novo: Dictionary = estado.duplicate(true)
	novo["milho"] = float(estado["milho"]) - quanto
	return novo
