class_name EstruturaDef
extends Resource

## Uma estrutura da granja (dados/granja/<id>.tres). Os vetores sao por nivel: indice 0 = nivel 1. Nivel 0 = nao
## construida. `valores` e o efeito do nivel, na `unidade` da estrutura (galos no poleiro, milho por hora por galo no
## milharal, milho guardado no paiol, % de desconto na banca). Estrutura nova = `.tres` novo + entrada em `CAMINHOS`.

const POLEIRO: String = "poleiro"
const MILHARAL: String = "milharal"
const PAIOL: String = "paiol"
const BANCA: String = "banca"

## Lista explicita (o export web nao lista `.tres` de pasta). A ordem e a da tela.
const CAMINHOS: PackedStringArray = [
	"res://dados/granja/poleiro.tres",
	"res://dados/granja/milharal.tres",
	"res://dados/granja/paiol.tres",
	"res://dados/granja/banca.tres",
]

@export var id: String = ""
@export var nome: String = ""
@export_multiline var descricao: String = ""
@export var unidade: String = ""
## Nivel com que a granja comeca (0 = precisa construir).
@export var nivel_inicial: int = 0
@export var custos_dinheiro: PackedFloat32Array = []
@export var custos_milho: PackedFloat32Array = []
@export var famas_minimas: PackedInt32Array = []
@export var valores: PackedFloat32Array = []
## Quantos galos trabalham na estrutura em cada nivel (0 = ninguem trabalha nela).
@export var vagas: PackedInt32Array = []

static var _catalogo: Array[EstruturaDef] = []


## Todas as estruturas, na ordem da tela.
static func catalogo() -> Array[EstruturaDef]:
	if _catalogo.is_empty():
		for caminho: String in CAMINHOS:
			_catalogo.append(load(caminho) as EstruturaDef)
	return _catalogo


func nivel_maximo() -> int:
	return valores.size()


## Efeito do nivel; 0 para nivel 0 ou fora da tabela.
func valor(nivel: int) -> float:
	if nivel < 1 or nivel > valores.size():
		return 0.0
	return valores[nivel - 1]


func vagas_no_nivel(nivel: int) -> int:
	if nivel < 1 or nivel > vagas.size():
		return 0
	return vagas[nivel - 1]


## Custo para chegar ao nivel dado: {dinheiro, milho, fama}. Nivel fora da tabela = {} (nao existe).
func custo_do_nivel(nivel: int) -> Dictionary:
	if nivel < 1 or nivel > valores.size():
		return {}
	return {
		"dinheiro": custos_dinheiro[nivel - 1] if nivel <= custos_dinheiro.size() else 0.0,
		"milho": custos_milho[nivel - 1] if nivel <= custos_milho.size() else 0.0,
		"fama": famas_minimas[nivel - 1] if nivel <= famas_minimas.size() else 0,
	}
