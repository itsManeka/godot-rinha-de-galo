class_name Conexao
extends RefCounted

## O vinculo entre o mestre e um Galo, de 1 a 5 (game design, secao 4). Os pontos moram no `Galo` (`conexao`) e so
## sobem: nao ha punicao por perder, nao jogar ou nao alimentar. O nivel 5 (Despertar) nao vem de ponto: e da historia.
## Regras puras: quem soma e grava e o `Dados`.

const NIVEL_MINIMO: int = 1
## Dom de luta da raca.
const NIVEL_DOM: int = 2
## Garra e Canto.
const NIVEL_GARRA: int = 3
## Dom reforcado e Canto mais forte.
const NIVEL_REFORCO: int = 4
const NIVEL_DESPERTAR: int = 5
## Pontos que abrem os niveis 1 a 4.
const LIMIARES: PackedInt32Array = [0, 30, 100, 220]
const NOMES: PackedStringArray = ["Estranhos", "Parceiros", "Sintonia", "Um só", "Despertar"]
## O que cada nivel destrava, na mesma ordem.
const DESTRAVA: PackedStringArray = [
	"", "Dom de luta da raça", "Garra e Canto", "Dom reforçado e Canto mais forte", "Forma desperta"
]

const PONTOS_LUTAR: int = 4
const PONTOS_VENCER: int = 4
const PONTOS_POR_FEITO: int = 2
## Feitos do gosto que contam por luta.
const FEITOS_MAXIMOS: int = 3
const PONTOS_PRIMEIRA_DO_DIA: int = 5
const PONTOS_MILHO: int = 3
## Milho que custa dividir o milho com o Galo (uma vez por dia, por Galo).
const CUSTO_MILHO: float = 10.0
const SEGUNDOS_DO_DIA: int = 86400


## Nivel de 1 a 4 pelos pontos; 5 so com `desperto` (historia).
static func nivel(pontos: int, desperto: bool = false) -> int:
	if desperto:
		return NIVEL_DESPERTAR
	var atual: int = NIVEL_MINIMO
	for i: int in LIMIARES.size():
		if pontos >= LIMIARES[i]:
			atual = i + 1
	return atual


static func nome(nivel_atual: int) -> String:
	return NOMES[clampi(nivel_atual, NIVEL_MINIMO, NIVEL_DESPERTAR) - 1]


static func destrava(nivel_atual: int) -> String:
	return DESTRAVA[clampi(nivel_atual, NIVEL_MINIMO, NIVEL_DESPERTAR) - 1]


## Pontos que faltam para o proximo nivel por pontos; 0 do nivel 4 em diante.
static func falta(pontos: int) -> int:
	for limiar: int in LIMIARES:
		if pontos < limiar:
			return limiar - pontos
	return 0


## Fracao (0 a 1) do caminho entre o nivel atual e o proximo; 1 no nivel 4 em diante.
static func fracao_do_nivel(pontos: int) -> float:
	var atual: int = nivel(pontos)
	if atual >= LIMIARES.size():
		return 1.0
	var base: int = LIMIARES[atual - 1]
	return clampf(float(pontos - base) / float(LIMIARES[atual] - base), 0.0, 1.0)


## Pontos de uma luta: lutar junto, vencer, feitos do gosto dele (ate `FEITOS_MAXIMOS`) e a primeira luta do dia.
static func pontos_da_luta(venceu: bool, feitos_do_gosto: int, primeira_do_dia: bool) -> int:
	var pontos: int = PONTOS_LUTAR
	if venceu:
		pontos += PONTOS_VENCER
	pontos += PONTOS_POR_FEITO * clampi(feitos_do_gosto, 0, FEITOS_MAXIMOS)
	if primeira_do_dia:
		pontos += PONTOS_PRIMEIRA_DO_DIA
	return pontos


## Pontos que os feitos do gosto renderam (parte de `pontos_da_luta`).
static func pontos_dos_feitos(feitos_do_gosto: int) -> int:
	return PONTOS_POR_FEITO * clampi(feitos_do_gosto, 0, FEITOS_MAXIMOS)


## Dia do relogio (unix) no fuso do aparelho: `desvio_minutos` e o do sistema (`Time.get_time_zone_from_system().bias`).
static func dia(agora: int, desvio_minutos: int = 0) -> int:
	return floori(float(agora + desvio_minutos * 60) / float(SEGUNDOS_DO_DIA))


static func tem_dom(nivel_atual: int) -> bool:
	return nivel_atual >= NIVEL_DOM


static func tem_garra(nivel_atual: int) -> bool:
	return nivel_atual >= NIVEL_GARRA


static func reforcado(nivel_atual: int) -> bool:
	return nivel_atual >= NIVEL_REFORCO


## Linha do destaque quando o Galo sobe para `nivel_atual`: "Conexão: Sintonia! Destravou: Garra e Canto".
static func texto_de_subida(nivel_atual: int) -> String:
	return "Conexão: %s! Destravou: %s" % [nome(nivel_atual), destrava(nivel_atual)]


## Aviso do que ainda esta travado: "destrava na Conexão 3".
static func texto_destrava_em(nivel_minimo: int) -> String:
	return "destrava na Conexão %d" % nivel_minimo
