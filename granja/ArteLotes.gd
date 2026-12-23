class_name ArteLotes
extends RefCounted

## Onde os doze lotes de mato ficam no mundo da granja (a direita do quintal, so visiveis com a camera rolada), qual
## desenho cada estado usa (ancoras de `assets/granja/manifesto.json`, conferidas por teste) e os textos curtos.

const PASTA: String = ArteGranja.PASTA
const COLUNA_X: float = 652.0
const PASSO_X: float = 104.0
const FILEIRA_Y: float = 96.0
const PASSO_Y: float = 80.0
const FILEIRAS: int = 2
## Borda direita do mundo: no fim da rolagem a janela de 676 px logicos (celular) mostra as seis colunas e sobra, a
## esquerda, a faixa da seta.
const MUNDO_FIM: float = 1232.0
const ALVO: Vector2 = Vector2(98.0, 72.0)
const ALVO_DESLOCAMENTO: Vector2 = Vector2(-49.0, -42.0)

const DESENHOS: Dictionary = {
	LotesRegras.ESTADO_MATO: "lote_mato",
	LotesRegras.ESTADO_ROCANDO: "lote_rocando",
	LotesRegras.ESTADO_LIMPO: "lote_limpo",
	LotesRegras.ESTADO_CISCANDO: "lote_ciscando",
	LotesRegras.ESTADO_ACHADO: "lote_achado",
}
const ANCORAS: Dictionary = {
	"lote_mato": Vector2(51.0, 42.0),
	"lote_rocando": Vector2(46.0, 41.0),
	"lote_limpo": Vector2(46.0, 29.0),
	"lote_ciscando": Vector2(46.0, 29.0),
	"lote_achado": Vector2(46.0, 29.0),
}
## Onde o galo escalado pisa, a partir do centro do lote: ao lado do que ele esta fazendo, sem tapar.
const PE_DO_GALO: Dictionary = {
	LotesRegras.ESTADO_ROCANDO: Vector2(-20.0, 16.0),
	LotesRegras.ESTADO_CISCANDO: Vector2(-30.0, 14.0),
}
## Quanto abaixo do centro fica a base do capim em pe (e por ela que o y_sort ordena).
const BASE_DO_CAPIM: float = 14.0


static func centro(id: String) -> Vector2:
	var indice: int = indice_de(id)
	return Vector2(COLUNA_X + PASSO_X * float(indice / FILEIRAS), FILEIRA_Y + PASSO_Y * float(indice % FILEIRAS))


static func indice_de(id: String) -> int:
	for i: int in LotesRegras.LOTES.size():
		if str(LotesRegras.LOTES[i]["id"]) == id:
			return i
	return 0


static func nome_do_lote(id: String) -> String:
	return "Lote %d" % (indice_de(id) + 1)


## Capim em pe (ordena com galos e construcoes); o resto e chao.
static func em_pe(estado: String) -> bool:
	return estado == LotesRegras.ESTADO_MATO or estado == LotesRegras.ESTADO_ROCANDO


static func textura(nome: String) -> Texture2D:
	return load(PASTA + nome + ".png") as Texture2D


## Icone 32x32 do tesouro do achado `item`.
static func icone_do_item(item: String) -> Texture2D:
	var nome: String = "tesouro_moedas"
	if item == LotesRegras.SACO_MILHO:
		nome = "tesouro_saco_milho"
	elif item == LotesRegras.OVO_ENTERRADO:
		nome = "tesouro_ovo_enterrado"
	elif item.begins_with(LotesRegras.PREFIXO_BUGIGANGA):
		nome = "tesouro_bugiganga"
	elif item.begins_with(LotesRegras.PREFIXO_RELIQUIA):
		nome = "tesouro_reliquia"
	return textura(nome)


## "2h 10min", "45min", "30s".
static func texto_do_tempo(segundos: int) -> String:
	if segundos < 60:
		return "%ds" % maxi(segundos, 0)
	var minutos: int = ceili(float(segundos) / 60.0)
	if minutos < 60:
		return "%dmin" % minutos
	if minutos % 60 == 0:
		return "%dh" % (minutos / 60)
	return "%dh %dmin" % [minutos / 60, minutos % 60]


## Texto que sobe junto do tesouro. `milho` e o que coube no paiol, `ovo_guardado` se havia vaga para o ovo e
## `reliquias` quantas reliquias o jogador tem depois deste achado.
static func texto_do_ganho(item: String, milho: int, ovo_guardado: bool, reliquias: int) -> String:
	var efeito: Dictionary = LotesRegras.efeito(item)
	if float(efeito["dinheiro"]) > 0.0:
		return "+R$ %d" % int(efeito["dinheiro"])
	if float(efeito["milho"]) > 0.0:
		return "+%d de milho" % milho if milho > 0 else "Paiol cheio"
	if str(efeito["ovo"]) != "":
		return "Ovo misterioso" if ovo_guardado else "Sem lugar para o ovo"
	if str(efeito["reliquia"]) != "":
		var indice: int = LotesRegras.RELIQUIAS.find(item)
		return "Relíquia %d/%d: %s" % [reliquias, Reliquias.TOTAL, Reliquias.titulo(indice)]
	return "Bugiganga"
