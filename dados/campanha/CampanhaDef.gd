class_name CampanhaDef
extends Resource

## A campanha inteira: falas do prologo e os bairros em ordem (`dados/campanha/campanha.tres`).

const CAMINHO: String = "res://dados/campanha/campanha.tres"

@export var prologo: PackedStringArray = []
## Falas quando o ultimo chefe disponivel foi vencido.
@export var fim_por_enquanto: PackedStringArray = []
@export var bairros: Array[BairroDef] = []
## Fases escritas e ainda sem arte (`BairroDef.em_producao`): a ordem, o save e o mapa nao as veem.
@export var bairros_em_producao: Array[BairroDef] = []
## Fundo (`assets/campanha/fundo_<id>.png`) em que o prologo comeca; a fala `@fundo:<id>` troca no meio.
@export var fundo_prologo: String = ""
## Fundo das falas depois da vitoria (quando a fase nao tem o seu).
@export var fundo_granja: String = ""
## Pontos do mapa: nome, posicao e o `id` da fase de cada um. Ponto cuja fase ainda nao existe = "em breve".
@export var mapa_nomes: PackedStringArray = []
@export var mapa_pontos: PackedVector2Array = []
@export var mapa_ids: PackedStringArray = []
## Fases que entraram ANTES de conteudo ja publicado (versao 2 do progresso): save antigo as recebe como passadas.
@export var fases_novas_v2: PackedStringArray = []

static var _padrao: CampanhaDef = null


static func padrao() -> CampanhaDef:
	if _padrao == null:
		_padrao = load(CAMINHO) as CampanhaDef
	return _padrao
