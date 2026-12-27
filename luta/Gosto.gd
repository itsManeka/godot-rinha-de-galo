class_name Gosto
extends RefCounted

## O jeito de lutar de que cada temperamento gosta (game design, secao 4). Lutar do jeito do Galo faz a Conexao e a
## Garra subirem mais depressa. Quem conta os feitos e o `Lutador`; aqui moram a tabela e os textos.

## Esquiva limpa: o golpe do rival passa no vazio.
const ESQUIVA: String = "esquiva"
## Golpe carregado que acerta.
const CARREGADO: String = "carregado"
## Tres bicadas seguidas sem apanhar.
const SEQUENCIA: String = "sequencia"
## Acertar ate `JANELA_DO_REVIDE` segundos depois de esquivar de um golpe.
const REVIDE: String = "revide"

const DO_TEMPERAMENTO: Dictionary = {
	"veloz": ESQUIVA,
	"pesado": CARREGADO,
	"agressivo": SEQUENCIA,
	"contra_atacador": REVIDE,
}
## Temperamento vazio (padrao) luta como contra-atacador.
const PADRAO: String = REVIDE
const BICADAS_DA_SEQUENCIA: int = 3
const JANELA_DO_REVIDE: float = 1.0

const SINGULAR: Dictionary = {
	ESQUIVA: "esquiva limpa",
	CARREGADO: "golpe carregado",
	SEQUENCIA: "sequência de três bicadas",
	REVIDE: "revide",
}
const PLURAL: Dictionary = {
	ESQUIVA: "esquivas limpas",
	CARREGADO: "golpes carregados",
	SEQUENCIA: "sequências de três bicadas",
	REVIDE: "revides",
}
## Como o painel do Galo diz do que ele gosta.
const DESCRICAO: Dictionary = {
	ESQUIVA: "Gosta de esquiva limpa: deixe o golpe do rival passar no vazio.",
	CARREGADO: "Gosta de golpe carregado que acerta.",
	SEQUENCIA: "Gosta de três bicadas seguidas sem apanhar.",
	REVIDE: "Gosta de revide: acerte logo depois de esquivar.",
}


static func do_temperamento(temperamento: String) -> String:
	return str(DO_TEMPERAMENTO.get(temperamento, PADRAO))


## "3 esquivas limpas", "1 revide".
static func texto(gosto: String, quantos: int) -> String:
	var nomes: Dictionary = SINGULAR if quantos == 1 else PLURAL
	return "%d %s" % [quantos, str(nomes.get(gosto, ""))]


static func descricao(gosto: String) -> String:
	return str(DESCRICAO.get(gosto, ""))


## Linha do resultado da luta: "Ele gostou: 3 esquivas limpas (+6)"; "" sem feito nenhum.
static func texto_do_resultado(gosto: String, feitos: int) -> String:
	if feitos <= 0:
		return ""
	return "Ele gostou: %s (+%d)" % [texto(gosto, feitos), Conexao.pontos_dos_feitos(feitos)]


## Feitos do gosto quando o `Lutador` ainda nao publica o contador (`feitos_do_gosto`): esquivas para o veloz, pesados
## para o pesado, 0 para os outros temperamentos.
static func feitos_antigos(temperamento: String, feitos: Dictionary) -> int:
	var gosto: String = do_temperamento(temperamento)
	if gosto == ESQUIVA:
		return int(feitos.get("esquivas", 0))
	if gosto == CARREGADO:
		return int(feitos.get("pesados", 0))
	return 0
