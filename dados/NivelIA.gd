class_name NivelIA
extends Resource

## Dificuldade da IA (dados/ia/nivel_<n>.tres, 1 a 5). Muda so a competencia de quem dirige: tempo de reacao, quanto
## esquiva, de quanto em quanto ataca e quanto hesita. Atributo de galo nao muda com o nivel.

const PASTA: String = "res://dados/ia/"
const MINIMO: int = 1
const MAXIMO: int = 5
## Nivel da luta de rua avulsa.
const PADRAO: int = 2

@export var nivel: int = 1
## Segundos entre uma decisao e outra, e atraso para reagir a um golpe.
@export var tempo_reacao: float = 0.4
## Multiplica a chance de esquiva do temperamento.
@export var mult_esquiva: float = 0.5
## Intervalo minimo entre dois golpes (s).
@export var intervalo_ataque: float = 1.0
## Chance de nao fazer nada numa decisao.
@export_range(0.0, 1.0) var hesitacao: float = 0.3

static var _cache: Dictionary = {}


static func por_numero(numero: int) -> NivelIA:
	var n: int = clampi(numero, MINIMO, MAXIMO)
	if _cache.has(n):
		return _cache[n] as NivelIA
	var lido: NivelIA = load("%snivel_%d.tres" % [PASTA, n]) as NivelIA
	_cache[n] = lido
	return lido
