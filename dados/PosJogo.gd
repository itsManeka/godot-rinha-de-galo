class_name PosJogo
extends RefCounted

## O que o final da historia destrava (bloco `posjogo` do save). Aqui ficam so os marcos: o conteudo de cada um chega
## depois.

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


## So os marcos conhecidos e verdadeiros do que veio do save.
static func de_dicionario(bruto: Dictionary) -> Dictionary:
	var limpo: Dictionary = {}
	for marco: String in [HISTORIA, DEFESA_DO_CINTURAO, OVOS_DO_COFRE, CIRCUITO_GALACTICO, LUTA_SECRETA]:
		if bruto.get(marco) is bool and bool(bruto[marco]):
			limpo[marco] = true
	return limpo
