class_name Cansaco
extends RefCounted

## Cansaco do torneio (regra `torneio`, fase 7): cada ponto tira folego maximo do Galo. Quem luta e vence cansa; quem
## fica no poleiro descansa um ponto; o caixote tira um ponto de quem continua; o banho de areia tira tudo. So pesa nas
## lutas do torneio. Regras puras: quem grava e o `Dados`.

const MAXIMO: int = 5
const POR_LUTA: int = 2
const DESCANSO_NO_CAIXOTE: int = 1
const DESCANSO_NO_POLEIRO: int = 1
## Fracao do folego maximo que cada ponto tira.
const PERDA_DE_FOLEGO: float = 0.06


static func valido(pontos: int) -> int:
	return clampi(pontos, 0, MAXIMO)


## Fracao do folego maximo que sobra com `pontos` de cansaco.
static func fator_folego(pontos: int) -> float:
	return 1.0 - PERDA_DE_FOLEGO * float(valido(pontos))


## Quanto do folego maximo os `pontos` tiram, em porcento.
static func perda_em_porcento(pontos: int) -> int:
	return roundi(PERDA_DE_FOLEGO * 100.0 * float(valido(pontos)))


## Texto da ficha e do corner: "Cansaço 2 de 5: fôlego -12%".
static func texto(pontos: int) -> String:
	if valido(pontos) == 0:
		return "Descansado"
	return "Cansaço %d de %d: fôlego -%d%%" % [valido(pontos), MAXIMO, perda_em_porcento(pontos)]


## Fim de uma luta vencida do torneio: quem lutou cansa, o resto do plantel descansa no poleiro.
static func apos_luta(plantel: Array[Galo], lutador: Galo) -> void:
	for galo: Galo in plantel:
		if galo == lutador:
			galo.cansaco = valido(galo.cansaco + POR_LUTA)
		else:
			galo.cansaco = valido(galo.cansaco - DESCANSO_NO_POLEIRO)


static func descansar(galo: Galo) -> void:
	galo.cansaco = valido(galo.cansaco - DESCANSO_NO_CAIXOTE)
