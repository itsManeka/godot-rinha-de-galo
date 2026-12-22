class_name CampanhaDef
extends Resource

## A campanha inteira: falas do prologo e os bairros em ordem (`dados/campanha/campanha.tres`).

const CAMINHO: String = "res://dados/campanha/campanha.tres"

@export var prologo: PackedStringArray = []
## Falas depois da primeira vitoria da campanha (a granja abre).
@export var apos_primeira_vitoria: PackedStringArray = []
## Falas quando o ultimo chefe disponivel foi vencido.
@export var fim_por_enquanto: PackedStringArray = []
@export var bairros: Array[BairroDef] = []

static var _padrao: CampanhaDef = null


static func padrao() -> CampanhaDef:
	if _padrao == null:
		_padrao = load(CAMINHO) as CampanhaDef
	return _padrao
