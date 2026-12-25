class_name ArteGranja
extends RefCounted

## Onde cada construcao da granja e desenhada (espelho de `assets/granja/manifesto.json`, conferido por teste): a
## posicao e o centro da base no quadro 480x270 e a ancora e esse mesmo ponto no PNG de cada estagio. Estrutura sem
## arte fica num lugar livre do terreno, so com a etiqueta.

const PASTA: String = "res://assets/granja/"
const TERRENO: String = "res://assets/granja/granja_terreno.png"
const POSICAO_SEM_ARTE: Vector2 = Vector2(240.0, 190.0)
const AREA_SEM_ARTE: Rect2 = Rect2(216.0, 156.0, 48.0, 40.0)

const POSICOES: Dictionary = {
	"poleiro": Vector2(150.0, 116.0),
	"milharal": Vector2(392.0, 172.0),
	"paiol": Vector2(272.0, 106.0),
	"banca": Vector2(90.0, 190.0),
}
const ANCORAS: Dictionary = {
	"poleiro_1": Vector2(35.0, 49.0),
	"poleiro_2": Vector2(45.0, 70.0),
	"poleiro_3": Vector2(61.0, 84.0),
	"milharal_0": Vector2(62.0, 45.0),
	"milharal_1": Vector2(62.0, 45.0),
	"milharal_2": Vector2(62.0, 46.0),
	"milharal_3": Vector2(62.0, 49.0),
	"paiol_1": Vector2(34.0, 29.0),
	"paiol_2": Vector2(45.0, 56.0),
	"paiol_3": Vector2(59.0, 68.0),
	"banca_1": Vector2(30.0, 63.0),
	"banca_2": Vector2(41.0, 49.0),
	"banca_3": Vector2(61.0, 65.0),
}


## Estagio visual do nivel: 1 = niveis 1-2, 2 = 3-4, 3 = 5; 0 = nao construida.
static func estagio(nivel: int) -> int:
	if nivel <= 0:
		return 0
	return mini(ceili(float(nivel) / 2.0), 3)


## Nome do desenho do nivel (`milharal_0`); sem arte de "nao construida", usa o estagio 1. Vazio = estrutura sem arte.
static func nome_do_desenho(id: String, nivel: int) -> String:
	var nome: String = "%s_%d" % [id, estagio(nivel)]
	if ANCORAS.has(nome):
		return nome
	nome = "%s_1" % id
	return nome if ANCORAS.has(nome) else ""


static func posicao(id: String) -> Vector2:
	return POSICOES.get(id, POSICAO_SEM_ARTE)


## Chocadeira (abre com a fase que a entrega): um desenho por estado, todos com a mesma ancora.
const CHOCADEIRA_POSICAO: Vector2 = Vector2(240.0, 190.0)
const CHOCADEIRA_ANCORA: Vector2 = Vector2(25.0, 48.0)
const CHOCADEIRA_VAZIA: String = "chocadeira_vazia"
const CHOCADEIRA_CHOCANDO: String = "chocadeira_chocando"
const CHOCADEIRA_PRONTA: String = "chocadeira_pronta"
## O caixote do Galo: enfeite fixo; tocar abre o album das reliquias (alvo de dedo em volta do desenho).
const CAIXOTE_POSICAO: Vector2 = Vector2(204.0, 150.0)
const CAIXOTE_ANCORA: Vector2 = Vector2(14.0, 19.0)
const CAIXOTE_ALVO: Rect2 = Rect2(180.0, 124.0, 42.0, 42.0)


## Desenho da chocadeira para o estado da granja.
static func desenho_da_chocadeira(estado: Dictionary, agora: int) -> String:
	if GranjaRegras.ovo_pronto(estado, agora):
		return CHOCADEIRA_PRONTA
	return CHOCADEIRA_CHOCANDO if GranjaRegras.chocando(estado) != "" else CHOCADEIRA_VAZIA
