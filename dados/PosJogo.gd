class_name PosJogo
extends RefCounted

## O que o final da historia destrava (bloco `posjogo` do save): os marcos e o progresso de cada conteudo (coroas da
## Defesa do cinturao, o Prata vencido e as lutas de cada evento).

## O Tigrinho saiu do risco: a historia acabou.
const HISTORIA: String = "historia_concluida"
## Defesa do Cinturao (Elite e eventos).
const DEFESA_DO_CINTURAO: String = "defesa_do_cinturao"
## Ovos do cofre para chocar (as racas dos amigos).
const OVOS_DO_COFRE: String = "ovos_do_cofre"
## Circuito Galactico ("CONTINUA." depois dos creditos).
const CIRCUITO_GALACTICO: String = "circuito_galactico"
## Luta secreta: precisa tambem das 12 reliquias.
const LUTA_SECRETA: String = "luta_secreta"
const DO_FINAL: PackedStringArray = [HISTORIA, DEFESA_DO_CINTURAO, OVOS_DO_COFRE, CIRCUITO_GALACTICO]

## Uma coroa por chefe da Defesa, na ordem em que eles voltam.
const CHAVE_COROAS: String = "coroas"
const COROAS: PackedStringArray = ["rei", "lenora", "wendel", "viniboy", "wilk", "maneka", "laerte"]
const CHAVE_PRATA: String = "prata_vencido"
## Id do evento -> quantas lutas dele ja foram vencidas, em ordem.
const CHAVE_EVENTOS: String = "eventos"
const MAX_LUTAS_DE_EVENTO: int = 99


## Marcos depois de vencer o chefe final; `reliquias` sao as achadas na granja.
static func concluir(estado: Dictionary, reliquias: Array) -> Dictionary:
	var novo: Dictionary = estado.duplicate()
	for marco: String in DO_FINAL:
		novo[marco] = true
	if tem_todas(reliquias):
		novo[LUTA_SECRETA] = true
	return novo


static func tem_todas(reliquias: Array) -> bool:
	for id: String in LotesRegras.RELIQUIAS:
		if not reliquias.has(id):
			return false
	return true


## As coroas ganhas, na ordem de `COROAS`.
static func coroas(estado: Dictionary) -> PackedStringArray:
	var ganhas: PackedStringArray = []
	var lista: Variant = estado.get(CHAVE_COROAS)
	if typeof(lista) != TYPE_ARRAY and typeof(lista) != TYPE_PACKED_STRING_ARRAY:
		return ganhas
	for id: String in COROAS:
		for item: Variant in lista:
			if typeof(item) == TYPE_STRING and item == id:
				ganhas.append(id)
				break
	return ganhas


static func com_coroa(estado: Dictionary, id: String) -> Dictionary:
	var novo: Dictionary = estado.duplicate()
	if not COROAS.has(id):
		return novo
	var lista: Array = Array(coroas(estado))
	if not lista.has(id):
		lista.append(id)
	novo[CHAVE_COROAS] = lista
	return novo


static func lutas_do_evento(estado: Dictionary, id_evento: String) -> int:
	var mapa: Variant = estado.get(CHAVE_EVENTOS)
	if typeof(mapa) != TYPE_DICTIONARY:
		return 0
	var valor: Variant = (mapa as Dictionary).get(id_evento)
	if typeof(valor) != TYPE_INT and typeof(valor) != TYPE_FLOAT:
		return 0
	return clampi(int(valor), 0, MAX_LUTAS_DE_EVENTO)


static func com_lutas_do_evento(estado: Dictionary, id_evento: String, vencidas: int) -> Dictionary:
	var novo: Dictionary = estado.duplicate()
	var mapa: Dictionary = {}
	if typeof(estado.get(CHAVE_EVENTOS)) == TYPE_DICTIONARY:
		mapa = (estado[CHAVE_EVENTOS] as Dictionary).duplicate()
	mapa[id_evento] = clampi(vencidas, 0, MAX_LUTAS_DE_EVENTO)
	novo[CHAVE_EVENTOS] = mapa
	return novo


## So os marcos conhecidos e verdadeiros do que veio do save, mais o progresso valido de cada conteudo.
static func de_dicionario(bruto: Dictionary) -> Dictionary:
	var limpo: Dictionary = {}
	for marco: String in [HISTORIA, DEFESA_DO_CINTURAO, OVOS_DO_COFRE, CIRCUITO_GALACTICO, LUTA_SECRETA, CHAVE_PRATA]:
		if bruto.get(marco) is bool and bool(bruto[marco]):
			limpo[marco] = true
	var ganhas: PackedStringArray = coroas(bruto)
	if not ganhas.is_empty():
		limpo[CHAVE_COROAS] = Array(ganhas)
	if typeof(bruto.get(CHAVE_EVENTOS)) == TYPE_DICTIONARY:
		for id: Variant in bruto[CHAVE_EVENTOS] as Dictionary:
			if typeof(id) != TYPE_STRING:
				continue
			var vencidas: int = lutas_do_evento(bruto, id)
			if vencidas > 0:
				limpo = com_lutas_do_evento(limpo, id, vencidas)
	return limpo
