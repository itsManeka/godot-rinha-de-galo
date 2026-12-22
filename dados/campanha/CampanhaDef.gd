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
## Fundo (`assets/campanha/fundo_<id>.png`) em que o prologo comeca; a fala `@fundo:<id>` troca no meio.
@export var fundo_prologo: String = ""
## Fundo das falas depois da vitoria e da abertura da granja.
@export var fundo_granja: String = ""
## Pontos do mapa da cidade, na ordem dos bairros. Ponto sem `BairroDef` ainda = "em breve".
@export var mapa_nomes: PackedStringArray = []
@export var mapa_pontos: PackedVector2Array = []

static var _padrao: CampanhaDef = null


static func padrao() -> CampanhaDef:
	if _padrao == null:
		_padrao = load(CAMINHO) as CampanhaDef
	return _padrao
