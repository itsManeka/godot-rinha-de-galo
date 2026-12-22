class_name Temperamento
extends Resource

## Jeito de lutar de uma raca quando a IA dirige (dados/temperamentos/*.tres). So preferencias de 0 a 1: a regra da luta e
## a mesma para todos. E a base do "temperamento treinavel" do PvP assincrono.

const PASTA: String = "res://dados/temperamentos/"
const PADRAO: String = "agressivo"

@export var id: String = ""
## Distancia em que prefere ficar quando nao esta atacando, em multiplos do alcance do proprio golpe.
@export var distancia_preferida: float = 1.0
## Chance, a cada decisao, de partir para o golpe.
@export_range(0.0, 1.0) var agressividade: float = 0.5
## Dos golpes que decide dar, quantos sao carregados.
@export_range(0.0, 1.0) var chance_pesado: float = 0.2
## Chance de tentar esquivar de um golpe que ve sair (o nivel da IA multiplica).
@export_range(0.0, 1.0) var chance_esquiva: float = 0.3
## Chance de punir o adversario que errou um golpe.
@export_range(0.0, 1.0) var chance_punir: float = 0.5
## Quanto anda de lado em vez de ficar parado na distancia preferida.
@export_range(0.0, 1.0) var circular: float = 0.5
## Chance de recuar depois de dar um golpe (bate e sai).
@export_range(0.0, 1.0) var recuar_apos_golpe: float = 0.0
## Quanto faz questao do centro do ringue.
@export_range(0.0, 1.0) var guarda_centro: float = 0.3

static var _cache: Dictionary = {}


## Temperamento pelo id; id vazio ou desconhecido cai no padrao.
static func por_id(id_pedido: String) -> Temperamento:
	var chave: String = id_pedido if id_pedido != "" else PADRAO
	if _cache.has(chave):
		return _cache[chave] as Temperamento
	var caminho: String = PASTA + chave + ".tres"
	if not ResourceLoader.exists(caminho):
		caminho = PASTA + PADRAO + ".tres"
	var lido: Temperamento = load(caminho) as Temperamento
	_cache[chave] = lido
	return lido
